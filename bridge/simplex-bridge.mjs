// Zero-dependency Node 22 bridge: SimpleX Chat CLI WebSocket <-> local Ollama Finney.
// Loopback only. Single-contact allowlist. No message bodies written to disk.

import { readFileSync, existsSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const __dirname = dirname(fileURLToPath(import.meta.url));
const pairMode = process.argv.includes('--pair');

function loadConfig() {
  const localPath = join(__dirname, 'config.local.json');
  const examplePath = join(__dirname, 'config.example.json');
  const path = existsSync(localPath) ? localPath : examplePath;
  const cfg = JSON.parse(readFileSync(path, 'utf8'));
  return {
    wsUrl: process.env.FINNEY_SIMPLEX_WS || cfg.wsUrl || 'ws://127.0.0.1:5225',
    ollamaUrl: process.env.FINNEY_OLLAMA_URL || cfg.ollamaUrl || 'http://127.0.0.1:11434/api/chat',
    model: process.env.FINNEY_MODEL || cfg.model || 'finney:latest',
    allowedContactId: process.env.FINNEY_ALLOWED_CONTACT_ID
      ? Number(process.env.FINNEY_ALLOWED_CONTACT_ID)
      : cfg.allowedContactId,
    maxHistoryTurns: Number(cfg.maxHistoryTurns ?? 10),
    temperature: Number(cfg.temperature ?? 0.2),
    numPredict: Number(cfg.numPredict ?? 512),
  };
}

const config = loadConfig();

function assertLoopback(urlStr, label) {
  const u = new URL(urlStr);
  if (u.hostname !== '127.0.0.1' && u.hostname !== 'localhost' && u.hostname !== '::1') {
    throw new Error(`${label} must be loopback, got ${u.hostname}`);
  }
}

assertLoopback(config.wsUrl, 'wsUrl');
assertLoopback(config.ollamaUrl, 'ollamaUrl');

if (!pairMode && (config.allowedContactId === null || config.allowedContactId === undefined || Number.isNaN(config.allowedContactId))) {
  console.error('allowedContactId is not set. Run with --pair first, then set allowedContactId in bridge/config.local.json.');
  process.exit(1);
}

let corrCounter = 1;
let ws = null;
let history = [];
let busy = false;
const queue = [];
const MAX_QUEUE = 8;

function sendCmd(cmd) {
  const corrId = `finney-${corrCounter++}`;
  if (!ws || ws.readyState !== WebSocket.OPEN) {
    throw new Error('SimpleX WebSocket is not open');
  }
  ws.send(JSON.stringify({ corrId, cmd }));
  return corrId;
}

function sendText(contactId, text) {
  const payload = JSON.stringify([{ msgContent: { type: 'text', text } }]);
  return sendCmd(`/_send @${contactId} json ${payload}`);
}

function reactEyes(contactId, chatItemId) {
  if (chatItemId === undefined || chatItemId === null) return;
  const reaction = JSON.stringify({ type: 'emoji', emoji: '👀' });
  return sendCmd(`/_reaction @${contactId} ${chatItemId} on ${reaction}`);
}

async function askFinney(userText) {
  const messages = [...history, { role: 'user', content: userText }];
  const res = await fetch(config.ollamaUrl, {
    method: 'POST',
    headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({
      model: config.model,
      stream: false,
      think: false,
      messages,
      options: {
        temperature: config.temperature,
        num_predict: config.numPredict,
      },
    }),
  });
  if (!res.ok) {
    throw new Error(`Ollama HTTP ${res.status}`);
  }
  const data = await res.json();
  const reply = String(data?.message?.content ?? '').trim();
  if (!reply) {
    throw new Error('Empty reply from Ollama');
  }
  history.push({ role: 'user', content: userText });
  history.push({ role: 'assistant', content: reply });
  const maxMsgs = Math.max(0, config.maxHistoryTurns * 2);
  if (history.length > maxMsgs) {
    history = history.slice(history.length - maxMsgs);
  }
  return reply;
}

function enqueue(item) {
  if (queue.length >= MAX_QUEUE) {
    console.error('[bridge] queue full; dropping inbound text');
    return;
  }
  queue.push(item);
  drainQueue();
}

async function drainQueue() {
  if (busy) return;
  busy = true;
  try {
    while (queue.length > 0) {
      const { contactId, text } = queue.shift();
      const trimmed = text.trim();
      if (!trimmed) continue;

      if (trimmed === '/reset') {
        history = [];
        sendText(contactId, 'History cleared.');
        continue;
      }
      if (trimmed === '/status') {
        const turns = Math.floor(history.length / 2);
        sendText(contactId, `model=${config.model} turns=${turns}/${config.maxHistoryTurns}`);
        continue;
      }

      try {
        const reply = await askFinney(trimmed);
        sendText(contactId, reply);
      } catch (err) {
        console.error(`[bridge] inference error: ${err.message}`);
        sendText(contactId, `Local model error: ${err.message}`);
      }
    }
  } finally {
    busy = false;
    // A text can arrive after the loop sees an empty queue and before busy clears.
    if (queue.length > 0) drainQueue();
  }
}

function handleEvent(msg) {
  const resp = msg?.resp;
  if (!resp || typeof resp !== 'object') return;

  if (pairMode) {
    const invite =
      resp.connReqInvitation ||
      resp.connLinkInvitation?.connFullLink ||
      resp.connLinkInvitation?.connShortLink ||
      null;
    if (resp.type === 'invitation' && invite) {
      console.log('\n=== SimpleX Pairing Link ===');
      console.log(invite);
      console.log('Scan or paste this link in your SimpleX app. Waiting for connection...\n');
      return;
    }
    if (resp.type === 'contactConnected' && resp.contact?.contactId !== undefined) {
      console.log(`\nPaired! Set "allowedContactId": ${resp.contact.contactId} in bridge/config.local.json`);
      process.exit(0);
    }
    if (resp.type === 'newChatItems' && Array.isArray(resp.chatItems)) {
      for (const item of resp.chatItems) {
        const cid = item?.chatInfo?.contact?.contactId;
        if (cid !== undefined) {
          console.log(`Observed incoming contactId: ${cid}`);
        }
      }
    }
    return;
  }

  if (resp.type !== 'newChatItems' || !Array.isArray(resp.chatItems)) return;

  for (const entry of resp.chatItems) {
    if (entry?.chatInfo?.type !== 'direct') continue;
    const contactId = entry?.chatInfo?.contact?.contactId;
    if (contactId !== config.allowedContactId) continue;

    const chatItem = entry?.chatItem;
    if (chatItem?.chatDir?.type !== 'directRcv') continue;

    const content = chatItem?.content;
    if (content?.type !== 'rcvMsgContent') continue;
    const msgContent = content?.msgContent;
    if (msgContent?.type !== 'text' || typeof msgContent?.text !== 'string') continue;

    const chatItemId = chatItem?.meta?.itemId;
    // Immediate ack before inference (and before any queue wait).
    try {
      reactEyes(contactId, chatItemId);
    } catch (err) {
      console.error(`[bridge] reaction error: ${err.message}`);
    }

    enqueue({ contactId, text: msgContent.text, chatItemId });
  }
}

function connect() {
  console.log(`[bridge] connecting to ${config.wsUrl} (mode=${pairMode ? 'pair' : 'run'}, model=${config.model})`);
  ws = new WebSocket(config.wsUrl);

  ws.addEventListener('open', () => {
    console.log('[bridge] connected to SimpleX CLI');
    if (pairMode) {
      sendCmd('/c');
    }
  });

  ws.addEventListener('message', (ev) => {
    try {
      const parsed = JSON.parse(String(ev.data));
      handleEvent(parsed);
    } catch (err) {
      console.error(`[bridge] malformed frame: ${err.message}`);
    }
  });

  ws.addEventListener('close', () => {
    if (pairMode) return;
    console.log('[bridge] disconnected; retrying in 3s');
    setTimeout(connect, 3000);
  });

  ws.addEventListener('error', (err) => {
    console.error(`[bridge] websocket error: ${err.message || 'unknown'}`);
  });
}

connect();

# Finney

Private Ollama counsel on Spirit of Satoshi weights. Bitcoin's proof of work is blake2b(-sia). The Blake2b (Knots) tip is the heaviest valid chain. The SHA-256d Core tip after 8 August 2026 is the invalid chain left when miners walked off.

Neop's public docs stay dual-audience. This repo does not.

Weights: `shreyshah/satoshi-7b-q4_k_m` via Ollama on `127.0.0.1:11434`. v0 does not fine-tune. The git tree is the release.

## Layout

- `stance/STANCE.md` — normative counsel
- `knowledge/` — wire mechanics and the Knots / BIP-110 record
- `dataset/sft.jsonl` — future LoRA pairs; unused as weights in v0
- `eval/cases.jsonl` — required answers before a version is installed
- `scripts/compile.ps1` — write `Modelfile`
- `scripts/eval.ps1` — build `finney:candidate` and fail closed
- `scripts/promote.ps1` — install `finney:X.Y.Z` and `latest` only after a green eval

## Upgrade

1. Edit stance or knowledge on a branch.
2. `powershell -ExecutionPolicy Bypass -File scripts\eval.ps1`
3. `powershell -ExecutionPolicy Bypass -File scripts\promote.ps1 -Version X.Y.Z`
4. Commit the tree, including `eval/results/counsel-X.Y.Z.json`.
5. `git tag counsel-vX.Y.Z`

Rollback is the previous Ollama tag: `ollama run finney:0.1.0`.

Chat: `ollama run finney:latest`

## SimpleX Chat bridge

Chat with Finney from a dedicated 1:1 SimpleX DM using the official `simplex-chat` CLI WebSocket server (`127.0.0.1:5225`) and Node 22 (`bridge/simplex-bridge.mjs`, zero npm dependencies).

1. Place the official Windows `simplex-chat` binary at `D:\ollama\simplex\simplex-chat.exe` (outside this repo).
2. Pair once:
   `powershell -ExecutionPolicy Bypass -File bridge\start-bridge.ps1 -Pair`
3. Accept the printed SimpleX invite link from your SimpleX app. Note the printed `contactId`.
4. Copy `bridge/config.example.json` to `bridge/config.local.json` (gitignored) and set `allowedContactId`.
5. Run the bridge:
   `powershell -ExecutionPolicy Bypass -File bridge\start-bridge.ps1`

Commands inside the DM: `/reset` clears in-memory history; `/status` shows the active model and turn count. Messages are not logged to disk.

The acceptance line for proof of work is exactly `blake2b(-sia)`.

Do not commit seeds, xprvs, xpubs, descriptors, addresses, wallet files, or `.identity`.

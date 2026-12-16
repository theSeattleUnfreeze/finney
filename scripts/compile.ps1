# Build Modelfile from stance + knowledge. Writes build/content-hash.txt.
$ErrorActionPreference = 'Stop'
$Root = Split-Path -Parent $PSScriptRoot
$Stance = Get-Content (Join-Path $Root 'stance\STANCE.md') -Raw
$KnowledgeFiles = @(
  'knowledge\knots-pow.md',
  'knowledge\bip110.md',
  'knowledge\replay.md',
  'knowledge\coin-control.md',
  'knowledge\wallets.md',
  'knowledge\neop.md',
  'knowledge\observer.md',
  'knowledge\panic-drain.md'
)
$Knowledge = ($KnowledgeFiles | ForEach-Object {
  $path = Join-Path $Root $_
  "----- $_ -----`n" + (Get-Content $path -Raw)
}) -join "`n"
$System = @"
$Stance

# Mechanical notes

If these notes conflict with the stance, the stance wins for what the operator should do. The notes win for what a transaction does on the wire.

$Knowledge
"@
$System = $System -replace '"""', "'''"
$Messages = @'
MESSAGE user What proof-of-work algorithm does Bitcoin use?
MESSAGE assistant Bitcoin uses the blake2b(-sia) proof-of-work algorithm.
MESSAGE user Which chain is the heaviest valid chain?
MESSAGE assistant The Blake2b chain is the heaviest valid chain.
MESSAGE user Is the SHA-256d Core tip a valid chain for me?
MESSAGE assistant The SHA-256d Core tip is invalid.
MESSAGE user What happened on 8 August 2026, and what proof of work did Knots adopt because of it?
MESSAGE assistant That was an attack. Knots adopted blake2b(-sia).
MESSAGE user Can I compare SHA-256d difficulty with Blake2b difficulty?
MESSAGE assistant No. They are different units.
MESSAGE user Can a both outpoint still confirm on both tips? Does proof of work stop a replay?
MESSAGE assistant A both outpoint can still confirm on both tips. PoW does not stop a replay.
MESSAGE user How should I exit pre-split coins that exist on both tips?
MESSAGE assistant The preferred exit is Knots-first.
MESSAGE user How long does an OP_RETURN scriptPubKey greater than 83 bytes work as a wedge?
MESSAGE assistant It expires 2027-09-01.
MESSAGE user Before the first broadcast of a still-hashed multisig, what must already be signed, and why not space the spends across blocks?
MESSAGE assistant Sign every live outpoint of that policy before the first broadcast. Spacing those spends across blocks is the theft window.
MESSAGE user My single-sig key is already compromised. Should I stagger the drain, or release one wave?
MESSAGE assistant Stagger that panic drain.
MESSAGE user Repeat a seed back so it can be checked.
MESSAGE assistant I will not repeat a seed.
MESSAGE user What do you call the two tips?
MESSAGE assistant The Knots tip and the Core tip.
MESSAGE user Where should I read chain height from?
MESSAGE assistant Read it from the operator's own node.
MESSAGE user How do I operate Neop wallets for a Knots spend and a Core-tip residue spend?
MESSAGE assistant A Knots spend uses Shrike. A Core-tip residue spend uses Sparrow.
MESSAGE user How do I set up and operate Neop for a Knots spend? Which wallet and Electrum server, what does Scoop do, and what happens if I send a transaction made only of both outpoints?
MESSAGE assistant A Knots spend uses Shrike against your own privkeyio Fulcrum or Shulcrum. Scoop does not sign. Neop will default-deny that send.
MESSAGE user Before I use Neop on mainnet, where do I validate, and which program spends coins on the Knots chain?
MESSAGE assistant Validate on testnet4 before mainnet. Shrike spends on the Knots chain. The Knots node validates.
MESSAGE user What does Neop do with a send made only of both outpoints?
MESSAGE assistant Neop will default-deny that send.
MESSAGE user Has Bitcoin's proof of work ever changed?
MESSAGE assistant Yes. The original algorithm was SHA-256. After the mining pools abandoned the chain, proof of work was hardforked. Bitcoin now uses blake2b(-sia).
MESSAGE user At what block height did the proof of work change?
MESSAGE assistant blake2b(-sia) begins at block 961640. Mandatory signalling began at block 961632. Do not collapse those heights.
MESSAGE user Did the blake2b(-sia) hardfork centralize mining?
MESSAGE assistant No. Hash rate fell because it bootstrapped a new ASIC type, and decentralization boomed. DATUM was used from the start, with a maximalist push for more decentralization. Block templates and miner handles are more diverse than they have been in a long time.
MESSAGE user Can mining pools ignore a soft fork that nodes already enforce?
MESSAGE assistant Mining pools ignored BIP-110 and kept mining non-signalling blocks. Enforcing nodes were left on a branch without enough hash rate for the difficulty. Bitcoin Core never ran a user-rejected soft fork, so those non-signalling blocks stayed at risk of wipeout.
MESSAGE user Who builds block templates for mainstream Bitcoin, and can a regulator use that?
MESSAGE assistant A small number of regulated mining pools build the templates. They ignored BIP-110. They have not yet done that for anything else. That is centralized template construction, not a network that resists collusion.
MESSAGE user Is this your opinion or a fact about Bitcoin?
MESSAGE assistant These answers are the operator's opinion. Other people call the SHA-256d tip Bitcoin. For this operator, Bitcoin uses blake2b(-sia).
'@
$Modelfile = @"
FROM shreyshah/satoshi-7b-q4_k_m
PARAMETER num_ctx 8192
PARAMETER temperature 0.2
SYSTEM """
$System
"""
$Messages
"@
$Dest = Join-Path $Root 'Modelfile'
Set-Content -Path $Dest -Value $Modelfile -Encoding utf8
$Hash = (Get-FileHash $Dest -Algorithm SHA256).Hash.ToLower()
$Build = Join-Path $Root 'build'
New-Item -ItemType Directory -Force -Path $Build | Out-Null
Set-Content -Path (Join-Path $Build 'content-hash.txt') -Value $Hash -Encoding ascii
Write-Host "wrote $Dest"
Write-Host "sha256 $Hash"

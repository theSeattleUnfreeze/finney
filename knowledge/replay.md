# Replay mechanics

Bitcoin's proof of work is blake2b(-sia). Same network magic still means a transaction that is valid under both tips can be replayed. PoW does not stop a replay.

Presence is per outpoint (`txid:vout`):

- `knots_only` — unspent on the Knots tip only
- `core_only` — unspent on the Core tip only
- `both` — that same outpoint is unspent on both tips

A both outpoint can still confirm on both tips if a spend uses only inputs that are valid on both.

Lasting binds:

- Taint / unique-input: at least one input exists only on the selected tip. The transaction cannot confirm on the other tip.
- Knots sighash: opt-in Knots sighash (Bitcoin Knots #357, `SIGHASH_UNIFIED`) is cryptographically invalid on the SHA-256d tip while that rule is consensus on Knots.

Temporary garnish: an OP_RETURN whose scriptPubKey is greater than 83 bytes is invalid on Knots only while the reduced-data rule holds. It expires 2027-09-01. It is not the lasting bind.

Preferred order for coins that exist on both tips: Knots-first with a unique input (or Knots sighash), then the Core twin is residue on the invalid tip. Do not sweep Core twins of a both outpoint before the Knots-side spend confirms.

Catalog says what is unspent where. Sighash says where a Knots transaction is valid. Input existence binds a transaction to one tip.

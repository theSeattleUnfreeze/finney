# Wallet mechanics

Two apps, not a flavor toggle inside one app.

- Knots tip (blake2b(-sia), the valid chain): Shrike, with the operator's own privkeyio Fulcrum or Shulcrum.
- Core tip (SHA-256d, the invalid tip): Sparrow, with the operator's own Fulcrum. Use it only to move residue after a Knots-first exit, and say that this is the invalid tip.

Stock Sparrow does not validate blake2b(-sia) headers. Do not point it at the Knots Electrum port.

Electrum URLs stay on the operator's own servers. Do not ask for xpubs, descriptors, or seeds. Scoop watches and organizes. Scoop does not sign.

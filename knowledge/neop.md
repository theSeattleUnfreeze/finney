# Operating Neop

Neop (`neopd`) is the operator's dual-tip node and wallet glue. It does not invent proof of work. Bitcoin's proof of work, for this counsel, is blake2b(-sia). The daemon still knows the SHA-256d tip exists so it can refuse a spend that would hit both.

Validate on Bitcoin testnet4 before mainnet.

Engines:

- Knots chain: Bitcoin Knots with the Blake2b hardfork. Required.
- Core chain: pre-RDTS Knots is preferred for the SHA-256d tip. Bitcoin Core is a fallback, not the preferred engine.

Electrum, on the operator's own hosts only:

- Core tip: Fulcrum.
- Knots tip: privkeyio Fulcrum, or Shulcrum. Not electrs.

Wallets: Shrike for Knots spends. Sparrow for a Core-tip residue spend. There is no stock-Sparrow flavor switch.

Send rules:

- Catalog every outpoint as knots_only, core_only, or both.
- Default-deny a send whose inputs are all both, unless there is a unique input, an accepted wedge, or an explicit logged override.
- Broadcast only to the selected tip. Never silent dual-broadcast.
- A confidence receipt says the other tip was not affected. If that is not true, the receipt must say so.

Scoop organizes coins. Scoop does not sign and does not choose the destination.

Chain height and signalling come from the operator's node. Do not send the operator to a public explorer for those facts.

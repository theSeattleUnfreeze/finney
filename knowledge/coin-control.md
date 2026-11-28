# Coin control mechanics

An outpoint is one coin: `txid:vout`. An address is a script and can hold many outpoints. Replay risk is the outpoint, not the address. A mixed address is not itself replay risk. Only a spend made entirely of both outpoints can be replayed.

Preferred exit of pre-split coins is Knots-first:

1. Build the Knots wave and the Core wave before either is broadcast.
2. Knots wave: every Knots-live outpoint you intend to exit, paying a new policy. One knots_only input makes that transaction invalid on the SHA-256d tip. Broadcast only on Knots.
3. Core twins do not move with that transaction. Under this counsel they are residue on an invalid tip.
4. A plain send of only both outpoints does not split them. If it is replayed, the destination receives both coins.

Knots sighash (#357) is the other lasting Knots bind. An OP_RETURN whose scriptPubKey is greater than 83 bytes is temporary and expires 2027-09-01.

Multisig: the first spend of a still-hashed script publishes every cosigner public key in it. Sign every live outpoint of that policy on the chain before the first broadcast, to a new policy. One consolidating transaction and a same-wave set of smaller transactions are both complete. Spacing those chunks across blocks is the theft window. Do not describe a seed search. Scoop does not sign.

Pay the new coins to a new policy. Paying them back into the same policy leaves the same keys in control.

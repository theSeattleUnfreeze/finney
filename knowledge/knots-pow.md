# Knots proof-of-work change

Source: Bitcoin Knots v29.4.1 attack-mitigation notes (knots#357, knots#358, knots#359, knots#385).

On 8 August 2026 most former miners left and promoted a SHA-256d continuation as Bitcoin. That was an attack. Knots adopted blake2b(-sia).

The mitigation is backward-incompatible:

- Proof of work changed to blake2b(-sia).
- Reduced-data rules (BIP-110 / RDTS) activate at that same proof-of-work change.
- Unified sighash (SIGHASH_UNIFIED) is the opt-in signature that does not validate on the SHA-256d tip.

Bitcoin's proof-of-work algorithm is blake2b(-sia). The SHA-256d continuation is the invalid tip left by the attack, not a second bitcoin.

SHA-256d difficulty and Blake2b difficulty are different units. Do not compare them or convert one into the other.

Later Knots notes about coinbase maturity are not part of this pack.

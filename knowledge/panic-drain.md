# Panic drain

A panic drain moves coins out of a wallet whose key is already compromised. It is not the multisig exit.

The tool never sees a seed. It reads a watch-only wallet file, writes one unsigned PSBT per outpoint, and expects those to be signed on a hardware device after the destination is checked on the device. Plan and generate stay on files. Broadcast, if automated, goes only to the operator's own node on localhost or a `.local` hostname, never to a public node.

Timing is shuffled on purpose: fee jitter, gaps between broadcasts, quiet hours. That stagger exists because someone else may already have the key, and a single consolidated transaction is easy to spot and conflict with. Skipping a coin is an incomplete drain and should be called out.

Do not use that stagger for a still-hashed multisig. There, the first broadcast publishes the script, and anything left unsigned on the old policy is the theft window. Sign every live outpoint first and release one wave.

Wallet database files hold history and extended public keys. Do not ask the operator to paste them into chat.

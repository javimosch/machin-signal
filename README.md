# machin-signal

The **Signal Double Ratchet** — X3DH session setup + ratcheting message cipher — implemented in **[machin](https://github.com/javimosch/machin)** (MFL). This is the message-encryption engine WhatsApp layers on top of its Noise transport ([machin-noise](https://github.com/javimosch/machin-noise)) and stanza codec ([machin-wabin](https://github.com/javimosch/machin-wabin)).

Part of [**awesome-machin**](https://github.com/javimosch/awesome-machin) — the machin ecosystem.

## Why it exists (dogfooding)

The hardest piece of a native WhatsApp client. The key schedule and cipher match **libsignal exactly** — the constants were lifted from [`go.mau.fi/libsignal`](https://github.com/tulir/libsignal-protocol-go) (the library whatsmeow uses), not reconstructed from memory:

| step | derivation |
|---|---|
| **X3DH** master secret | `0xFF×32 ‖ DH1 ‖ DH2 ‖ DH3` |
| X3DH → session | `HKDF(salt=nil, info="WhisperText", 64)` → root‖chain |
| **root ratchet** | `HKDF(DH, salt=root, "WhisperRatchet", 64)` → root‖chain |
| **chain → message key** | `HKDF(HMAC(ck, 0x01), "WhisperMessageKeys", 80)` → cipher32‖mac32‖iv16 |
| **chain → next chain** | `HMAC(ck, 0x02)` |
| **message** | AES-256-CBC + `HMAC-SHA256[:8]` |

Built entirely on machin's `bytes` + crypto builtins (`x25519_shared`, `hkdf_sha256`, `hmac_sha256_bytes`, `aes_cbc_*`) — no new builtins. Session state lives in a `bytes`-typed `struct`.

## Build & run

Needs the [machin](https://github.com/javimosch/machin) compiler (v0.37.0+) on `PATH` and a C compiler.

```bash
./build.sh          # → ./machin-signal
./machin-signal     # run the loopback self-test
```

```
$ machin-signal
machin-signal: Signal Double Ratchet (X3DH + ratchet) loopback self-test

X3DH: both derive same root:    true
A->B msg1 decrypts:             true
A->B msg2 (chain step):         true
B->A reply (DH ratchet):        true
A->B after both ratcheted:      true
tampered message rejected:      true
```

## What it proves

Alice and Bob run a full session in-process:

- **X3DH**: both sides build the same master secret and derive the **same root key**;
- **symmetric-key ratchet**: a second same-direction message advances the **chain key**;
- **DH ratchet**: a reply with a new ratchet key triggers a root/chain step on the other side — verified in **both directions**;
- **authentication**: a one-byte tamper makes the **MAC fail**.

Verified non-flaky across random keypairs.

## Status & limits

This is the ratchet + cipher with libsignal-exact key schedule. The message **framing** here is a simple container (`ratchet ‖ counter ‖ ciphertext ‖ mac`); the real WhatsApp wire wraps the same keys/cipher in a protobuf `SignalMessage` (that envelope is [machin-protobuf](https://github.com/javimosch/machin-protobuf)'s job in the final assembly). Not (yet) implemented here: skipped-message key caching for out-of-order delivery, and the XEdDSA signed-pre-key **signature** check (Signal signs Curve25519 keys via XEdDSA, which isn't a plain Ed25519 op) — that belongs with device pairing. And: unofficial WhatsApp clients can get a number **banned**.

## Layout

```
machin-signal/
├── signal.src    # X3DH + Double Ratchet + cipher + loopback self-test (MFL)
├── build.sh
└── README.md
```

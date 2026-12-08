---
title: "Security"
description: "What the handdesk agent exposes on your Mac, what stops another host from sending input, and what is still open."
order: 7
section: "Concepts"
---

handdesk lets a web page post mouse and keyboard events on your Mac, so the agent is the sensitive part. The full model is in [THREAT-MODEL.md](../../THREAT-MODEL.md). This page is the short version.

## What the agent does

- It binds IPv4 loopback by default. The headset reaches it through `adb reverse`.
- `/ws` needs a 128-bit random pairing token. The token is compared in constant time and stored in a file with mode 0600.
- A request whose `Host` is not `localhost`, `127.0.0.1`, `[::1]` or the `--host` name gets 403 (this stops DNS rebinding). `Origin` must equal `Host`.
- WebSocket frames are capped at 1 MiB, HTTP headers at 16 KiB, sessions at 8, and an upgrade must finish within 10 s.
- Numbers in events are range-checked and clamped. Text is capped and sent in chunks.
- When a session ends, the agent releases any held mouse button and modifier keys.
- The screen stream goes only to the authenticated client. There is no cloud and no telemetry.

## What you should know

- The pairing token sits in the Quest Browser's `localStorage`. Anyone with the headset's browser profile has it.
- The pairing URL is printed to your terminal. Do not paste it in a shared place.
- Release files carry a SHA-256 file but no build attestation. The agent is not code-signed or notarized by Apple.
- `--lan` opens the agent to your network. Leave it off unless you need it.

These are listed as accepted and open in the threat model, last reviewed 2026-11-26.

## Report a vulnerability

Use "Report a vulnerability" on the repository's Security tab. Do not open a public issue ([SECURITY.md](../../SECURITY.md)).

---
title: "Connect over Wi-Fi"
description: "Drop the USB cable: switch adb to Wi-Fi once, let the agent reconnect, and keep a bookmark in the Quest Browser."
order: 6
section: "Guides"
---

The cable is needed only once. After that the agent reconnects the headset over Wi-Fi by itself, until the headset restarts.

## Switch adb to Wi-Fi

With the headset on USB and the Mac and headset on the same network:

```bash
scripts/handdesk wifi
```

The agent runs `adb tcpip 5555`, reads the headset's Wi-Fi address, connects to it, and prints `<address>:5555`. The agent remembers the address and reconnects on its own.

## Bookmark the page

Open `http://localhost:8787/` in the Quest Browser and bookmark it. The pairing token stays in the page's storage, so the bookmark needs no `?t=` part.

## Keep the agent running

```bash
scripts/handdesk launchagent install
```

Then `scripts/handdesk open` opens the page on every connected headset.

## Without adb

If you cannot use `adb`, the agent can serve HTTPS on your local network:

```bash
handdesk start --lan --tls-p12 FILE --host NAME
```

The certificate must be for a name that resolves to the Mac. WebXR needs a secure context, which is why the default uses `localhost` through `adb reverse` ([docs/decisions.md](../../docs/decisions.md), D1). The `handdesk cert` commands automate a certificate with Let's Encrypt and a Cloudflare DNS record. They rely on a SOPS file and a Cloudflare token that the repository does not describe, so this guide does not cover them.

> [!WARNING]
> `--lan` makes the agent reachable from your network. The only protection is the pairing token and the certificate. The LaunchAgent leaves it off unless you pass `--lan` ([docs/decisions.md](../../docs/decisions.md), D37).

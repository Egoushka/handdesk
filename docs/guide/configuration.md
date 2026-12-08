---
title: "Configuration"
description: "Every handdesk command, start option, helper script command and file the agent reads or writes on the Mac."
order: 3
section: "Reference"
---

handdesk has no configuration file for the agent. You configure it with start options. The commands below are those of the `handdesk` binary; the helper script `scripts/handdesk` builds it first and passes its arguments on ([scripts/handdesk](../../scripts/handdesk)).

## Commands

| Command | What it does |
|---|---|
| `handdesk start [options]` | Runs the agent: serves the page and the WebSocket, captures displays. |
| `handdesk doctor` | Prints the two permissions, your displays, whether virtual displays are available and where `adb` is. |
| `handdesk token` | Prints the pairing token. It is created on first use. |
| `handdesk wifi` | Switches `adb` to Wi-Fi. The headset must be on USB once. See [Connect over Wi-Fi](wifi.md). |
| `handdesk open [--port 8787]` | Opens the page on every connected headset. |
| `handdesk logs [-n 50]` | Prints the last lines of the JSON log. |
| `handdesk launchagent install [start options]` | Installs a LaunchAgent that starts the agent at login. |
| `handdesk launchagent uninstall` | Removes it. |
| `handdesk cert issue`, `renew`, `status` | Manages a trusted HTTPS certificate for Wi-Fi use. Not covered here: see [Connect over Wi-Fi](wifi.md#without-adb). |

Any other first word prints the usage text.

## Start options

| Option | Default | Meaning |
|---|---|---|
| `--port N` | `8787` | Port of the page and the WebSocket. |
| `--web DIR` | next to the binary, or `web/dist` | Directory of the built page. The helper script passes `web/dist`. |
| `--magnify keys\|gesture` | `keys` | How the zoom gesture reaches macOS: `keys` sends Cmd + and Cmd -; `gesture` sends a real magnify gesture event. |
| `--invert-scroll` | off | Reverses the scroll direction. |
| `--fps N` | `60` | Capture rate, 1 to 120. |
| `--bitrate N` | `25000000` | Video bitrate in bits per second. |
| `--max-width N` | `2560` | Widest video frame in pixels, at least 320. |
| `--no-adb` | off | Do not run `adb` (no `adb reverse`, no reconnects). |
| `--lan` | off | Also listen on the LAN address. Needs `--tls-p12`. |
| `--tls-p12 FILE` | none | PKCS#12 certificate for the LAN listener. |
| `--host NAME` | none | The host name the certificate is for. |
| `--no-lan` | off | Never turn the LAN listener on, even when a certificate from `handdesk cert issue` exists. |
| `--log-level info\|debug` | `info` | `debug` also logs input types. Typed text and the token are never logged. |

An unknown option stops the agent with `unknown option <name>`. `launchagent install` writes `--no-lan` unless you pass `--lan` ([docs/decisions.md](../../docs/decisions.md), D37).

## Files on the Mac

| Path | What it holds |
|---|---|
| `~/Library/Application Support/handdesk/token` | The pairing token, mode 0600. |
| `~/Library/Logs/handdesk.log` | The structured JSON log. `handdesk logs` reads it. |
| `~/Library/Logs/handdesk.out.log` | What launchd captures when the agent runs as a LaunchAgent. |
| `~/Library/LaunchAgents/online.hrabovskyi.handdesk.plist` | The LaunchAgent, after `launchagent install`. |

## Environment

The helper script and the agent read no environment variables of their own. The web tests and screenshot scripts use `CHROME_BIN` to find a Chromium binary ([CLAUDE.md](../../CLAUDE.md)); a user does not need it.

## Build commands

```bash
cd web && npm ci && npm run check && npm test && npm run build && npm run e2e
cd agent && swift build -c release && swift run core-tests
```

The first line checks the page: types, unit tests, a build and a headless WebXR check. The second builds the agent and runs the event-mapping tests (macOS only). See the [README](../../README.md#development).

## Ports

| Port | Where | What |
|---|---|---|
| 8787 | the Mac, loopback | The page and `/ws`. The headset reaches it through `adb reverse`. |
| 5555 | the headset | `adb` over Wi-Fi, after `handdesk wifi`. |

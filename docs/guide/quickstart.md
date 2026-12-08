---
title: "Quickstart"
description: "Build the agent on your Mac, grant two permissions, and open your displays on a Meta Quest 3."
order: 2
section: "Get started"
---

This page takes you from nothing to your Mac displays in the headset.

## Requirements

On the Mac:

- macOS 14 or newer (`platforms: [.macOS(.v14)]` in [agent/Package.swift](../../agent/Package.swift)).
- Xcode command line tools, for `swift` (the package needs swift-tools-version 5.10).
- Node 22 (the release workflow builds with Node 22: [.github/workflows/release.yml](../../.github/workflows/release.yml)).
- `adb`, from Homebrew's `android-platform-tools`. The agent looks for it at `/opt/homebrew/bin/adb` and `/usr/local/bin/adb`.

On the headset:

- A Meta Quest 3 in developer mode, connected to the Mac by USB, with USB debugging allowed.

## Install

There is no installer. Build from a clone:

```bash
git clone https://github.com/Egoushka/handdesk
cd handdesk
```

> [!NOTE]
> The README says a prebuilt Mac package is attached to each release. The v0.4.0 release had no files attached when these docs were written, because of a publish bug that the release workflow has since been fixed for. Check [the releases page](https://github.com/Egoushka/handdesk/releases); if a `handdesk-<tag>-macos-arm64.tar.gz` is there, you can use it instead of building.

## Run it

```bash
scripts/handdesk start
```

The script builds what is missing: the page (`npm ci && npm run build` in `web/`) and the agent (`swift build -c release` in `agent/`). It signs the binary with a local identity, then runs `handdesk start`. The first run takes a while.

When the agent is up it prints one line:

```text
Open on the Quest: http://localhost:8787/?t=<pairing token>
```

## Grant the two permissions

macOS asks for two permissions, and only you can grant them:

- Screen Recording, so the agent can capture your displays.
- Accessibility, so it can post mouse and key events.

Grant both in System Settings > Privacy & Security. To see which are missing, run:

```bash
scripts/handdesk doctor
```

## Open it on the headset

1. Put on the Quest with the USB cable connected.
2. Open exactly the URL the agent printed in the Quest Browser. The agent runs `adb reverse tcp:8787 tcp:8787`, so `localhost` on the headset is the Mac. `localhost` is a secure context, which WebXR needs, so there is no certificate to accept.
3. Press **Enter AR (passthrough)**, or **Enter VR (environment)**.

You can also run `scripts/handdesk open` on the Mac to open the page on every connected headset.

## How you know it worked

- The terminal shows `Open on the Quest:` and no `rejected` or `error` lines.
- `scripts/handdesk doctor` prints both permissions as `granted` and lists your displays.
- In the headset, the status line says `Connected: N display(s)` and your Mac screen appears as a panel.
- Pinching at the panel moves the Mac's cursor and clicks.

If something else happens, see [Troubleshooting](troubleshooting.md).

## Keep it running

To start the agent at login:

```bash
scripts/handdesk launchagent install
```

Under launchd the agent does not print the pairing URL (it would end up in a log file). Run `scripts/handdesk open` to open the page on the headset. To undo the install:

```bash
scripts/handdesk launchagent uninstall
```

See [Connect over Wi-Fi](wifi.md) to stop needing the cable.

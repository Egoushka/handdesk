---
title: "Overview"
description: "handdesk lets you use your Mac on a Meta Quest 3 with your hands: pinch to click, scroll, zoom, switch Spaces and type on a virtual keyboard."
order: 1
section: "Get started"
---

handdesk shows your Mac's displays as panels in a Meta Quest 3 headset and turns your hand movements into Mac mouse and keyboard events. You pinch to click, use two fingers to scroll, swipe with three fingers to switch Spaces, and type on a virtual keyboard on your real desk.

## Who it is for

You own a Mac and a Meta Quest 3 and want a large desktop you can work in with your hands. You are comfortable with a terminal on the Mac and with putting the Quest in developer mode.

## How it works in one paragraph

A small agent runs on the Mac. It captures the displays with ScreenCaptureKit, encodes them as H.264 and serves them, with a web page, on `http://localhost:8787`. You open that page in the Quest Browser (there is no APK and no store). The page reads your hand joints with WebXR, classifies gestures in TypeScript, and sends JSON events back to the agent over one WebSocket. The agent posts them to macOS as mouse and key events (CGEvent). The Quest reaches the Mac through `adb reverse`, so `localhost` on the headset is the Mac.

## What it does not do

- It does not run on Windows or Linux. The agent needs macOS 14 or newer ([agent/Package.swift](../../agent/Package.swift)).
- It does not forward Mac audio, sync the clipboard, show Mac notifications in space or take dictation. The README lists these as not built.
- It is not signed or notarized by Apple. The build is signed with a local identity so macOS keeps your permission grants across rebuilds ([docs/decisions.md](../../docs/decisions.md), D21).
- It has no cloud service and no telemetry. The stream goes only to the paired headset ([THREAT-MODEL.md](../../THREAT-MODEL.md)).
- The gesture thresholds are starting values that have not been tuned on a headset (README).

## Where it stands

The latest release is v0.4.0. Releases are listed at [github.com/Egoushka/handdesk/releases](https://github.com/Egoushka/handdesk/releases). The project is MIT licensed ([LICENSE](../../LICENSE)).

## Where to go next

- [Quickstart](quickstart.md): build, start and open it on the headset.
- [Gestures and modes](gestures.md) and [Typing](typing.md): how to use it.
- [Connect over Wi-Fi](wifi.md): drop the cable.
- [Configuration](configuration.md): every command and flag.
- [Troubleshooting](troubleshooting.md): permissions, pairing, adb.
- [Security](security.md): what the agent allows and refuses.

## Report a problem

Open an issue at [github.com/Egoushka/handdesk/issues/new/choose](https://github.com/Egoushka/handdesk/issues/new/choose). Include:

- the handdesk version (`v0.4.0`, or the commit) and your macOS version;
- the headset and its browser version;
- the command you ran and what you did on the headset;
- the last lines of `handdesk logs`, without the pairing token.

To report a security problem, use "Report a vulnerability" on the repository's Security tab instead of a public issue ([SECURITY.md](../../SECURITY.md)).

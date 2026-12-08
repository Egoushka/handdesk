---
title: "Troubleshooting"
description: "Symptoms you can see on the Mac or in the headset, each with its cause and fix: permissions, pairing, adb, ports and Wi-Fi."
order: 8
section: "Guides"
---

Each heading is what you see. Messages are copied from the code. For anything not here, run `scripts/handdesk logs` and read the last lines.

## "Screen Recording: NOT granted" or "Accessibility: NOT granted"

`handdesk doctor` prints these lines. In the headset the status line also says "Screen Recording is not granted on the Mac" or "Accessibility is not granted on the Mac: clicks and keys will not work".

Cause: macOS has not been given the permission. Only you can grant it.

Fix: open System Settings > Privacy & Security, then Screen Recording and Accessibility, and enable handdesk in both. Run `scripts/handdesk doctor` again.

If the grants disappear after a rebuild, build with `scripts/handdesk`. It signs the binary with a local identity so macOS keeps the grants ([docs/decisions.md](../../docs/decisions.md), D21).

## The headset says "No pairing token: open the URL that `handdesk start` printed"

Cause: the page was opened without `?t=...` and has no saved token.

Fix: open the exact URL from the agent's `Open on the Quest:` line. `scripts/handdesk open` opens it for you. `handdesk token` prints the token if you need it.

## The page loads but never connects ("Waiting for the Mac agent")

Cause: the agent is not running, or it refused the connection. The agent logs a `rejected` line with `why` set to `host` or `auth`.

Fix: check `scripts/handdesk logs`.

- `why: auth`: the token in the headset does not match. Open the printed URL again so the page stores the new token.
- `why: host`: the page was opened under a name the agent does not accept. Use `http://localhost:8787/`, or the `--host` name you started with.

## The Quest Browser cannot open `localhost:8787`

Cause: `adb reverse` is not in place, so `localhost` on the headset is not the Mac.

Fix: connect the headset by USB and allow debugging in the headset. Run `scripts/handdesk doctor` to see where `adb` was found. The agent logs `reverse_set` when it succeeds and `reverse_failed` when it does not.

## "adb not found: install android-platform-tools"

Cause: the agent looks for `adb` at `/opt/homebrew/bin/adb` and `/usr/local/bin/adb` only.

Fix: install it with Homebrew's `android-platform-tools`. Or start with `--no-adb` and use `--lan` ([Connect over Wi-Fi](wifi.md#without-adb)).

## "connect the headset by USB once, with debugging allowed, then run this again"

Cause: `handdesk wifi` found no headset on USB.

Fix: plug the headset in and accept the debugging prompt inside it. Run `handdesk wifi` again. The other errors of this command are `adb tcpip failed`, "the headset has no Wi-Fi address (is it on Wi-Fi?)" and `adb connect failed`; they mean the headset is not on the same network or refused the connection.

## Wireless adb fails with "No route to host" when the agent runs at login

Cause: a known open issue. macOS can block Homebrew's `adb` from reaching the local network when the adb server was not started from a terminal. See [issue 8](https://github.com/Egoushka/handdesk/issues/8).

Fix: not fixed yet. Start the agent from a terminal with `scripts/handdesk start`, or use the USB cable.

## "cannot listen on port 8787"

Cause: another program uses the port, or another copy of the agent is running.

Fix: stop the other copy, or pass `--port N`. Run `handdesk open --port N` to open the page on the new port.

## "no active displays"

Cause: macOS reports no active display.

Fix: attach or wake a display, then start the agent again (the code does not say more about the cause).

## "--lan needs --tls-p12"

The full message is `--lan needs --tls-p12 (WebXR needs a secure context; see docs/decisions.md D1)`.

Cause: WebXR needs a secure context, and a plain HTTP LAN address is not one.

Fix: pass `--tls-p12 FILE` with a certificate for a name that resolves to the Mac, or use `adb reverse` and `localhost`.

## Pinches click, but typing does nothing, or the status line says clicks and keys will not work

Cause: Accessibility is not granted. The video works with only Screen Recording.

Fix: grant Accessibility as above.

## "This browser has no WebCodecs", "WebXR is not available here" or "supports neither immersive-ar nor immersive-vr"

Cause: the page was opened in a browser that cannot decode the video or start a WebXR session, for example a desktop browser.

Fix: open it in the Quest Browser on the headset.

## "Could not start immersive-ar: ..."

The text after the colon is the browser's own error name and message.

Cause: the headset refused the session. A `SecurityError` often means the page is not in a secure context; a `NotSupportedError` means the mode or a feature is not available.

Fix: use the `localhost` URL through `adb reverse`. Try **Enter VR** if passthrough is refused.

## Gestures do not do what you expect

Cause: the gesture thresholds are starting values that have not been tuned on a headset. A mode may also not allow that gesture ([Gestures and modes](gestures.md#modes)).

Fix: switch mode from the menu. Turn on the Help box by your left hand to see the last gesture, pinch strength and tracking state.

## Report a problem

Open an issue at [github.com/Egoushka/handdesk/issues/new/choose](https://github.com/Egoushka/handdesk/issues/new/choose). Include:

- the handdesk version and your macOS version;
- the headset and its browser version;
- the command you ran and what you did in the headset;
- the last lines of `scripts/handdesk logs`, with the pairing token removed.

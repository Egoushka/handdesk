<picture>
  <source media="(prefers-color-scheme: dark)" srcset=".github/readme/banner-dark.svg">
  <img alt="handdesk: Use your Mac on a Meta Quest 3 with your hands: pinch to click, two fingers to scroll, three-finger swipes for Spaces, and a virtual keyboard you type on at your real desk." src=".github/readme/banner-light.svg" width="100%">
</picture>

<p>
  <a href="https://github.com/Egoushka/handdesk/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/Egoushka/handdesk/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="Licence: MIT" src="https://img.shields.io/badge/licence-MIT-5f5a51"></a>
</p>

Use your Mac on a Meta Quest 3 with your hands: pinch to click, two fingers to scroll, three-finger swipes for Spaces, and a virtual keyboard you type on at your real desk.

<!-- readme:status:start -->
**Active**. I work on it this month.
<!-- readme:status:end -->

Meta's own Virtual Display forwards a pointer, scroll and a keyboard. It does not map hand gestures to macOS pinch-zoom,
rotate or three-finger swipes, and I found no app that does. handdesk is a small agent on the Mac plus a web page in
the Quest Browser (no APK, no store) that fills that gap: a large desktop you work in with your hands, and a keyboard
on the real desk, because touching a surface is what makes typing fast.

<img alt="The handdesk page in headless Chromium: two Mac panels, a window panel and the radial menu" src=".github/readme/demo.png" width="100%">

<sub>The handdesk page itself, rendered from <code>web/preview.html</code> by <code>web/scripts/shots.mjs</code> in headless Chromium: sample pictures stand in for the live Mac displays a headset would stream.</sub>

## Quickstart

The web half (gesture classifier, keyboard, panels, wire protocol) builds and tests anywhere Node 22 runs; no headset,
no Mac, no account.

```sh
git clone https://github.com/Egoushka/handdesk && cd handdesk/web
npm ci
npm run check
npm test
npm run build
```

`npm test` runs the classifier, keyboard, panel and protocol tests on synthetic hand-joint fixtures (241 tests in
11 files on `main` today); `npm run build` writes the page the agent serves to `web/dist`.

### On a Mac with a Quest 3

This part needs a Mac (macOS 14 or newer, Xcode command line tools, Node 22) and a Meta Quest 3 in developer mode,
connected over USB, with `adb` from Homebrew's `android-platform-tools`:

```text
git clone https://github.com/Egoushka/handdesk && cd handdesk
scripts/handdesk start
```

It prints a URL such as `http://localhost:8787/?t=<pairing token>`. Open exactly that URL in the Quest Browser, then
press Enter AR. The agent runs `adb reverse tcp:8787 tcp:8787`, so `localhost` on the headset is the Mac: `localhost`
counts as a secure context, which WebXR requires, so there is no certificate to accept.

- `scripts/handdesk doctor` shows which permissions are missing. macOS asks for two, and only you can grant them:
  Screen Recording (to capture the displays) and Accessibility (to post mouse and key events). The build signs the
  binary with a local identity, so the grants survive rebuilds ([D21](docs/decisions.md)).
- `scripts/handdesk launchagent install` keeps the agent running at login.
- `scripts/handdesk wifi` (headset on USB once) switches adb to Wi-Fi; the agent remembers the address and reconnects
  on its own until the headset restarts. Bookmark `http://localhost:8787/` in the Quest Browser: the pairing token is
  kept in the page's storage. `scripts/handdesk open` opens the page on the headset.
- Without `adb`, `--lan --tls-p12 FILE` serves HTTPS on the local network with a certificate you provide for a name
  that resolves to the Mac ([D1](docs/decisions.md)).

### Install a prebuilt package

A prebuilt Apple silicon Mac package (macOS 14 or newer; the agent plus the page) is attached to each [release](https://github.com/Egoushka/handdesk/releases). This needs a Mac, so it is not part of the proven quickstart:

```text
tag=$(curl -fsSL https://api.github.com/repos/Egoushka/handdesk/releases/latest | grep -o '"tag_name": *"[^"]*"' | cut -d'"' -f4)
curl -fsSLO "https://github.com/Egoushka/handdesk/releases/download/$tag/handdesk-$tag-macos-arm64.tar.gz"
curl -fsSL "https://github.com/Egoushka/handdesk/releases/download/$tag/handdesk-$tag-macos-arm64.tar.gz.sha256" | shasum -a 256 -c
tar xzf "handdesk-$tag-macos-arm64.tar.gz" && cd "handdesk-$tag-macos-arm64"
```

First run: `./handdesk start` prints the pairing URL to open in the Quest Browser (macOS then asks for Screen Recording and Accessibility). `./handdesk doctor` prints one report for a bug report: version, OS, which settings are set (never their values), and which checks pass. It redacts paths, tokens and private addresses and sends nothing anywhere; paste it into the issue form.

```mermaid
flowchart LR
    Mac["Mac displays"] -->|ScreenCaptureKit| Agent["handdesk agent (Swift)"]
    Agent -->|"H.264 over WebSocket"| Page["WebXR page (Quest Browser)"]
    Page -->|"hand joints"| Classifier["gesture classifier (TypeScript)"]
    Classifier -->|"click, scroll, magnify, swipe, keys"| Page
    Page -->|"JSON events"| Agent
    Agent -->|CGEvent| Mac
```

## What it does

- Renders each Mac display as a panel you can grab with two pinching hands, resize, turn and curve. Passthrough (AR)
  and a dark environment (VR) are one button apart.
- Hand tracking first, controllers as a fallback.
- Gestures (full table in [the spec](docs/specs/handdesk-v0.1.md)):

| Gesture | Mac result |
|---|---|
| Thumb-index pinch, release | left click (two quick pinches double-click) |
| Pinch, move, release | drag |
| Thumb-middle pinch | right click |
| Thumb touches index and middle, move the hand | smooth scroll |
| L shape (thumb and index out), change the gap | zoom (Cmd + / Cmd -) |
| Index, middle, ring out, swipe 10 cm | left/right: Ctrl-Left/Right (Spaces); up: Mission Control; down: App Expose |
| Both hands pinching | move, turn and resize the panel |
| Fingertip within 3 cm of a panel, then through it | touch: tap and drag, like a touchscreen |
| Hold the left palm up | open the menu above it (also controller B or Y, or the Menu handle on a screen's frame) |
| Far pinch on a panel's yellow handle | scale (corners), curve (bottom), move (top bar) |

- Virtual keyboard: ten fingers on the desk, English and Ukrainian (ЙЦУКЕН), sticky Cmd, Ctrl, Opt and Shift, a click
  sound and a key highlight on each press, a word-suggestion strip and an autocorrect that snaps an edge press to the
  likely key. All local, no cloud. Your Bluetooth keyboard keeps working.
- Your hands are drawn from all 25 joints, with a ring that closes as you pinch, and a red notice when tracking is
  lost. The first time, a five-step guide says how to start; it and a one-page gesture sheet are under Menu, Help.
- Environments: passthrough, dim passthrough, night sky, grid. The layout (panel positions, sizes, curve, desk) is
  saved from the menu and restored on start.
- The Mac as a machine: the launcher panel lists running apps and windows and searches Spotlight as you type on the
  virtual keyboard. A window becomes its own panel, and touching it focuses that window. The launcher also adds or
  removes virtual displays and can dim the Mac's own screen.
- The agent keeps a JSON log at `~/Library/Logs/handdesk.log` (connects, disconnects, errors; `--log-level debug` adds
  input types, never typed text or the token). `handdesk logs` tails it.
- Typing never shows up as clicks: hands low over the keyboard are kept out of the pointer gestures.

## What it does not do

- No Mac audio, clipboard sync, notifications in space or dictation yet: they are in the spec, not in the code.
- No Windows or Linux host: the agent uses ScreenCaptureKit and CGEvent, so it is macOS only.
- No store app or APK: the headset side is a web page in the Quest Browser.
- The gesture thresholds are starting values; I have not tuned them on a headset.

## Modes

Open the menu (left palm up, B or Y, or the Menu handle) and tap a mode tile. The Menu handle shows the current mode
and the link state; Help can turn on a box by your left hand with the last gesture, pinch strength, tracking state
and a log of the last 10 gestures.

| Mode | What your hands do |
|---|---|
| Point | aim at a panel, pinch to click, hold and move to drag, squeeze to right-click |
| Touch | poke a panel within reach |
| Trackpad | right hand pinch-moves the cursor (short pinch taps, still hold grabs, squeeze right-clicks); left hand pinch up and down scrolls |
| Type | keyboard on, point and pinch as in Point |
| Arrange | pinch a panel to move it (pull the hand in to bring it closer), pinch a corner to resize, squeeze to snap it in front |
| Real devices | your keyboard and mouse drive the Mac; hands only arrange |

The aim is the headset's own pointer ray and a click is its select event, so a click is what the system says it is.
Panels spawn about 1.4 m away at eye height; the menu has Panels closer and Panels farther.

## Typing

Press **Find desk**, lay both hands flat on the desk for two seconds, and the keyboard snaps to the desk height and the
direction your fingers point. Until then it floats in mid air in poke mode, where a finger has to go through the
plane. A press is a fast downward fingertip move that ends at the plane; a finger resting on the desk never types,
and thumbs press Space. The globe key switches layout.

## Development

```bash
cd web && npm ci && npm run check && npm test && npm run build && npm run e2e   # classifier, keyboard, panel, protocol, headless WebXR check
cd agent && swift build -c release && swift run core-tests                       # agent build and event-mapping tests (macOS only)
```

`npm run e2e` drives a system Chromium (`google-chrome` or `chromium` on PATH, or `CHROME_BIN`). `web/src/gesture` and
`web/src/keyboard` are pure TypeScript with no DOM, tested on synthetic joint fixtures. In the agent, `HandDeskCore`
holds the message decoding, event mapping and WebSocket codec behind an `EventPoster` protocol, so tests run with a
fake poster and need no permissions.

## Docs

- [User guide](https://hrabovskyi.online/projects/handdesk/docs/) (source in [docs/guide](docs/guide/index.md)) ·
  [Spec](docs/specs/handdesk-v0.1.md) · [Decisions](docs/decisions.md) · [Threat model](THREAT-MODEL.md)

## Help and feedback

- **Something broke or surprised you:** [open an issue](https://github.com/Egoushka/handdesk/issues/new/choose). Say
  your macOS version and headset software version, and paste the lines of `handdesk logs` around the problem (they
  never hold typed text or the pairing token).
- **A security problem:** follow [SECURITY.md](SECURITY.md), not a public issue.

## Licence

MIT, see [LICENSE](LICENSE).

<!-- readme:footer:start -->
---

<sub>Made by [Yehor Hrabovskyi](https://hrabovskyi.online) · [MIT licence](LICENSE).</sub>
<!-- readme:footer:end -->

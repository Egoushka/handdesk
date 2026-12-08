---
title: "Gestures and modes"
description: "How to click, drag, scroll, zoom, swipe between Spaces and move panels with your hands, and how the six modes change what your hands do."
order: 4
section: "Guides"
---

You work in handdesk with hand tracking first. Controllers work as a fallback.

## Open the menu

Hold your left palm up. The menu appears above it. Touch an item with your other index finger. Turn the palm away to close it. You can also open the menu with controller buttons B or Y, or with the Menu handle on the frame of a screen ([CLAUDE.md](../../CLAUDE.md), v0.4.0 notes; `web/src/input/palmMenu.ts`).

The first time, a five-step guide says how to start. It and a one-page gesture sheet are under Menu, Help.

## Gestures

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
| Far pinch on a panel's yellow handle | scale (corners), curve (bottom), move (top bar) |

This table is from the README and the [v0.1 spec](../../docs/specs/handdesk-v0.1.md). The window you aim at depends on the mode below: clicks come from the headset's own select ray, one mode at a time ([docs/decisions.md](../../docs/decisions.md), D33). Thresholds are starting values that have not been tuned on a headset, so a gesture can need a few tries.

## Modes

Open the menu and tap a mode tile. The Menu button shows the current mode and the link state.

| Mode | What your hands do |
|---|---|
| Point | aim at a panel, pinch to click, hold and move to drag, squeeze to right-click |
| Touch | poke a panel within reach |
| Trackpad | right hand pinch-moves the cursor; left hand pinch up and down scrolls |
| Type | keyboard on, point and pinch as in Point |
| Arrange | pinch a panel to move it, pinch a corner to resize, squeeze to snap it in front |
| Real devices | your keyboard and mouse drive the Mac; hands only arrange |

In Trackpad mode a short pinch taps, a still hold grabs, and a squeeze right-clicks.

## Panels

- Each Mac display is a panel. Panels spawn about 1.4 m away at eye height. The menu has Panels closer and Panels farther.
- A window from the launcher becomes its own panel. Touching it focuses that window. The launcher lists running apps and windows and searches Spotlight as you type on the virtual keyboard.
- The launcher also adds or removes virtual displays, and can dim the Mac's own screen.
- Passthrough (AR) and a dark environment (VR) are one button apart. Environments are passthrough, dim passthrough, night sky and grid.
- The layout (panel positions, sizes, curve, desk) is saved from the menu and restored on start.

## See what the headset sees

Help can turn on a box by your left hand with the last gesture, pinch strength, tracking state and a log of the last 10 gestures. Use it when a gesture does not do what you expect.

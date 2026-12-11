# PenChalk

[![Latest release](https://img.shields.io/github/v/release/cloud9209/penchalk)](https://github.com/cloud9209/penchalk/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/cloud9209/penchalk/total)](https://github.com/cloud9209/penchalk/releases)
[![License: MIT](https://img.shields.io/github/license/cloud9209/penchalk)](LICENSE)

Draw on your Mac screen while you teach, present, or record.

![PenChalk drawing over a code editor and showing pressed keys](docs/demo.gif)

I record coding lectures, and I kept needing three things at once: a pen that works over any app, a way to show which keys I just pressed, and a toolbar that stays out of the recording. So I built this.

## Features

- **Draw over anything.** Press `⌥Tab` and draw on top of any app, on every display. Brush strokes are smoothed as you draw.
- **Shapes.** Arrow, line, rectangle, and ellipse. Hold `Shift` for squares, circles, and 45° lines.
- **Drawings stay until you leave.** Nothing fades out on a timer. Turning drawing mode off clears the screen; turn it back on and press `⌘Z` to bring the drawings back.
- **Show pressed keys.** When turned on, every key you press while drawing mode is on appears in large keycaps near the bottom of the screen and fades after a moment. Useful when you explain shortcuts.
- **A toolbar only you can see.** The toolbar is excluded from macOS screen capture, so it does not show up in screenshots or recordings made with the system capture. Your drawings and the keycaps do. Other recording tools may behave differently.
- **Automatic updates.** New versions download in the background and install when you quit the app, so no update window interrupts a recording.

## Install

Download the latest `PenChalk-x.y.z.dmg` from [Releases](../../releases/latest), open it, and drag `PenChalk.app` to your Applications folder. The app is signed and notarized. It runs on macOS 13 or later, on Apple Silicon and Intel.

PenChalk lives in the menu bar. It has no Dock icon. The first time you open it, a short guide shows where it is and how to start.

## Shortcuts

| Key | Action |
|---|---|
| `⌥Tab` | Start or stop drawing |
| `B` `A` `L` `R` `E` | Brush, arrow, line, rectangle, ellipse |
| `Shift` + drag | Square, circle, or a line snapped to 45° |
| `1` to `6` | Red, yellow, green, blue, white, black |
| `[` `]` | Thinner, thicker |
| `⌘Z` `⇧⌘Z` | Undo, redo |
| `⌫` | Clear everything (undo brings it back) |
| `Esc` | Stop drawing |

Tool and color keys work by key position, so they work the same with a non-English input source.

You can also click everything in the toolbar. Each button shows its shortcut.

## Showing pressed keys

Turn it on with the keyboard button in the toolbar or from the menu bar menu. There is no shortcut for it on purpose: any key could be the one you want to show.

- Keys are shown only while drawing mode is on (`⌥Tab`). Outside drawing mode PenChalk does not listen to the keyboard at all, so normal typing never shows up.
- Combinations with a modifier replace what is on screen. Keys pressed one after another without a modifier line up in a row, up to eight.
- While drawing mode and this option are both on, every key you press is shown. Keys typed into fields that macOS protects (secure text fields) never reach the app.

## Permissions and privacy

- Showing pressed keys needs the **Input Monitoring** permission. macOS asks the first time you turn it on. Drawing does not need any permission.
- Pressed keys are shown on screen and then discarded. Nothing is stored, logged, or sent anywhere.
- The app makes two kinds of network requests: checking for updates, and anonymous usage counts.
- **Anonymous usage counts** go to [PostHog](https://posthog.com). They are: the app opened, drawing mode started, how many shapes of each tool were drawn in one drawing session, and showing pressed keys turned on. Each comes with the app version, the macOS version, and a random ID created on first launch. Key contents, drawings, screenshots, files, and accounts are never sent. Turn it off with **Share Anonymous Usage Stats** in the menu bar menu. See [`UsageStats.swift`](Sources/PenChalk/UsageStats.swift) for exactly what is sent.

The source is here so you can check.

## Build from source

Requires Xcode 15 or later.

```sh
./scripts/build-app.sh                       # development build at build/PenChalk.app
open build/PenChalk.app
.build/release/PenChalk --selftest /tmp     # checks the drawing code without opening a window
```

`./scripts/build-release.sh` makes a universal, Developer ID signed build. `./scripts/release.sh` also notarizes it and makes the dmg, the update zip, and the update feed.

To toggle drawing mode from another tool, post the distributed notification `club.vibebuild.penchalk.toggle`.

## How it is put together

- `StrokeSmoother` joins mouse points into cubic Bézier segments. Every fifth point is moved to the midpoint of its neighbours so segments meet without a corner.
- `CanvasView` turns mouse input into one layer per shape. `ShapePath` computes the shape outlines.
- `History` is the undo and redo stack shared by all displays.
- `OverlayWindow` is the transparent window that covers a display.
- `ToolbarWindow` holds the toolbar and is excluded from screen capture.
- `KeystrokeMonitor`, `KeystrokeFormatter`, and `KeystrokeWindow` listen for keys, turn them into keycaps, and show them.
- `AppUpdater` wraps [Sparkle](https://sparkle-project.org) for automatic updates.

Code comments are in Korean. A Korean version of this document is at [docs/README.ko.md](docs/README.ko.md).

## Feedback

Choose **Send Feedback…** in the menu bar menu, or email [info@projact.kr](mailto:info@projact.kr). Bug reports and ideas are welcome as [GitHub issues](https://github.com/cloud9209/penchalk/issues) too.

## License

MIT. See [LICENSE](LICENSE).

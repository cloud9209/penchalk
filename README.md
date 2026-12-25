# PenChalk

**English** | [한국어](README.ko.md)

[![Latest release](https://img.shields.io/github/v/release/cloud9209/penchalk)](https://github.com/cloud9209/penchalk/releases/latest)
[![Downloads](https://img.shields.io/github/downloads/cloud9209/penchalk/total)](https://github.com/cloud9209/penchalk/releases)
[![License: MIT](https://img.shields.io/github/license/cloud9209/penchalk)](LICENSE)

Draw on your Mac screen while you teach, present, or record.

![Drawing over a code editor with PenChalk: a pencil underline, a highlighter picked from the toolbar menu, a filled ellipse, an arrow in a color taken with the eyedropper, and the eraser, with the pressed keys shown](docs/demo.gif)

I record coding lectures, and I kept needing three things at once: a pen that works over any app, a way to show which keys I just pressed, and a toolbar that stays out of the recording. So I built this.

## Features

- **Draw over anything.** Press `⌥Tab` and draw on top of any app, on every display. The line starts right where you touch and follows the tip without lag.
- **Four pens.** Pencil with a grain texture, pen, brush (a flat tip, thin or thick by direction), and highlighter.
- **Pressure.** Press harder for a thicker line with a pen tablet, an Apple Pencil over Sidecar, or a Force Touch trackpad. With a mouse, faster strokes come out a little thinner.
- **A cursor that shows your brush.** The cursor is the pen tip itself, at its real size, shape, and color, so you see how thick the line will be before you draw.
- **A paint bucket.** Click inside a closed shape to fill it with color. Small gaps in a hand-drawn outline still count as closed. Click anywhere else to cover the whole screen, like a blank board. Your lines stay on top.
- **Opacity by number.** Type `3` for 30%, `35` for 35%, `100` for 100%. All pens share it, and the highlighter stays see-through even at 100%.
- **An eraser that rubs out only what it touches.** Drag over part of a stroke or shape and just that part disappears. `⌘Z` brings back one rub at a time. The eraser keeps its own size, separate from the pens.
- **Move, resize, rotate.** Drag a rectangle around part of your drawing, or press `⌘A` for all of it, and a box with handles appears. Drag inside the box to move it, a square handle to resize it, or the round handle or just outside a corner to rotate it. Hold `Shift` to keep the proportions, or `⌥` to resize from the center. `⌫` deletes what is selected.
- **A custom color.** Click the rainbow swatch in the toolbar to open the macOS color picker and choose any color.
- **An eyedropper.** Press `⌥`, then click any color on the screen to draw with it. A thick ring around the magnifier shows the color you are about to pick (needs the Screen Recording permission, see below). It becomes your custom color.
- **Shapes.** Arrow, line, rectangle, and ellipse. Hold `Shift` for squares, circles, and 45° lines.
- **Straight strokes.** Hold `Shift` and drag with any pen to draw a level or upright line. Or place a dot, then hold `Shift` and click somewhere else to join the two with a straight line. Keep clicking to add more.
- **Drawings stay until you leave.** Nothing fades out on a timer. Turning drawing mode off clears the screen; turn it back on and press `⌘Z` to bring the drawings back.
- **Show pressed keys.** When turned on, every key you press while drawing mode is on appears in large keycaps near the bottom of the screen and fades after a moment. Useful when you explain shortcuts.
- **A toolbar only you can see.** The toolbar is excluded from macOS screen capture, so it does not show up in screenshots or recordings made with the system capture. Your drawings and the keycaps do. Other recording tools may behave differently. To show the toolbar in recordings, turn on **Show Toolbar in Recordings** in the menu bar menu.
- **Automatic updates.** New versions download in the background and install when you quit the app, so no update window interrupts a recording.

## Install

Download the latest `PenChalk-x.y.z.dmg` from [Releases](../../releases/latest), open it, and drag `PenChalk.app` to your Applications folder. The app is signed and notarized. It runs on macOS 13 or later, on Apple Silicon and Intel.

PenChalk lives in the menu bar. It has no Dock icon. The first time you open it, a short guide shows where it is and how to start.

## Shortcuts

| Key | Action |
|---|---|
| `⌥Tab` | Start or stop drawing |
| `B` | Pen. Press again for the next one: pencil, pen, brush, highlighter |
| `0` to `9` | Opacity: `3` is 30%, `35` is 35%, `100` is 100%, `0` is 100% |
| `E` | Eraser |
| `F` | Paint bucket |
| `M` | Select an area by dragging. Then move, resize, or rotate what is inside with the box, or delete it with `⌫`. Hold `Shift` to keep the proportions, move straight, or rotate in 15° steps, and `⌥` to resize from the center |
| `⌘A` | Select the whole drawing |
| `A` `L` `R` `O` | Arrow, line, rectangle, ellipse |
| `Shift` + drag | With a pen, a straight horizontal or vertical stroke. With a shape, a square, a circle, or a line snapped to 45° |
| `Shift` + click | With a pen, a straight line from the end of your last stroke to where you click |
| `⇧1` to `⇧6` | Red, yellow, green, blue, white, black |
| `⌥` | Eyedropper: click anywhere on the screen to pick its color, or press, drag, and let go on the color you want. Tap it to keep the magnifier open until you click or press `Esc`, or hold it and let go to close. Over a selection box, `⌥` resizes from the center instead |
| `⇧7` | Your custom color |
| `[` `]` | Thinner, thicker (with the eraser selected, only the eraser size changes) |
| `⌘Z` `⇧⌘Z` | Undo, redo |
| `Q` or `⌫` | Clear everything (undo brings it back). With the selection tool, `⌫` clears only what is selected |
| `Esc` | Drop the selection or close a menu. It never stops drawing, so pressing it twice cannot wipe your work |

Tool and color keys work by key position, so they work the same with a non-English input source.

You can also click everything in the toolbar. To keep it short, it shows only the current pen, color, and size: click one to open a small menu with the rest. Shortcuts are written under the buttons, in the toolbar and in the menus. A menu closes when you pick a pen or color, press `Esc`, or start drawing. The `×` at the end stops drawing, the same as `⌥Tab`.

Change any shortcut in **Keyboard Shortcuts…** in the menu bar menu. Click a shortcut, then press the new keys. The shortcut for starting and stopping drawing works in every app, so it needs `⌘`, `⌥`, or `⌃`. A key already used by another action is refused. Number keys on their own are kept for opacity. `Esc` and `⌫` cannot be reassigned.

<img src="docs/shortcuts.png" alt="Keyboard Shortcuts window listing every action with its key" width="550">

## Showing pressed keys

Turn it on with the keyboard button in the toolbar or from the menu bar menu. There is no shortcut for it on purpose: any key could be the one you want to show.

- Keys are shown only while drawing mode is on (`⌥Tab`). Outside drawing mode PenChalk does not listen to the keyboard at all, so normal typing never shows up.
- Combinations with a modifier replace what is on screen. Keys pressed one after another without a modifier line up in a row, up to eight.
- While drawing mode and this option are both on, every key you press is shown. Keys typed into fields that macOS protects (secure text fields) never reach the app.

## Permissions and privacy

- Showing pressed keys needs the **Input Monitoring** permission. macOS asks the first time you turn it on. Drawing does not need any permission.
- The eyedropper works without any permission, using the plain macOS magnifier. To see the color in the ring before you click, choose **Allow…** the first time you use the eyedropper, turn on PenChalk under **Screen Recording**, and reopen the app (macOS 14 or later). You can also do this later from the menu bar menu. The screen is read only while the magnifier is open, kept in memory, and discarded when it closes. It is never saved or sent.
- Pressed keys are shown on screen and then discarded. Nothing is stored, logged, or sent anywhere.
- The app makes two kinds of network requests: checking for updates, and anonymous usage counts.
- **Anonymous usage counts** go to [PostHog](https://posthog.com). They are: the app opened, drawing mode started, how many shapes of each tool were drawn in one drawing session, and showing pressed keys turned on. Each comes with the app version, the macOS version, and a random ID created on first launch. Key contents, drawings, screenshots, files, and accounts are never sent. Turn it off with **Share Anonymous Usage Stats** in the menu bar menu.

## Feedback

Choose **Send Feedback…** in the menu bar menu, or email [info@projact.kr](mailto:info@projact.kr). Bug reports and ideas are welcome as [GitHub issues](https://github.com/cloud9209/penchalk/issues) too.

## License

PenChalk 0.1.10 and earlier are under the MIT license. See [LICENSE](LICENSE).

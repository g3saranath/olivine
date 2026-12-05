<p align="center"><img src="docs/images/icon.png" width="128" alt="Olivine app icon: a brass crescent over an obsidian dial"></p>

<h1 align="center">Olivine</h1>

<p align="center">A Pomodoro timer for the Mac menu bar and notch, in obsidian, olive and brass.</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/panel-dark.png">
  <img src="docs/images/panel-light.png" alt="The Olivine panel in four states: ready to start, focusing, in flow past the planned end, and on a break">
</picture>

Olivine lives in the menu bar and wraps around the notch, and it lets you keep going when you're in flow: at the planned end there's no alarm, just a quiet shift, and rest banks one minute for every five you focus.

## What it does

- **Lives in the notch.** Hover over the notch to peek at the time and quick controls; click to open the full panel, click again to close it. When idle, a thin brass mark sits under the notch.
- **Any length you like.** Type `37`, `1h 15m`, `1.5h` or `45:30`, or write it into your intention ("Write report 40m"). Scroll over the face to nudge the time by a minute (⌥ for five), or click the face to set exactly how much is left.
- **Flow, not alarms.** In flow mode the clock counts past the planned end and keeps banking rest. Strict mode starts the break on time instead.
- **Presets and breaks your way.** One-click Classic (25m), Deep work (50m · 10m) and Sprint (15m · 3m), all editable. Breaks are earned or fixed, with long breaks and an optional automatic start for the next block.
- **Honest about stepping away.** Locking or sleeping the Mac pauses the clock. Short trips still count as focus; after a longer one, Olivine asks whether to resume or count the time.
- **Forgiving.** Ending a session or starting a break by mistake can be undone for 12 seconds (⌘Z).
- **Everywhere you need it.** A floating pill that stays above full-screen apps, global shortcuts, `olivine://` links for automation, and desktop widgets.

## The notch island

<p align="center"><img src="docs/images/island.png" width="760" alt="The notch island collapsed and expanded, while ready, focusing, in flow and on a break"></p>

Collapsed on the left, as it sits around the camera notch; expanded on the right, as it opens when you hover.

## Faces

The same timer, five ways to see it. Pick one in Settings › Faces, give any widget its own, or switch from the menu.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/images/faces-dark.jpg">
  <img src="docs/images/faces-light.jpg" alt="All five faces (Eclipse, Tide, Dot matrix, Growth rings, Ascent) in focus, flow, break and ready states">
</picture>

| Face | Focus | Flow drift | Break |
| --- | --- | --- | --- |
| Eclipse | A moon slides over a brass sun | Totality, with a corona | The light returns in olive |
| Tide | A glass vial fills with brass | It brims over | It drains olive |
| Dot matrix | 25 lit dots, one per minute | Spills into a sixth column | Each dot is 12 seconds |
| Growth rings | Today as tree rings | A wide drift ring | A thin olive line |
| Ascent | Climb to the summit | Walk the ridge | Descend into the valley |

The images above are rendered from the app's own SwiftUI views (`Scripts/screenshots.sh`), in the dark or light appearance to match your GitHub theme.

## Design

Olivine started as a set of HTML design boards (in `mockups/`), which the app was built from.

| | |
| --- | --- |
| ![Olivine on a dark desktop during a focus session](docs/images/mockups/01-desktop-dark-focus.jpg) | ![Olivine on a light desktop during a break, with the island expanded](docs/images/mockups/02-desktop-light-break.jpg) |
| ![Faces on the desktop, dark](docs/images/mockups/10-hero-dark-focus.jpg) | ![Faces on the desktop, light](docs/images/mockups/11-hero-light-break.jpg) |
| ![Four twists on the floating pill, dark](docs/images/mockups/03-twists-dark.jpg) | ![Four twists on the floating pill, light](docs/images/mockups/04-twists-light.jpg) |
| ![How a session flows from focus through flow to a break, dark](docs/images/mockups/05-session-flow-dark.jpg) | ![How a session flows from focus through flow to a break, light](docs/images/mockups/06-session-flow-light.jpg) |
| ![Picking a face, dark](docs/images/mockups/12-face-picker-dark.jpg) | ![Picking a face, light](docs/images/mockups/13-face-picker-light.jpg) |
| ![Eight face concepts, dark](docs/images/mockups/08-faces-dark.jpg) | ![Eight face concepts, light](docs/images/mockups/09-faces-light.jpg) |

The face boards explored eight concepts; Eclipse, Tide, Dot matrix, Growth rings and Ascent made it into the app.

![Desktop widgets in both appearances](docs/images/mockups/07-widgets-family.jpg)

## Build and run

Needs macOS 26 and the Swift 6.2+ toolchain. Command Line Tools are enough; Xcode is only needed for the widget extension.

```sh
Scripts/build-app.sh --open      # build/Olivine.app, then launch
Scripts/build-app.sh --install   # copy to /Applications (needed for Open at login)
Scripts/test.sh                  # engine tests (Swift Testing)
Scripts/screenshots.sh           # regenerate the README images in docs/images
```

For design review without clicking through the app, render every face, the island and the panel in both appearances at full size:

```sh
swift build && .build/debug/Olivine --render-faces renders/
```

## Automation

Olivine handles `olivine://` URLs, for Shortcuts, Raycast, Alfred or a script. Lengths can be written any way you'd type them (`40m`, `1h%2015m`, `45:30`):

```sh
open olivine://start            # start a block of your default length
open olivine://start/40m        # start a 40-minute block
open olivine://toggle           # start, pause or resume
open olivine://remaining/12m    # set exactly how much is left
open olivine://extend/10m       # add time (no length: +5 min, +1 min on a break)
open olivine://break/10m        # take a 10-minute break (no length: the one you've earned)
open olivine://length/52m       # change the default length
open olivine://undo             # undo the last ending or break
open olivine://end              # stop without a break
open olivine://face/tide        # eclipse, tide, dotMatrix, growthRings, ascent
open olivine://open             # show the Olivine panel
```

Global shortcuts (Settings › Shortcuts): ⌃⌥P start/pause, ⌃⌥O open Olivine, ⌃⌥B take a break.

## How it's built

```
Sources/
  OlivineCore      Timer engine, commands, ledger, preferences, shared store. No UI; fully tested.
  OlivineUI        Palette tokens, the five faces (SwiftUI Canvas), glyphs, buttons.
  OlivineApp       Menu bar app: popover, notch island, floating pill, Settings, notifications.
  OlivineWidgets   WidgetKit widget with a Face picker and interactive buttons (App Intents).
Tests/             Swift Testing suites for the engine and commands.
Support/           Info.plist and the app icon.
Scripts/           Build, test and screenshot scripts.
mockups/           The HTML design boards (render them with mockups/render.sh).
docs/images/       The images in this README.
```

- **Time is derived from timestamps**, never from a ticking counter, so the menu bar, the island, the widgets and a Mac waking from sleep always agree.
- **The app and the widgets share one set of commands** (`SessionCommand`), so a tap on a widget behaves exactly like a click in the menu. They sync through a shared store plus a Darwin notification.
- **Notifications** are scheduled for the exact end of each stage at the Active interruption level, never Time Sensitive. Flow mode doesn't notify at the planned end at all.
- **Accessibility:** every state pairs colour with a shape and a label (◆ focus, ✦ flow, ○ break), text meets 4.5:1 in both appearances, Increase Contrast is supported, ambient motion stops with Reduce Motion, and every face has a VoiceOver description.

## Adding the widget (Xcode)

The widget code compiles in this package but has to ship as an app extension, which needs Xcode:

1. Create a macOS App project named Olivine and add this package as a local dependency. Add the `Sources/OlivineApp` files to the app target, or keep building the app with the script above.
2. Add a Widget Extension target, link `OlivineWidgets`, and give it one file:
   ```swift
   import OlivineWidgets
   import SwiftUI
   import WidgetKit

   @main
   struct Widgets: WidgetBundle {
       var body: some Widget { OlivineTimerWidget() }
   }
   ```
3. Add an App Group (for example `group.app.olivine`) to both targets, and set `OlivineAppGroup` to that identifier in both Info.plists so the app and the widget share a store.
4. Sign both targets with your team. The widget then appears in the desktop widget gallery, and right-click › Edit Widget offers the Face and Show options.

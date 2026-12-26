<div align="center">
<img src="Resources/DevIsland.png" width="104" alt="DevIsland icon">

# DevIsland

**Monitor CPU and memory from the notch on your Mac.**

[![Build DevIsland](https://github.com/fugrace/DevIsland/actions/workflows/build.yml/badge.svg)](https://github.com/fugrace/DevIsland/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-55efc4)](LICENSE)
&nbsp; macOS 14+ · Apple silicon · SwiftUI & AppKit

[Build from source](#build-from-source) · [Customize your panel](#customize-your-panel) · [Gallery](#gallery) · [Privacy](#privacy-and-permissions)

</div>

![DevIsland showing CPU and memory charts, shortcuts and a focus timer](docs/images/system.png)

Hover over the readings to open the panel. Click to keep it open when you move the pointer away. Right-click for settings or to quit. On a Mac without a notch, the panel opens from the top edge of the screen.

## Build from source

DevIsland builds on an Apple silicon Mac with macOS 14 or later and the Xcode Command Line Tools. There are no package dependencies.

```sh
git clone https://github.com/fugrace/DevIsland.git
cd DevIsland
./build.sh
open build/DevIsland.app
```

DevIsland runs without a Dock icon. To start it at login, quit the local build, copy `build/DevIsland.app` to Applications and launch that copy before enabling **Launch at login**.

The build script signs the app ad hoc for local use. There is no notarized download yet. See the [release checklist](docs/ROADMAP.md).

## Customize your panel

- **Top bar** has two slots. Choose CPU, memory, GPU, download, upload, free space or swap. Memory supports %, MB and GB. GPU availability varies by Mac.
- **Edit home** opens the layout editor in the wide System view. Select a card to change it, or use the arrows to move it. The System card supports line and bar charts. The other two slots accept Shortcuts, Tools, Network or Media. Changes save automatically.
- **Compact panel** switches to a single column. **Theme** offers Black, Glass and White. **Modules** controls which tools are available.

![Home editor with card ordering controls, chart styles and companion card choices](docs/images/editor.png)

## Gallery

Screenshots use sample data and a simulated desktop background.

| Processes · Search by name or PID | Media · Now playing |
| --- | --- |
| [![Process search and grouped CPU and memory readings](docs/images/processes.png)](docs/images/processes.png) | [![Playback controls with sample album artwork, artist and track details](docs/images/media.png)](docs/images/media.png) |
| **Home · Bar charts and network speeds** | **Focus · Pomodoro timer** |
| [![Light theme with shortcuts, bar charts and network speeds](docs/images/bars.png)](docs/images/bars.png) | [![Pomodoro session with a progress bar and timer controls](docs/images/focus.png)](docs/images/focus.png) |

### Everyday controls

| Feature | How to use it |
| --- | --- |
| Processes | Search by app, process name or PID. Click CPU or RAM to sort. Expand a grouped row to inspect individual processes. [Known issue with per-process CPU readings](https://github.com/fugrace/DevIsland/issues/1). The System graph uses a separate calculation. |
| Shortcuts | Click a suggested Apple app to add it, or use **Add app** to pick your own. No favorites are preselected. |
| File shelf | Drag files toward the notch, then drop them on the shelf. Drag them out to another app. Removing a reference leaves the original file alone. |
| Focus | Start a timer from the dashboard or open **Tools → Focus** for duration presets and Pomodoro sessions. |
| Media | Open Spotify or Apple Music, then choose **Connect** in Media to play, pause or skip tracks. |
| Web players | YouTube Music and links for missing desktop players open in your browser. Browser playback controls are unavailable. |

## Language

DevIsland follows the macOS preferred language list on first launch. It selects the first supported language and falls back to English. Choose **Settings → Language → System** to resume automatic selection after a manual override.

Arabic · Bengali · Chinese (Simplified) · English · French · Hindi · Indonesian · Portuguese · Russian · Spanish · Turkish · Urdu

## Privacy and permissions

Settings and shortcut identifiers or paths stay on your Mac. The shelf holds references until you quit. Process statistics are sampled on the Processes tab. DevIsland has no analytics service.

- **Accessibility** is optional. It lets automatic positioning measure menu frames.
- **Automation** is requested when you connect a desktop player. The player shows the track, artist, album and available cover art. Apple Music supplies artwork locally. Spotify artwork loads from its image servers into memory. Track polling stops when the panel closes. Use the eject button to disconnect. DevIsland does not store listening history.
- **Notifications** are optional and used for timer alerts.

## Development

After building, run the same signature and model checks as CI.

```sh
codesign --verify --strict build/DevIsland.app
build/DevIsland.app/Contents/MacOS/DevIsland --check-shortcuts
```

In a graphical macOS session, run `build/DevIsland.app/Contents/MacOS/DevIsland --test` to exercise the panel. It opens briefly and quits when the checks finish.

[Report a bug](https://github.com/fugrace/DevIsland/issues/new/choose) · [Open issues](https://github.com/fugrace/DevIsland/issues) · [Release checks](docs/ROADMAP.md)

## License

DevIsland is available under the [MIT License](LICENSE). Third-party logos and trademarks belong to their respective owners and are excluded from this license.

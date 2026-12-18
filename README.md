<div align="center">
<img src="Resources/DevIsland.png" width="104" alt="DevIsland icon">

# DevIsland

**A customizable macOS dashboard that opens from the notch.**

[![Build DevIsland](https://github.com/fugrace/DevIsland/actions/workflows/build.yml/badge.svg)](https://github.com/fugrace/DevIsland/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-55efc4)](LICENSE)
&nbsp; macOS 14+ · Apple Silicon · SwiftUI & AppKit · 12 languages

[Build from source](#build-from-source) · [Customize your panel](#customize-your-panel) · [Gallery](#gallery) · [Privacy](#privacy-and-permissions)

</div>

![DevIsland in dark mode with live CPU and memory charts, Apple app shortcuts and focus controls](docs/images/system.png)

Keep two readings beside the camera while you work. Click the bar to see what’s using your Mac’s resources, open a favorite app, or start a focus session. On a display without a notch, DevIsland opens from the top edge.

## Build from source

You’ll need an Apple Silicon Mac running macOS 14 or later and the Xcode Command Line Tools. The app builds with Swift and Apple frameworks, with no external packages to install.

```sh
git clone https://github.com/fugrace/DevIsland.git
cd DevIsland
./build.sh
open build/DevIsland.app
```

Look at the top of the display for the CPU and memory indicators. DevIsland runs without a Dock icon. Right-click the bar to open settings or quit. Copy the app to Applications before enabling launch at login.

Local builds use an ad hoc signature and are not notarized.

## Customize your panel

1. **Pick your readings.** Open **Settings → Top bar** to choose CPU, memory, GPU, download, upload, free space or swap for each slot. Memory supports %, MB and GB. GPU readings depend on the hardware.
2. **Arrange your cards.** In the wide System view, click the sliders icon or choose **Settings → Edit home**. Select a preview to change its contents. Use the arrows to move cards. The System card supports line and bar charts. Choose two companion cards from Shortcuts, Tools, Network and Media. Changes are saved automatically.
3. **Make it yours.** Choose Black, Glass or White. Switch on **Compact panel** for a single column. Disable individual tools in **Settings → Modules**.

![Home editor with card ordering controls, chart styles and companion card choices](docs/images/editor.png)

## Gallery

These previews use the native macOS interface with sample data and a simulated desktop background. Select an image to see it at full size.

| Processes · Search by name or PID | Media · Now playing |
| --- | --- |
| [![Process search and grouped CPU and memory readings](docs/images/processes.png)](docs/images/processes.png) | [![Playback controls with sample album artwork, artist and track details](docs/images/media.png)](docs/images/media.png) |
| **Home · Bar charts and network speeds** | **Focus · Pomodoro timer** |
| [![Light theme with shortcuts, bar charts and network speeds](docs/images/bars.png)](docs/images/bars.png) | [![Pomodoro session with a progress bar and timer controls](docs/images/focus.png)](docs/images/focus.png) |

### Everyday controls

| Feature | How to use it |
| --- | --- |
| Processes | Search by app, process name or PID. Click CPU or RAM to sort. Expand a grouped row to inspect individual processes. One fully used core counts as 100% in this view. |
| Shortcuts | Click a suggested Apple app to add it, or use **Add app** to pick your own. No favorites are preselected. |
| File shelf | Drag files toward the notch, then drop them on the shelf. Drag them out to another app. Removing a reference leaves the original file alone. |
| Focus | Start a timer from the dashboard or open **Tools → Focus** for duration presets and Pomodoro sessions. |
| Media | Connect Spotify or Apple Music to play, pause, or skip tracks. |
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

Run the first command for layout, language, media and shortcut checks. The panel test requires a graphical macOS session.

```sh
build/DevIsland.app/Contents/MacOS/DevIsland --check-shortcuts
build/DevIsland.app/Contents/MacOS/DevIsland --test
```

[Report an issue](https://github.com/fugrace/DevIsland/issues/new) with your macOS version, display setup, panel mode and steps to reproduce. Please remove private information from screenshots. See the [release checklist](docs/ROADMAP.md) for planned work.

## License

DevIsland is available under the [MIT License](LICENSE). Third-party logos and trademarks belong to their respective owners and are excluded from this license.

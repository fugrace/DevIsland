<div align="center">
<img src="Resources/DevIsland.png" width="104" alt="DevIsland icon">

# DevIsland

**Monitor CPU and memory from the notch on your Mac.**

[![Build DevIsland](https://github.com/fugrace/DevIsland/actions/workflows/build.yml/badge.svg)](https://github.com/fugrace/DevIsland/actions/workflows/build.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-55efc4)](LICENSE)
&nbsp; macOS 14+ · Apple silicon · SwiftUI & AppKit

[Build from source](#build-from-source) · [Customize your panel](#customize-your-panel) · [Music controls](#music-controls) · [Gallery](#gallery) · [Privacy](#privacy-and-permissions)

</div>

![DevIsland showing CPU and memory charts, shortcuts and a focus timer](docs/images/system.png)

Hover over the readings to open the panel. Click to keep it open when you move the pointer away. Right-click for settings or to quit. Enable **DevIsland ⌃⇧D** in that menu to open and close the panel with Control–Shift–D. Press Escape to leave an editor or close the panel. On a Mac without a notch, the panel opens from the top edge of the screen.

## Build from source

DevIsland builds on an Apple silicon Mac with macOS 14 or later and a Swift 6 toolchain from Xcode or the Command Line Tools. There are no package dependencies.

```sh
git clone https://github.com/fugrace/DevIsland.git
cd DevIsland
./build.sh
open build/DevIsland.app
```

DevIsland runs without a Dock icon. To start it at login, quit the local build, copy `build/DevIsland.app` to Applications and launch that copy before enabling **Launch at login**.

The build script signs the app ad hoc for local use. There is no notarized download yet. See the [release checklist](docs/ROADMAP.md).

## Customize your panel

- **Top bar** has two slots. Choose CPU, memory, GPU, download, upload, free space or swap. Memory supports %, MB and GB. GPU availability varies by Mac. Automatic refresh samples every second while the panel is open and every three seconds when closed.
- **Edit home** opens the layout editor in the wide System view. Select a card to change it, or use the arrows to move it. The System card supports line and bar charts. The other two slots accept Shortcuts, Tools, Network or Media. Changes save automatically.
- **Compact panel** switches to a single column. **Position → Auto** moves the bar below the menu when both sides are occupied. **Theme** offers Black, Glass and White. **Modules** controls which tools are available.

![Home editor with card ordering controls, chart styles and companion card choices](docs/images/editor.png)

## Music controls

Open Spotify or Apple Music on your Mac. In **Media**, click **Connect** beside the player and allow Automation when prompted. The panel picks up the cover, track title, artist and album.

![Spotify controls with cover art, a seek bar, volume, shuffle and repeat](docs/images/spotify.png)

- **Seek** by clicking the timeline or dragging the playhead. The preview shows the target time. Release to jump there, or use the 15-second buttons. Click the duration to show time remaining.
- **Adjust the player volume** with the upper slider. Click the speaker to mute and restore the previous level.
- **Shuffle and repeat** follow the connected player. Apple Music also supports repeating a single track. Controls depend on the current playback source.
- **Keep a small player on Home** with **Edit home → Media**. Click the cover to open the full controls. Use the eject button to disconnect.

| Apple Music · Light theme | Media card · Home |
| --- | --- |
| [![Apple Music with repeat one enabled](docs/images/apple-music.png)](docs/images/apple-music.png) | [![Home with a smaller player and timeline](docs/images/home-media.png)](docs/images/home-media.png) |

## Gallery

Screenshots use sample readings, fictional tracks and original cover illustrations on a simulated desktop.

| Processes · Search by name or PID | Media · Choose a player |
| --- | --- |
| [![Process search and grouped CPU and memory readings](docs/images/processes.png)](docs/images/processes.png) | [![Spotify, Apple Music and YouTube Music with their available actions](docs/images/media.png)](docs/images/media.png) |
| **Home · Bar charts and network speeds** | **Focus · Pomodoro timer** |
| [![Light theme with shortcuts, bar charts and network speeds](docs/images/bars.png)](docs/images/bars.png) | [![Pomodoro session with a progress bar and timer controls](docs/images/focus.png)](docs/images/focus.png) |

### Reading the graphs

The System graph shows the share of total CPU capacity in use. The Processes tab measures each process against one core, so a multithreaded process can exceed 100%. The memory column shows the physical footprint reported by macOS. Network rates use the change in byte counters on active `en` interfaces. New or reset counters need two samples.

### Everyday controls

| Feature | How to use it |
| --- | --- |
| Processes | Search by app, process name or PID. Click CPU or RAM to sort. Expand a grouped row to inspect individual processes. A dash means the reading is unavailable or still needs a second sample. |
| Shortcuts | Click a suggested Apple app to add it, or use **Add app** to pick your own. No favorites are preselected. |
| File shelf | Drag files toward the notch, then drop them on the shelf. Drag them out to another app. Removing a reference leaves the original file alone. |
| Focus | Start a timer from the dashboard or open **Tools → Focus** for duration presets and Pomodoro sessions. |
| Media | [Control a connected desktop player](#music-controls) or add a player to Home. |
| Web players | YouTube Music and links for missing desktop players open in your browser. Browser playback controls are unavailable. |

## Language

DevIsland follows the macOS preferred language list on first launch. It selects the first supported language and falls back to English. Choose **Settings → Language → System** to resume automatic selection after a manual override.

Arabic · Bengali · Chinese (Simplified) · English · French · Hindi · Indonesian · Portuguese · Russian · Spanish · Turkish · Urdu

## Privacy and permissions

Settings and shortcut identifiers or paths stay on your Mac. The shelf holds references until you quit. Process statistics are sampled on the Processes tab. DevIsland has no analytics service.

- **Accessibility** is optional. It lets automatic positioning measure menu frames.
- **Automation** is requested when you connect a desktop player. The player shows the track, artist, album and available cover art. Apple Music supplies artwork locally. Spotify artwork loads from its image servers into memory. Track polling and pending cover downloads stop when you leave the media view or hide the panel. A visible Media card on the home screen also polls the player. Use the eject button to disconnect. DevIsland does not store listening history.
- **Notifications** are optional and used for timer alerts.

## Development

After building, run the checks in a graphical macOS session. The panel opens briefly in each layout and quits automatically. Media tests use simulated Apple events and an offscreen slider. They do not start playback or require access to your music library.

```sh
./scripts/check.sh --panel
```

Omit `--panel` for signature, localization, model and sampler checks only. Run `./build.sh --distribution` to compile the app without the test entry points. This build is also signed ad hoc.

[Report a bug](https://github.com/fugrace/DevIsland/issues/new/choose) · [Open issues](https://github.com/fugrace/DevIsland/issues) · [Release checks](docs/ROADMAP.md)

## License

DevIsland is available under the [MIT License](LICENSE). Third-party logos and trademarks belong to their respective owners and are excluded from this license.

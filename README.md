# DevIsland

A compact macOS monitor that expands from the top of the display.

## Getting started

On Apple Silicon with macOS 14 or newer and Xcode Command Line Tools installed, run `./build.sh` and open `build/DevIsland.app`. Copy the app to Applications before enabling launch at login. Local builds use an ad hoc signature and are not notarized.

Click the bar to expand it. Right-click it or use the gear to open settings. In **Top bar**, select a slot and choose CPU, memory, GPU, download, upload, free space, swap or Off. Selecting a metric already in the other slot swaps the two. Choose %, MB or GB for memory. Auto refresh updates once a second when expanded and every three seconds when collapsed. Reset only affects the top bar. GPU availability depends on the device.

Drag files toward the notch to open the file shelf. Dropping adds references until quit. Removing an item leaves the original file alone. Enable or disable the shelf and focus timer in Modules. Shortcuts start empty.

## Language

On first launch, DevIsland follows the macOS preferred language list. It selects the first supported language and falls back to English if none match. Choose **Settings → Language → System** to resume automatic selection after a manual override.

Supported languages include Arabic, Bengali, Chinese (Simplified), English, French, Hindi, Indonesian, Portuguese, Russian, Spanish, Turkish and Urdu.

## Media

Open **Tools → Media** to select Spotify or Apple Music. Open the desktop player, then choose **Connect** and allow macOS Automation if prompted. DevIsland can show the track title and artist and send previous, play/pause and next commands. Playback access is opt-in. Track polling stops while the panel is closed. Disconnect with the eject button or disable Media in Settings.

If a desktop player is missing, its link opens the web player. YouTube Music is available as a browser link. Browser links do not provide playback controls. DevIsland does not request music account passwords or store listening history.

## Privacy and checks

Preferences and shortcut identifiers or paths stay local. Process statistics are sampled on the Processes tab. Optional Accessibility access lets automatic positioning measure menu frames. Timer notifications are opt-in. No analytics or remote service is required.

Run `build/DevIsland.app/Contents/MacOS/DevIsland --check-shortcuts` for shortcut and language checks. Run with `--test` in a graphical session for panel and shelf checks.

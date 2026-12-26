# First public build

DevIsland currently builds from source. The [milestone](https://github.com/fugrace/DevIsland/milestone/1) tracks fixes for the first downloadable build.

## Regression checks

| Area | Check |
| --- | --- |
| [Process CPU](https://github.com/fugrace/DevIsland/issues/1) | Compare CPU time with the process clock and check simulated one-core and two-core loads. A reused PID starts a fresh sample. |
| [Network rates](https://github.com/fugrace/DevIsland/issues/4) | Cross the 4 GiB boundary and verify the next delta after a reset, failed read or interface change. |
| [Top bar](https://github.com/fugrace/DevIsland/issues/2) | Verify the entire **Show focus timer** switch is inside the panel in both layouts. |
| [Pomodoro](https://github.com/fugrace/DevIsland/issues/3) | Run four rounds, pause a break and leave Pomodoro. Verify the previous timer duration and cleared break state. |

### Media

The test player handles Apple events for both desktop apps. The checks cover time conversion, playback commands, seeking across a track change, volume bounds, shuffle and repeat. A separate panel check drags the slider and verifies that it sends one command on release.

Before shipping, connect each desktop player and compare its position with the panel after seeking. Test a paused track, a source without a duration, volume restore and disconnecting while artwork is loading.

## On a Mac

Run the [build and panel checks](../README.md#development) on the candidate commit. Keep local traces private. Remove account names, paths, track details and process lists from public reports.

- **Displays.** Test a built-in notch and an external display. Change the primary display, enter full screen and wake from sleep. Check both sides of a crowded menu bar with Accessibility on and off.
- **Input.** Navigate with the keyboard and VoiceOver. Check the active tab, process search, expanded rows, the close control and the shelf. Repeat with Reduce Motion enabled.
- **Languages.** Check all supported languages at both panel widths. Review long tab labels, right-to-left navigation, number formatting and translations with native speakers.
- **Permissions.** Try allowing, denying and revoking Automation and Notifications. Confirm that disconnecting a player stops updates. Test an unavailable player, missing artwork and an offline Mac.
- **Performance.** Compare the candidate and the previous build on the same Mac. Use automatic refresh, warm up for 10 seconds, then record CPU and memory for a minute each with the panel closed, System open and Processes open. Repeat three times. Record the process count and check the main thread in Instruments during search and scrolling.

## Distribution

The release script reads the version and build number from `version.env`. It requires a Developer ID Application certificate and a saved notarytool keychain profile. Set `SIGNING_IDENTITY` and `NOTARY_PROFILE` in the local environment, then run `./scripts/distribute.sh` from a clean checkout. The script submits the app to Apple, staples the accepted ticket and writes a ZIP and SHA-256 checksum under `build/`. It does not publish to GitHub.

- [ ] Check the version and build number against the previous release.
- [ ] Verify the Developer ID signature, hardened runtime and media controls in the signed build. Follow [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
- [ ] Confirm Gatekeeper accepts the stapled app. Download the packaged app on a clean Mac and test first launch, login startup, upgrade and removal.
- [ ] Publish the tested artifact with its SHA-256 checksum, supported macOS versions and known limitations.

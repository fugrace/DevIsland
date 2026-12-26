# First public build

DevIsland currently builds from source. The [milestone](https://github.com/fugrace/DevIsland/milestone/1) tracks fixes for the first downloadable build.

## Regressions to cover

| Area | Check |
| --- | --- |
| [Process CPU](https://github.com/fugrace/DevIsland/issues/1) | Compare a busy thread with Activity Monitor after two updates. Test two busy threads and PID reuse separately. |
| [Network rates](https://github.com/fugrace/DevIsland/issues/4) | Feed the sampler a counter rollover, a failed read and an interface change. Verify the next valid delta in each direction. |
| [Top bar](https://github.com/fugrace/DevIsland/issues/2) | With Focus enabled, toggle **Show focus timer** in both panel sizes. Reopen settings and check the value. |
| [Pomodoro](https://github.com/fugrace/DevIsland/issues/3) | Pause a short or long break and leave Pomodoro. Check the timer and the label on the System card. |

## On a Mac

Run the [build and panel checks](../README.md#development) on the candidate commit. Record the macOS version, chip, display scale and panel mode alongside the results.

- **Displays.** Test a built-in notch and an external display. Change the primary display, enter full screen and wake from sleep. Check both sides of a crowded menu bar with Accessibility on and off.
- **Input.** Navigate with the keyboard and VoiceOver. Check the active tab, process search, expanded rows, the close control and the shelf. Repeat with Reduce Motion enabled.
- **Languages.** Check all supported languages at both panel widths. Review long tab labels, right-to-left navigation, number formatting and translations with native speakers.
- **Permissions.** Try allowing, denying and revoking Automation and Notifications. Confirm that disconnecting a player stops updates. Test an unavailable player, missing artwork and an offline Mac.
- **Performance.** Compare the candidate and the previous build on the same Mac. Use automatic refresh, warm up for 10 seconds, then record CPU and memory for a minute each with the panel closed, System open and Processes open. Repeat three times. Record the process count and check the main thread in Instruments during search and scrolling.

## Distribution

- [ ] Set the version and build number, then build from a clean checkout.
- [ ] Sign with Developer ID, enable the hardened runtime and verify media controls in the signed build. Follow [Apple’s notarization guide](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution).
- [ ] Staple and validate the ticket. Download the packaged app on a clean Mac and test first launch, login startup, upgrade and removal.
- [ ] Publish the tested artifact with its SHA-256 checksum, supported macOS versions and known limitations.

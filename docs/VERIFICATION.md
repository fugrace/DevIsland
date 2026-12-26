# DevIsland 1.1.0 · Test coverage

The [build and panel checks](../README.md#development) run on Apple silicon. The [milestone](https://github.com/fugrace/DevIsland/milestone/1) groups the four fixes covered below.

## Regression checks

| Area | Check |
| --- | --- |
| [Process CPU](https://github.com/fugrace/DevIsland/issues/1) | Compare CPU time with the process clock and check simulated one-core and two-core loads. A reused PID starts a fresh sample. |
| [Network rates](https://github.com/fugrace/DevIsland/issues/4) | Cross the 4 GiB boundary and verify the next delta after a reset, failed read or interface change. |
| [Top bar](https://github.com/fugrace/DevIsland/issues/2) | Verify the entire **Show focus timer** switch is inside the panel in both layouts. |
| [Pomodoro](https://github.com/fugrace/DevIsland/issues/3) | Run four rounds, pause a break and leave Pomodoro. Verify the previous timer duration and cleared break state. |

### Media

The test player handles Apple events for both desktop apps. The checks cover time conversion, playback commands, seeking across a track change, volume bounds, shuffle and repeat. A separate panel check drags the slider and verifies that it sends one command on release.

## Limits of verification

- Media tests simulate player responses. Live playback with Spotify and Apple Music and changes to Automation permissions were not verified.
- The panel tests cover both widths. They do not cover every display configuration, VoiceOver workflow or sleep and wake transition.
- The source build uses an ad hoc signature. Version 1.1.0 does not include a Developer ID signed or notarized app.

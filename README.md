# OCR Clock

iPad app that fills the screen with the current wall-clock time as `SSS.mmm`, white on black.
Put the iPad in a camera shot and every video frame carries an external timestamp that OCR can
read back.

## The reading

- `SSS` is Unix time in seconds modulo 1000, so it wraps every 16 min 40 s. `mmm` is milliseconds.
- The value is redrawn on every display refresh and is the time at which that frame reaches the
  screen, not the time at which it was computed.
- To recover full Unix time from a reading `r`, given a rough time `t` that is right to within
  500 s: `r + 1000 * round((t - r) / 1000)`.

## Accuracy

- **Step size.** The reading advances once per display refresh: 16.7 ms on a 60 Hz iPad, 8.3 ms
  on a 120 Hz one. A value stays on screen for that long.
- **Absolute time.** The reading follows the iPad's system clock, which iPadOS sets over the
  network. Any error in that clock is an error in the reading. Intervals between two readings
  are not affected.
- **Display pipeline.** The app assumes a frame reaches the screen one refresh interval after
  `CADisplayLink.targetTimestamp` (see `FrameTiming`). This follows Apple's description of the
  Core Animation render loop; it has not been measured on a device. If it is wrong, every
  reading is off by the same one refresh interval.
- **Camera.** Use a shutter of 1/250 s or faster. A slower shutter exposes two consecutive
  readings into one video frame.

## Develop

Requires Xcode 27 and `jq`.

| Command      | What it does                                                       |
| ------------ | ------------------------------------------------------------------ |
| `make fmt`   | Formats the sources with `swift format`.                           |
| `make check` | Lints, runs the tests on the iPad simulator, enforces 80% coverage. |

## Run on an iPad

Open `OCRClock.xcodeproj` in Xcode, select the connected iPad as the destination and press Run.
The screen stays awake while the app is in the foreground.

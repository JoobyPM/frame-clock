# Frame Clock

A full-screen clock for iPad and iPhone that is made to be filmed. Put it in the shot while you
record, and every frame of the video shows the time at which it was filmed. Free, with no ads and
no tracking.

![Frame Clock on an iPad](AppStore/screenshots/ipad-pro-13-inch-m5/1-clock.png)

Each frame carries:

- large digits, white on black or black on white, which a person or OCR can read to a tenth of a
  second;
- a coloured band around the screen that sweeps once per second, whose leading edge shows the
  fraction of the second down to one refresh of the display;
- if switched on, a QR code of the full Unix time in seconds, and a line with the date and the
  time.

![Frame Clock with the time of day, the QR code and the date](AppStore/screenshots/ipad-pro-13-inch-m5/2-time-and-qr-code.png)

Help for people who use the app is on the [support page](https://joobypm.github.io/frame-clock/).
The rest of this file is for people who work on it.

## The reading

The digits have six formats (`ClockReading.Format`). All of them truncate, so a reading never
shows a tenth or a second that has not begun.

| Format       | What it shows                                                            |
| ------------ | ------------------------------------------------------------------------ |
| `sss.s`      | Unix time in seconds modulo 1000, and tenths. Wraps every 16 min 40 s. The default. |
| `ss.s`       | Seconds of the minute, and tenths.                                       |
| `mm:ss`      | Minutes and seconds of the hour.                                         |
| `mm:ss.s`    | The same with tenths.                                                    |
| `hh:mm:ss`   | The time of day on the 24-hour clock.                                    |
| `hh:mm:ss.s` | The same with tenths.                                                    |

- Every format but `sss.s` shows the time of day in the device's time zone. The hours are always
  on the 24-hour clock, whatever the device is set to, so a reading is digits of a fixed width.
- To recover full Unix time from an `sss.s` reading `r`, given a rough time `t` that is right to
  within 500 s: `r + 1000 * round((t - r) / 1000)`.
- The digits are as large as the format allows: the fewer characters, the larger they are.

## The QR code

- The QR code holds Unix time in whole seconds as decimal digits, such as `1796067947`, whatever
  the format of the digits. Its last three digits are the seconds of `sss.s`. It changes in the
  same frame as the digits.
- A message this short fits the smallest size of QR code (21 by 21 modules) at the strongest
  level of error correction, which keeps the modules as large as possible. On every side the
  code keeps the four modules of clear space that the standard asks for; nothing else is drawn
  there, and it serves as the code's margin.
- The code is drawn in the colours of the clock: light on dark in the dark appearance, dark on
  light in the light one. Some readers reject a light-on-dark code. For them, use the light
  appearance or invert the frame before decoding.
- Below the digits, the code takes the room they leave free and the digits keep their size.
  Where that would leave the code less than 30% of the height, the digits shrink to make room.
- To the right of the digits, the code is as high as they are and the pair is as large as the
  screen allows. On a tall screen with a long format that makes the code too small to scan; the
  position is meant for a wide screen or a short format.

## The date line

- The line at the top shows the date in digits and the time in hours and minutes, in the
  device's time zone, such as `30/11/2026, 21:26` or `11/30/2026, 9:26 PM`.
- The order, the separators and the choice between the 12 and the 24-hour clock follow the
  device's region and its 24-Hour Time setting. The app has no translations, so words such as
  `PM` are English.
- It comes in three sizes: 7%, 10% or 14% of the screen's short side. A line that is too long
  for a narrow screen at its size is made smaller rather than cut off.

## Settings

A tap on the screen brings up a gear button that opens the settings. They are kept in the app's
user defaults under these keys:

| Key              | Values                                                          | Default  |
| ---------------- | --------------------------------------------------------------- | -------- |
| `face`           | `digits`, `digitsAndQRCode`, `qrCode`                           | `digits` |
| `format`         | `sss.s`, `ss.s`, `mm:ss`, `mm:ss.s`, `hh:mm:ss`, `hh:mm:ss.s`   | `sss.s`  |
| `qrCodePosition` | `below`, `right`                                                | `below`  |
| `showsDate`      | `YES`, `NO`                                                     | `NO`     |
| `dateSize`       | `small`, `medium`, `large`                                      | `medium` |
| `appearance`     | `dark`, `light`, `system`                                       | `dark`   |

- **Appearance.** Dark is white on black and light is black on white; `system` follows the
  device. The launch screen is always black, like the default.
- **Sync.** The same keys are kept in iCloud's key-value store, which copies them to the user's
  other devices. A choice made on a device is sent to iCloud. What iCloud holds is adopted at
  launch, when iCloud announces a change, and when the app returns to the foreground. A device
  never sends its settings unless the user has just changed one, so a new or long-unused device
  cannot replace newer choices made elsewhere. Without an iCloud account the app works the same,
  on its own settings.
- **Launch arguments.** To start the app with given settings, pass them as launch arguments, for
  example `-face digitsAndQRCode -format hh:mm:ss.s -showsDate YES`. Such a run does not sync
  with iCloud at all: it shows exactly what it was given and cannot change the settings of real
  devices. `make screenshots` works this way.

## The band

- Each second a new colour starts at the top centre and runs clockwise at constant speed, painting
  over the previous second's colour. It reaches the top centre again exactly when the second ends.
- Even seconds sweep in soft blue, odd seconds in soft orange, so the sweeping colour always
  agrees with the last digit of the seconds, in every format.
- The fraction of the second is the distance of the leading edge from the top centre, measured
  clockwise along the middle of the band, divided by the length of that whole loop.
- The band is about 5% of the screen's short side thick and runs along the very edge of the
  screen. On an iPhone the Dynamic Island covers a short piece of it; the digits stay clear of
  the island.
- On iOS 26 and later the band turns each corner about the centre of the screen's own rounded
  corner, so it keeps its thickness there. Earlier systems do not tell an app how round the
  screen is, so there the band has square corners and the screen cuts them off.

## Accuracy

- **Step size.** Digits and band are redrawn on every display refresh and show the time at which
  that frame reaches the screen, not the time at which it was computed. The band therefore moves
  in steps of one refresh: 16.7 ms on a 60 Hz display, 8.3 ms on a 120 Hz one.
- **Absolute time.** The clock follows the device's system clock, which the system sets over the
  network. Any error in that clock is an error in the reading. Intervals between two readings
  are not affected.
- **Display pipeline.** The app assumes a frame reaches the screen one refresh interval after
  `CADisplayLink.targetTimestamp` (see `FrameTiming`). An Instruments trace on an iPad Pro
  11-inch (iPadOS 18.0) agrees: the system schedules each frame for exactly two refresh
  intervals after the vsync that starts it. This is the system's own schedule, not a
  measurement of light leaving the panel.
- **Camera.** Use a shutter of 1/250 s or faster. A slower shutter smears the leading edge of the
  band over the distance it travels during the exposure.

## Reading it back

- A QR reader decodes the QR code. It gives the whole second without OCR, and its error
  correction makes a wrong result far rarer than a misread digit. In the dark appearance the
  code is light on dark; if your reader finds no code, invert the frame first.
- General-purpose OCR reads the digits correctly in about 99 to 100% of frames, not in all of
  them. Typical misses are `0` read as the letter `o`, `7` read as `/`, and the reading split in
  two at the decimal point.
- Restrict the OCR to digits, take the four digits it finds and ignore the point. Then discard
  any frame whose reading does not continue the sequence of its neighbours.
- OCR engines can fail on very large text. If the device nearly fills the picture, scale the
  image down before OCR.

## Develop

Requires Xcode 27 and `jq`.

| Command            | What it does                                                             |
| ------------------ | ------------------------------------------------------------------------ |
| `make fmt`         | Formats the sources with `swift format`.                                 |
| `make check`       | Lints, runs the tests on an iPad and an iPhone simulator, enforces 80% coverage. |
| `make screenshots` | Regenerates the App Store screenshots from the running app.              |
| `make archive`     | Builds the signed release archive.                                       |
| `make upload`      | Archives and sends the build to App Store Connect, where it appears under TestFlight. Raise `CURRENT_PROJECT_VERSION` first: a build number can be used once. |

To run the app on a device, open `FrameClock.xcodeproj` in Xcode, select the device as the
destination and press Run. Signing uses the team in `Configuration/Project.xcconfig`; change
`DEVELOPMENT_TEAM` and `APP_BUNDLE_IDENTIFIER` there to build it under your own account. The app
asks for the iCloud key-value store (`Configuration/FrameClock.entitlements`), which Xcode's
automatic signing enables for the App ID.

## What is published from this repository

| Folder                   | What it is                                                         |
| ------------------------ | ------------------------------------------------------------------ |
| `docs/`                  | The support page and the privacy policy, served by GitHub Pages. The app links to both. |
| `AppStore/metadata/`     | The App Store listing: name, subtitle, description, keywords, links and review notes. |
| `AppStore/screenshots/`  | The App Store screenshots, written by `make screenshots`.          |
| `FrameClock/AppIcon.icon` | The app icon, an Icon Composer document.                          |

Tests keep the links in the app, the pages in `docs/` and the links in the listing in step.

## Licence

[MIT](LICENSE)

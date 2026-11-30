# Frame Clock

A full-screen clock for iPad and iPhone that is made to be filmed. Put it in the shot while you
record, and every frame of the video shows the time at which it was filmed. Free, with no ads and
no tracking.

![Frame Clock on an iPad](AppStore/screenshots/ipad-pro-13-inch-m5/1-clock.png)

Each frame carries:

- large white digits `SSS.d` on black, which a person or OCR can read to a tenth of a second;
- a coloured band around the screen that sweeps once per second, whose leading edge shows the
  fraction of the second down to one refresh of the display;
- if switched on, a QR code of the full Unix time in seconds, and today's date.

![Frame Clock with the QR code and the date](AppStore/screenshots/ipad-pro-13-inch-m5/2-qr-code.png)

Help for people who use the app is on the [support page](https://joobypm.github.io/frame-clock/).
The rest of this file is for people who work on it.

## The reading

- `SSS` is Unix time in seconds modulo 1000, so it wraps every 16 min 40 s. `d` is tenths of a
  second, truncated.
- To recover full Unix time from a reading `r`, given a rough time `t` that is right to within
  500 s: `r + 1000 * round((t - r) / 1000)`.

## The QR code and the date

Both are off until switched on in the settings, behind the gear button that a tap on the screen
brings up. The settings are kept in the app's user defaults under the keys `face` (`digits`,
`digitsAndQRCode` or `qrCode`) and `showsDate`.

- The QR code holds Unix time in whole seconds as decimal digits, such as `1796067947`. Its last
  three digits are `SSS`. It changes in the same frame as the digits.
- A message this short fits the smallest size of QR code (21 by 21 modules) at the strongest
  level of error correction, which keeps the modules as large as possible. The code is black on
  a white tile with at least four modules of clear space, because some readers accept nothing
  else.
- Under the digits, the code takes the room they leave free and the digits keep their size.
  Where that would leave the code less than 40% of the height, the digits shrink to make room.
  That happens, for example, on an iPhone 18 Pro held sideways with the date switched on.
- The date is written as `YYYY-MM-DD` in the device's time zone and changes at local midnight.

## The band

- Each second a new colour starts at the top centre and runs clockwise at constant speed, painting
  over the previous second's colour. It reaches the top centre again exactly when the second ends.
- Even seconds sweep in soft blue, odd seconds in soft orange, so the sweeping colour always
  agrees with the last digit of `SSS`.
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

- Any QR reader decodes the QR code. It gives the whole second without OCR, and its error
  correction makes a wrong result far rarer than a misread digit.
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

To start the app with given settings, whatever is stored, pass them as launch arguments, for
example `-face digitsAndQRCode -showsDate YES`. `make screenshots` does this.

To run the app on a device, open `FrameClock.xcodeproj` in Xcode, select the device as the
destination and press Run. Signing uses the team in `Configuration/Project.xcconfig`; change
`DEVELOPMENT_TEAM` and `APP_BUNDLE_IDENTIFIER` there to build it under your own account.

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

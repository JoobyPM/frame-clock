/// What the user has chosen to see on the clock.
struct ClockSettings: Equatable {
  enum Face: CaseIterable {
    case digits
    case digitsAndQRCode
    case qrCode
  }

  var face = Face.digits
  var showsDate = false
}

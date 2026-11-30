import UIKit

extension UIColor {
  /// What the clock is drawn on: black in the dark appearance and white in the light one.
  ///
  /// Not the system's background colour, which is a dark grey rather than black wherever the
  /// system counts a window as raised above another.
  static let clockBackground = UIColor { $0.userInterfaceStyle == .light ? .white : .black }

  /// What the digits, the date and the QR code are drawn in.
  static let clockForeground = UIColor { $0.userInterfaceStyle == .light ? .black : .white }
}

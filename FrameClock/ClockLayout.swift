import UIKit

/// Decides which part of the screen the clock is drawn in.
enum ClockLayout {
  /// An iPad screen has shallow corners and nothing cut out of it, so the band can run along its
  /// very edge. An iPhone has a Dynamic Island and deeply rounded corners that would cover parts
  /// of the band, and wherever the band is covered the time cannot be read from it.
  static func clockFrame(
    in bounds: CGRect, safeAreaInsets: UIEdgeInsets, idiom: UIUserInterfaceIdiom
  ) -> CGRect {
    idiom == .phone ? bounds.inset(by: safeAreaInsets) : bounds
  }
}

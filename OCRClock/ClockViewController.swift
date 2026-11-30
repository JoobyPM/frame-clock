import UIKit

/// Full-screen wall-clock reading, redrawn on every display refresh.
final class ClockViewController: UIViewController {
  private static let referenceFontSize: CGFloat = 100

  /// Leaves a black margin around the digits so OCR never sees them touch the screen edge.
  private static let screenFillFraction: CGFloat = 0.9

  private let readingLabel = UILabel()

  override var prefersStatusBarHidden: Bool { true }

  override var prefersHomeIndicatorAutoHidden: Bool { true }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    readingLabel.textColor = .white
    readingLabel.textAlignment = .center
    view.addSubview(readingLabel)

    // The link retains this controller, which is intended: the clock is the app's only screen
    // and runs for the whole life of the process.
    CADisplayLink(target: self, selector: #selector(renderFrame)).add(to: .main, forMode: .common)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    readingLabel.frame = view.bounds
    readingLabel.font = Self.readingFont(fitting: view.bounds.size)
  }

  @objc private func renderFrame(_ link: CADisplayLink) {
    let frame = FrameTiming(timestamp: link.timestamp, targetTimestamp: link.targetTimestamp)
    let unixTime = frame.unixPresentationTime(
      wallClockNow: Date().timeIntervalSince1970, mediaTimeNow: CACurrentMediaTime())
    readingLabel.text = ClockReading.text(unixTime: unixTime)
  }

  private static func readingFont(fitting size: CGSize) -> UIFont {
    let sample = ClockReading.text(unixMilliseconds: 0) as NSString
    let sampleSize = sample.size(withAttributes: [.font: readingFont(ofSize: referenceFontSize)])
    let scale = min(size.width / sampleSize.width, size.height / sampleSize.height)
    return readingFont(ofSize: referenceFontSize * scale * screenFillFraction)
  }

  /// Fixed-width digits keep every reading the same width, so the text never shifts between
  /// frames; the proportional system face avoids the slashed zero of monospaced fonts.
  private static func readingFont(ofSize size: CGFloat) -> UIFont {
    .monospacedDigitSystemFont(ofSize: size, weight: .medium)
  }
}

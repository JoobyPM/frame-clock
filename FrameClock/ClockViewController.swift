import UIKit

/// Full-screen wall-clock reading inside a per-second border sweep, redrawn on every display
/// refresh.
final class ClockViewController: UIViewController {
  private let borderView = SweepBorderView()
  private let readingView = ReadingView()

  override var prefersStatusBarHidden: Bool { true }

  override var prefersHomeIndicatorAutoHidden: Bool { true }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    view.addSubview(borderView)
    view.addSubview(readingView)

    // The link retains this controller, which is intended: the clock is the app's only screen
    // and runs for the whole life of the process.
    CADisplayLink(target: self, selector: #selector(renderFrame)).add(to: .main, forMode: .common)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    borderView.frame = ClockLayout.clockFrame(
      in: view.bounds, safeAreaInsets: view.safeAreaInsets,
      idiom: traitCollection.userInterfaceIdiom)
    readingView.frame = borderView.innerFrame
  }

  override func viewSafeAreaInsetsDidChange() {
    super.viewSafeAreaInsetsDidChange()
    view.setNeedsLayout()
  }

  @objc private func renderFrame(_ link: CADisplayLink) {
    let frame = FrameTiming(timestamp: link.timestamp, targetTimestamp: link.targetTimestamp)
    let unixTime = frame.unixPresentationTime(
      wallClockNow: Date().timeIntervalSince1970, mediaTimeNow: CACurrentMediaTime())
    readingView.text = ClockReading.text(unixTime: unixTime)
    borderView.show(SecondSweep(unixTime: unixTime))
  }
}

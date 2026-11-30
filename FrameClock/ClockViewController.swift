import UIKit

/// Full-screen wall-clock reading inside a per-second border sweep, redrawn on every display
/// refresh.
final class ClockViewController: UIViewController {
  /// Long enough to find and press the info button, short enough that a stray touch during a
  /// recording puts it in only a few seconds of footage.
  private static let controlsVisibleDuration: Duration = .seconds(4)

  private static let infoButtonSize: CGFloat = 44
  private static let infoButtonMargin: CGFloat = 8

  private let borderView = SweepBorderView()
  private let readingView = ReadingView()
  private let qrCodeView = QRCodeView()
  private let dateLabel = UILabel()
  private let infoButton = UIButton(configuration: .plain())
  private var controlsHiding: Task<Void, Never>?

  var settings = ClockSettings() {
    didSet {
      view.setNeedsLayout()
    }
  }

  override var prefersStatusBarHidden: Bool { true }

  override var prefersHomeIndicatorAutoHidden: Bool { true }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    if #available(iOS 26.0, *) {
      // Makes the view's effective corner radius that of the screen or window it fills.
      view.cornerConfiguration = .corners(radius: .containerConcentric())
    }
    view.addSubview(borderView)
    view.addSubview(readingView)
    view.addSubview(qrCodeView)
    dateLabel.textColor = .white
    dateLabel.textAlignment = .center
    view.addSubview(dateLabel)

    infoButton.configuration?.image = UIImage(systemName: "info.circle")
    infoButton.configuration?.preferredSymbolConfigurationForImage = .init(pointSize: 28)
    infoButton.configuration?.baseForegroundColor = .lightGray
    infoButton.accessibilityLabel = "About this clock"
    infoButton.alpha = 0
    infoButton.addAction(
      UIAction { [unowned self] _ in showInfo() }, for: .primaryActionTriggered)
    view.addSubview(infoButton)

    // The link retains this controller, which is intended: the clock is the app's only screen
    // and runs for the whole life of the process.
    let link = CADisplayLink(target: self, selector: #selector(renderFrame))
    // Every refresh the display can make is a finer step of the band, so ask for all of them.
    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
    link.add(to: .main, forMode: .common)
  }

  override func viewDidAppear(_ animated: Bool) {
    super.viewDidAppear(animated)
    revealControls()
  }

  /// The system calls this again whenever a value read here changes. Before iOS 26 there is no
  /// way to ask how round the screen's corners are, so there the band keeps square corners.
  @available(iOS 26.0, *)
  override func updateProperties() {
    super.updateProperties()
    borderView.outerCornerRadius = view.effectiveRadius(corner: .allCorners)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    // The band runs along the very edge of the screen, where the Dynamic Island covers a short
    // piece of it. Everything that has to be read stays clear of the island, in the safe area.
    borderView.frame = view.bounds
    let content = borderView.innerFrame.intersection(view.bounds.inset(by: view.safeAreaInsets))
    let layout = ClockLayout(
      content: content, settings: settings, readingAspectRatio: ReadingView.aspectRatio)
    place(readingView, in: layout.reading)
    place(qrCodeView, in: layout.qrCode)
    place(dateLabel, in: layout.date)
    if let date = layout.date {
      dateLabel.font = .clockDigits(lineHeight: date.height)
    }

    let inset = Self.infoButtonSize + Self.infoButtonMargin
    infoButton.frame = CGRect(
      x: content.maxX - inset, y: content.maxY - inset,
      width: Self.infoButtonSize, height: Self.infoButtonSize)
  }

  override func viewSafeAreaInsetsDidChange() {
    super.viewSafeAreaInsetsDidChange()
    view.setNeedsLayout()
  }

  override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
    super.touchesEnded(touches, with: event)
    revealControls()
  }

  @objc private func renderFrame(_ link: CADisplayLink) {
    let frame = FrameTiming(timestamp: link.timestamp, targetTimestamp: link.targetTimestamp)
    let unixTime = frame.unixPresentationTime(
      wallClockNow: Date().timeIntervalSince1970, mediaTimeNow: CACurrentMediaTime())
    // All of them change in the same frame, so a camera never sees them disagree.
    readingView.text = ClockReading.text(unixTime: unixTime)
    qrCodeView.message = ClockReading.wholeSeconds(unixTime: unixTime)
    dateLabel.text = ClockReading.date(unixTime: unixTime, timeZone: .current)
    borderView.show(SecondSweep(unixTime: unixTime))
  }

  /// A part of the clock that the layout leaves out is hidden.
  private func place(_ part: UIView, in frame: CGRect?) {
    part.isHidden = frame == nil
    if let frame {
      part.frame = frame
    }
  }

  /// Shows the info button, then hides it again so nothing but the clock stays in the shot.
  private func revealControls() {
    controlsHiding?.cancel()
    infoButton.alpha = 1
    controlsHiding = Task {
      guard (try? await Task.sleep(for: Self.controlsVisibleDuration)) != nil else { return }
      UIView.animate(withDuration: 0.3) { self.infoButton.alpha = 0 }
    }
  }

  private func showInfo() {
    let panel = UINavigationController(rootViewController: InfoViewController())
    // The default sheet on iPad is too short to show the links at the end of the text.
    panel.modalPresentationStyle = .pageSheet
    present(panel, animated: true)
  }
}

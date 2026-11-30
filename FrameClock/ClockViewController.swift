import UIKit

/// Full-screen wall-clock reading inside a per-second border sweep, redrawn on every display
/// refresh.
final class ClockViewController: UIViewController {
  /// Long enough to find and press a control, short enough that a stray touch during a
  /// recording puts the controls in only a few seconds of footage.
  private static let controlsVisibleDuration: Duration = .seconds(4)

  private static let controlSize: CGFloat = 44
  private static let controlMargin: CGFloat = 8

  private let borderView = SweepBorderView()
  private let readingView = ReadingView()
  private let qrCodeView = QRCodeView()
  private let dateLabel = UILabel()
  private var controlsHiding: Task<Void, Never>?
  private let defaults: KeyValueStorage
  private let cloud: KeyValueStorage?
  private weak var settingsPanel: SettingsViewController?

  private lazy var settingsButton = makeControl(symbol: "gearshape", label: "Settings") {
    [unowned self] in showSettings()
  }
  private lazy var infoButton = makeControl(symbol: "info.circle", label: "About this clock") {
    [unowned self] in showInfo()
  }

  /// In the order they stand on the screen.
  private var controls: [UIButton] { [settingsButton, infoButton] }

  var settings: ClockSettings {
    didSet {
      settings.store(in: defaults)
      // An open panel has to show a change that did not come from it.
      settingsPanel?.settings = settings
      applyAppearance()
      viewIfLoaded?.setNeedsLayout()
    }
  }

  /// - Parameters:
  ///   - defaults: Where the settings are kept from one launch to the next.
  ///   - cloud: Where the settings are kept for the user's other devices, or nil to keep them
  ///     on this device alone.
  ///   - notifications: Where a change in `cloud` and the app's return to the foreground are
  ///     announced.
  init(defaults: KeyValueStorage, cloud: KeyValueStorage?, notifications: NotificationCenter) {
    self.defaults = defaults
    self.cloud = cloud
    settings = ClockSettings(storedIn: defaults)
    super.init(nibName: nil, bundle: nil)

    guard let cloud else { return }
    notifications.addObserver(
      self, selector: #selector(cloudDidChange),
      name: NSUbiquitousKeyValueStore.didChangeExternallyNotification, object: cloud)
    notifications.addObserver(
      self, selector: #selector(appWillEnterForeground),
      name: UIApplication.willEnterForegroundNotification, object: nil)
    // Another device may have changed the settings while this app was not running.
    cloud.synchronize()
    adoptSettingsFromCloud()
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override var prefersStatusBarHidden: Bool { true }

  override var prefersHomeIndicatorAutoHidden: Bool { true }

  override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .clockBackground
    if #available(iOS 26.0, *) {
      // Makes the view's effective corner radius that of the screen or window it fills.
      view.cornerConfiguration = .corners(radius: .containerConcentric())
    }
    view.addSubview(borderView)
    view.addSubview(readingView)
    view.addSubview(qrCodeView)
    dateLabel.textColor = .clockForeground
    dateLabel.textAlignment = .center
    // Some regions write the date at more length than a narrow screen has room for at the
    // chosen size. The line then gets smaller rather than lose its end.
    dateLabel.adjustsFontSizeToFitWidth = true
    dateLabel.minimumScaleFactor = 0.1
    dateLabel.baselineAdjustment = .alignCenters
    view.addSubview(dateLabel)

    controls.forEach(view.addSubview)

    // The link retains this controller, which is intended: the clock is the app's only screen
    // and runs for the whole life of the process.
    let link = CADisplayLink(target: self, selector: #selector(renderFrame))
    // Every refresh the display can make is a finer step of the band, so ask for all of them.
    link.preferredFrameRateRange = CAFrameRateRange(minimum: 60, maximum: 120, preferred: 120)
    link.add(to: .main, forMode: .common)
  }

  /// The first moment at which the view has a window, and still before it is first drawn.
  override func viewIsAppearing(_ animated: Bool) {
    super.viewIsAppearing(animated)
    applyAppearance()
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
    let sample = ClockReading.sample(of: settings.format)
    readingView.sample = sample
    let layout = ClockLayout(
      content: content, settings: settings,
      readingAspectRatio: ReadingView.aspectRatio(of: sample),
      qrCodeClearSpace: QRCodeView.clearSpace)
    place(readingView, in: layout.reading)
    place(qrCodeView, in: layout.qrCode)
    place(dateLabel, in: layout.date)
    if let date = layout.date {
      dateLabel.font = .clockDigits(lineHeight: date.height)
    }

    // The controls stand side by side in the bottom right corner, the last one outermost.
    for (place, control) in controls.reversed().enumerated() {
      control.frame = CGRect(
        x: content.maxX - Self.controlMargin - Self.controlSize * CGFloat(place + 1),
        y: content.maxY - Self.controlMargin - Self.controlSize,
        width: Self.controlSize, height: Self.controlSize)
    }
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
    readingView.text = ClockReading.text(
      unixTime: unixTime, format: settings.format, timeZone: .current)
    qrCodeView.message = ClockReading.wholeSeconds(unixTime: unixTime)
    dateLabel.text = ClockReading.dateAndTime(
      unixTime: unixTime, timeZone: .current, locale: .current)
    borderView.show(SecondSweep(unixTime: unixTime))
  }

  /// Set on the window, so that the panels the clock presents follow it too.
  private func applyAppearance() {
    viewIfLoaded?.window?.overrideUserInterfaceStyle = settings.appearance.interfaceStyle
  }

  /// A part of the clock that the layout leaves out is hidden.
  private func place(_ part: UIView, in frame: CGRect?) {
    part.isHidden = frame == nil
    if let frame {
      part.frame = frame
    }
  }

  /// Shows the controls, then hides them again so nothing but the clock stays in the shot.
  private func revealControls() {
    controlsHiding?.cancel()
    setControls(alpha: 1)
    controlsHiding = Task {
      guard (try? await Task.sleep(for: Self.controlsVisibleDuration)) != nil else { return }
      UIView.animate(withDuration: 0.3) { self.setControls(alpha: 0) }
    }
  }

  private func setControls(alpha: CGFloat) {
    for control in controls {
      control.alpha = alpha
    }
  }

  private func makeControl(
    symbol: String, label: String, action: @escaping () -> Void
  ) -> UIButton {
    var configuration = UIButton.Configuration.plain()
    configuration.image = UIImage(systemName: symbol)
    configuration.preferredSymbolConfigurationForImage = .init(pointSize: 28)
    configuration.baseForegroundColor = .secondaryLabel
    let control = UIButton(configuration: configuration, primaryAction: UIAction { _ in action() })
    control.accessibilityLabel = label
    control.alpha = 0
    return control
  }

  /// The settings panel, wired so that a choice made in it changes the clock.
  func makeSettingsPanel() -> SettingsViewController {
    let panel = SettingsViewController(settings: settings) { [unowned self] in
      settings = $0
      // Only a choice made on this device goes to the others. Settings that came from them
      // are not sent back, which could undo a newer choice made there.
      if let cloud {
        settings.store(in: cloud)
      }
    }
    settingsPanel = panel
    return panel
  }

  /// iCloud keeps the choice that was made last on any device. Whatever it holds takes the
  /// place of what this device has; what it does not hold stays as it is.
  private func adoptSettingsFromCloud() {
    guard let cloud else { return }
    let adopted = ClockSettings(storedIn: cloud, default: settings)
    if adopted != settings {
      settings = adopted
    }
  }

  // The system announces a change in iCloud on a thread of its own choosing.
  @objc nonisolated private func cloudDidChange() {
    Task { @MainActor in adoptSettingsFromCloud() }
  }

  @objc nonisolated private func appWillEnterForeground() {
    Task { @MainActor in
      cloud?.synchronize()
      adoptSettingsFromCloud()
    }
  }

  private func showSettings() {
    let panel = UINavigationController(rootViewController: makeSettingsPanel())
    // A popover next to its button on an iPad, which leaves the clock in view.
    panel.modalPresentationStyle = .popover
    panel.popoverPresentationController?.sourceItem = settingsButton
    // From iOS 26 on, popovers and low sheets are made of glass. The white of the digits and
    // of the QR code shining through it leaves the settings too faint to read, so the panel
    // gets the solid background a list has everywhere else.
    panel.popoverPresentationController?.backgroundColor = .systemGroupedBackground
    // An iPhone shows a sheet instead. At half height, and without the dimming that normally
    // goes with a sheet, it too leaves the clock in view as a preview of each choice.
    if let sheet = panel.popoverPresentationController?.adaptiveSheetPresentationController {
      let halfHeight = UISheetPresentationController.Detent.medium()
      if #available(iOS 26.1, *) {
        halfHeight.backgroundEffect = UIColorEffect(color: .systemGroupedBackground)
      }
      sheet.detents = [halfHeight, .large()]
      sheet.largestUndimmedDetentIdentifier = halfHeight.identifier
      sheet.prefersGrabberVisible = true
    }
    present(panel, animated: true)
  }

  private func showInfo() {
    let panel = UINavigationController(rootViewController: InfoViewController())
    // The default sheet on iPad is too short to show the links at the end of the text.
    panel.modalPresentationStyle = .pageSheet
    present(panel, animated: true)
  }
}

extension ClockSettings.Appearance {
  fileprivate var interfaceStyle: UIUserInterfaceStyle {
    switch self {
    case .dark: .dark
    case .light: .light
    case .system: .unspecified
    }
  }
}

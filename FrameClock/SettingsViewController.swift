import UIKit

/// Lets the user choose what the clock shows. Every choice applies at once, so the clock behind
/// the panel shows what it will look like.
final class SettingsViewController: UICollectionViewController {
  fileprivate enum Section: Hashable {
    case clock
    case date
    case appearance
  }

  /// One row for each setting.
  fileprivate enum Item: Hashable {
    case face
    case format
    case qrCodePosition
    case date
    case dateSize
    case appearance
  }

  private static let popoverWidth: CGFloat = 375

  /// What the rows show. The owner sets it when the settings change somewhere else.
  var settings: ClockSettings {
    didSet {
      if settings != oldValue {
        showRows(animated: true)
      }
    }
  }

  private let onChange: (ClockSettings) -> Void
  private var dataSource: UICollectionViewDiffableDataSource<Section, Item>?

  // One control per row for the life of the panel: a new one in the middle of a tap would cut
  // its animation short.
  private lazy var dateSwitch = makeDateSwitch()
  private var menuButtons: [Item: UIButton] = [:]

  /// - Parameter onChange: Called with the new settings whenever the user changes one.
  init(settings: ClockSettings, onChange: @escaping (ClockSettings) -> Void) {
    self.settings = settings
    self.onChange = onChange
    super.init(
      collectionViewLayout: UICollectionViewCompositionalLayout { _, environment in
        var list = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        list.footerMode = .supplementary
        return .list(using: list, layoutEnvironment: environment)
      })
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func viewDidLoad() {
    super.viewDidLoad()
    title = "Settings"
    navigationItem.rightBarButtonItem = UIBarButtonItem(
      systemItem: .done,
      primaryAction: UIAction { [unowned self] _ in dismiss(animated: true) })
    dataSource = makeDataSource()
    showRows(animated: false)
  }

  override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    // On an iPad the panel is a popover, which is as large as its content asks for.
    preferredContentSize = CGSize(
      width: Self.popoverWidth,
      height: collectionView.collectionViewLayout.collectionViewContentSize.height)
  }

  override func collectionView(
    _ collectionView: UICollectionView, shouldSelectItemAt indexPath: IndexPath
  ) -> Bool {
    // The row with the switch is worked by the switch alone. Before iOS 17.4 a menu cannot be
    // opened for the user, so there a row with a menu is worked by its button alone as well.
    guard #available(iOS 17.4, *) else { return false }
    return dataSource?.itemIdentifier(for: indexPath) != .date
  }

  /// A tap anywhere on a row opens its menu, as a tap on the button at its end does.
  override func collectionView(
    _ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath
  ) {
    collectionView.deselectItem(at: indexPath, animated: true)
    if #available(iOS 17.4, *), let item = dataSource?.itemIdentifier(for: indexPath) {
      menuButtons[item]?.performPrimaryAction()
    }
  }

  /// What the user's choice in a menu or with the switch comes down to.
  func change<Value>(_ field: WritableKeyPath<ClockSettings, Value>, to value: Value) {
    settings[keyPath: field] = value
    onChange(settings)
  }

  /// Shows a row for every setting that has an effect on the clock as it is set.
  private func showRows(animated: Bool) {
    guard let dataSource else { return }
    let shown = Set(dataSource.snapshot().itemIdentifiers)
    var rows = NSDiffableDataSourceSnapshot<Section, Item>()
    rows.appendSections([.clock, .date, .appearance])
    rows.appendItems(
      [.face] + (settings.face == .qrCode ? [] : [.format])
        + (settings.face == .digitsAndQRCode ? [.qrCodePosition] : []),
      toSection: .clock)
    rows.appendItems([.date] + (settings.showsDate ? [.dateSize] : []), toSection: .date)
    rows.appendItems([.appearance], toSection: .appearance)
    // A row that stays may have to mark another choice.
    rows.reconfigureItems(rows.itemIdentifiers.filter(shown.contains))
    dataSource.apply(rows, animatingDifferences: animated)
    dateSwitch.setOn(settings.showsDate, animated: animated)
  }

  private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Item> {
    let row = UICollectionView.CellRegistration<UICollectionViewListCell, Item> {
      [unowned self] cell, _, item in
      var content = cell.defaultContentConfiguration()
      content.text = item.title
      cell.contentConfiguration = content
      cell.accessories = [accessory(of: item)]
    }
    let footer = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
      elementKind: UICollectionView.elementKindSectionFooter
    ) { [unowned self] view, _, indexPath in
      var content = view.defaultContentConfiguration()
      content.text = dataSource?.sectionIdentifier(for: indexPath.section)?.footer
      view.contentConfiguration = content
    }

    let dataSource = UICollectionViewDiffableDataSource<Section, Item>(
      collectionView: collectionView
    ) { collectionView, indexPath, item in
      collectionView.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
    }
    dataSource.supplementaryViewProvider = { collectionView, _, indexPath in
      collectionView.dequeueConfiguredReusableSupplementary(using: footer, for: indexPath)
    }
    return dataSource
  }

  private func accessory(of item: Item) -> UICellAccessory {
    let control: UIView =
      switch item {
      case .face: menuButton(of: item, for: \.face)
      case .format: menuButton(of: item, for: \.format)
      case .qrCodePosition: menuButton(of: item, for: \.qrCodePosition)
      case .dateSize: menuButton(of: item, for: \.dateSize)
      case .appearance: menuButton(of: item, for: \.appearance)
      case .date: dateSwitch
      }
    return .customView(configuration: .init(customView: control, placement: .trailing()))
  }

  /// The button at the end of a row that shows the choice in use and opens a menu of them all.
  private func menuButton<Choice: SettingsChoice>(
    of item: Item, for field: WritableKeyPath<ClockSettings, Choice>
  ) -> UIButton {
    let button = menuButtons[item] ?? makeMenuButton(named: item.title)
    menuButtons[item] = button
    let inUse = settings[keyPath: field]
    button.menu = UIMenu(
      children: Choice.allCases.map { choice in
        UIAction(
          title: choice.title, image: choice.symbolName.flatMap(UIImage.init(systemName:)),
          state: choice == inUse ? .on : .off
        ) { [unowned self] _ in
          change(field, to: choice)
        }
      })
    button.accessibilityValue = inUse.title
    return button
  }

  private func makeMenuButton(named name: String) -> UIButton {
    var configuration = UIButton.Configuration.plain()
    configuration.indicator = .popup
    // The grey in which a list writes the value of a row.
    configuration.baseForegroundColor = .secondaryLabel
    configuration.contentInsets.trailing = 0
    let button = UIButton(configuration: configuration)
    button.showsMenuAsPrimaryAction = true
    // Makes the button show the choice that is marked in its menu.
    button.changesSelectionAsPrimaryAction = true
    // Without it VoiceOver would read only the choice, not what it is a choice of.
    button.accessibilityLabel = name
    return button
  }

  private func makeDateSwitch() -> UISwitch {
    let toggle = UISwitch()
    toggle.isOn = settings.showsDate
    toggle.accessibilityLabel = Item.date.title
    toggle.addAction(
      UIAction { [unowned self] action in
        guard let toggle = action.sender as? UISwitch else { return }
        change(\.showsDate, to: toggle.isOn)
      }, for: .valueChanged)
    return toggle
  }
}

extension SettingsViewController.Item {
  fileprivate var title: String {
    switch self {
    case .face: "Show"
    case .format: "Format"
    case .qrCodePosition: "QR Code Position"
    case .date: "Date and Time"
    case .dateSize: "Size"
    case .appearance: "Appearance"
    }
  }
}

extension SettingsViewController.Section {
  fileprivate var footer: String {
    switch self {
    case .clock:
      return "The format sss.s counts the seconds of Unix time and starts again every 16 "
        + "minutes and 40 seconds. The others show the time of day. The QR code holds Unix "
        + "time in whole seconds."
    case .date:
      let now = ClockReading.dateAndTime(
        unixTime: Date().timeIntervalSince1970, timeZone: .current, locale: .current)
      return "Writes the date and the time at the top of the clock, the way this device "
        + "writes them: \(now)."
    case .appearance:
      return "In the dark appearance the QR code is light on dark. If your QR reader cannot "
        + "read such a code, use the light appearance."
    }
  }
}

/// A setting with a fixed list of choices, as its menu shows them.
private protocol SettingsChoice: CaseIterable, Equatable {
  var title: String { get }

  /// The system symbol that stands for the choice, for choices that are easier to tell apart
  /// by a picture.
  var symbolName: String? { get }
}

extension SettingsChoice {
  fileprivate var symbolName: String? { nil }
}

extension ClockSettings.Face: SettingsChoice {
  fileprivate var title: String {
    switch self {
    case .digits: "Digits"
    case .digitsAndQRCode: "Digits and QR Code"
    case .qrCode: "QR Code"
    }
  }
}

extension ClockReading.Format: SettingsChoice {
  fileprivate var title: String { rawValue }
}

extension ClockSettings.QRCodePosition: SettingsChoice {
  fileprivate var title: String {
    switch self {
    case .below: "Below"
    case .right: "Right"
    }
  }
}

extension ClockSettings.DateSize: SettingsChoice {
  fileprivate var title: String {
    switch self {
    case .small: "Small"
    case .medium: "Medium"
    case .large: "Large"
    }
  }
}

extension ClockSettings.Appearance: SettingsChoice {
  fileprivate var title: String {
    switch self {
    case .dark: "Dark"
    case .light: "Light"
    case .system: "System"
    }
  }

  fileprivate var symbolName: String? {
    switch self {
    case .dark: "moon"
    case .light: "sun.max"
    case .system: "circle.lefthalf.filled"
    }
  }
}

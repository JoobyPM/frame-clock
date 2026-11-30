import UIKit

/// Lets the user choose what the clock shows. Every choice applies at once, so the clock behind
/// the panel shows what it will look like.
final class SettingsViewController: UICollectionViewController {
  private enum Section: Hashable {
    case face
    case date
  }

  private enum Item: Hashable {
    case face(ClockSettings.Face)
    case date
  }

  private static let popoverWidth: CGFloat = 375

  private var settings: ClockSettings
  private let onChange: (ClockSettings) -> Void
  private var dataSource: UICollectionViewDiffableDataSource<Section, Item>?

  init(settings: ClockSettings, onChange: @escaping (ClockSettings) -> Void) {
    self.settings = settings
    self.onChange = onChange
    super.init(
      collectionViewLayout: UICollectionViewCompositionalLayout { section, environment in
        var list = UICollectionLayoutListConfiguration(appearance: .insetGrouped)
        // Only the faces need a heading; the date is a single switch that names itself.
        list.headerMode = section == 0 ? .supplementary : .none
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

    let dataSource = makeDataSource()
    var rows = NSDiffableDataSourceSnapshot<Section, Item>()
    rows.appendSections([.face, .date])
    rows.appendItems(ClockSettings.Face.allCases.map(Item.face), toSection: .face)
    rows.appendItems([.date], toSection: .date)
    dataSource.apply(rows, animatingDifferences: false)
    self.dataSource = dataSource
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
    // The date row is worked by its switch.
    dataSource?.itemIdentifier(for: indexPath) != .date
  }

  override func collectionView(
    _ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath
  ) {
    collectionView.deselectItem(at: indexPath, animated: true)
    guard let dataSource, case .face(let face) = dataSource.itemIdentifier(for: indexPath) else {
      return
    }
    settings.face = face
    onChange(settings)

    var rows = dataSource.snapshot()
    rows.reconfigureItems(rows.itemIdentifiers(inSection: .face))
    dataSource.apply(rows, animatingDifferences: false)
  }

  private func makeDataSource() -> UICollectionViewDiffableDataSource<Section, Item> {
    let row = UICollectionView.CellRegistration<UICollectionViewListCell, Item> {
      [unowned self] cell, _, item in
      var content = cell.defaultContentConfiguration()
      switch item {
      case .face(let face):
        let isInUse = face == settings.face
        content.text = face.title
        cell.accessories = isInUse ? [.checkmark()] : []
        // The checkmark alone tells VoiceOver nothing.
        cell.accessibilityTraits = isInUse ? [.button, .selected] : .button
      case .date:
        content.text = Self.dateTitle
        cell.accessories = [
          .customView(configuration: .init(customView: makeDateSwitch(), placement: .trailing()))
        ]
      }
      cell.contentConfiguration = content
    }
    let header = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
      elementKind: UICollectionView.elementKindSectionHeader
    ) { view, _, _ in
      var content = view.defaultContentConfiguration()
      content.text = "Show"
      view.contentConfiguration = content
    }
    let footer = UICollectionView.SupplementaryRegistration<UICollectionViewListCell>(
      elementKind: UICollectionView.elementKindSectionFooter
    ) { view, _, indexPath in
      var content = view.defaultContentConfiguration()
      content.text = indexPath.section == 0 ? Self.faceFooter : Self.dateFooter
      view.contentConfiguration = content
    }

    let dataSource = UICollectionViewDiffableDataSource<Section, Item>(
      collectionView: collectionView
    ) { collectionView, indexPath, item in
      collectionView.dequeueConfiguredReusableCell(using: row, for: indexPath, item: item)
    }
    dataSource.supplementaryViewProvider = { collectionView, kind, indexPath in
      collectionView.dequeueConfiguredReusableSupplementary(
        using: kind == UICollectionView.elementKindSectionHeader ? header : footer,
        for: indexPath)
    }
    return dataSource
  }

  private func makeDateSwitch() -> UISwitch {
    let toggle = UISwitch()
    toggle.isOn = settings.showsDate
    toggle.accessibilityLabel = Self.dateTitle
    toggle.addAction(
      UIAction { [unowned self] action in
        guard let toggle = action.sender as? UISwitch else { return }
        settings.showsDate = toggle.isOn
        onChange(settings)
      }, for: .valueChanged)
    return toggle
  }
}

extension SettingsViewController {
  fileprivate static let dateTitle = "Date"

  fileprivate static let faceFooter =
    "The QR code holds Unix time in whole seconds. Its last three digits are the seconds that "
    + "the digits show."

  fileprivate static var dateFooter: String {
    let now = ClockReading.dateAndTime(
      unixTime: Date().timeIntervalSince1970, timeZone: .current, locale: .current)
    return "Writes the date and the time at the top of the clock, as \(now)."
  }
}

extension ClockSettings.Face {
  fileprivate var title: String {
    switch self {
    case .digits: "Digits"
    case .digitsAndQRCode: "Digits and QR Code"
    case .qrCode: "QR Code"
    }
  }
}

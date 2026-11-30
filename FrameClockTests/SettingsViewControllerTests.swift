import Testing
import UIKit

@testable import FrameClock

@MainActor
struct SettingsViewControllerTests {
  private static let faceRows = [
    (ClockSettings.Face.digits, "Digits"),
    (.digitsAndQRCode, "Digits and QR Code"),
    (.qrCode, "QR Code"),
  ]
  private static let dateRow = IndexPath(item: 0, section: 1)

  @Test
  func listsTheFacesAndTheDate() throws {
    let panel = Panel(ClockSettings())

    #expect(panel.controller.title == "Settings")
    #expect(panel.collectionView.numberOfSections == 2)
    #expect(
      try (0..<3).map { try panel.text(ofRow: IndexPath(item: $0, section: 0)) }
        == Self.faceRows.map(\.1))
    #expect(panel.collectionView.numberOfItems(inSection: 1) == 1)
    #expect(try panel.text(ofRow: Self.dateRow) == "Date")
  }

  @Test(arguments: ClockSettings.Face.allCases)
  func marksTheFaceInUse(face: ClockSettings.Face) throws {
    let panel = Panel(ClockSettings(face: face))

    let marked = try (0..<3).map {
      try panel.cell(at: IndexPath(item: $0, section: 0)).accessibilityTraits.contains(.selected)
    }
    #expect(marked == Self.faceRows.map { $0.0 == face })
  }

  @Test(arguments: [0, 1, 2])
  func choosingAFaceAppliesItAtOnceAndMovesTheMark(row: Int) throws {
    let panel = Panel(ClockSettings(face: .digits, showsDate: true))
    let chosen = IndexPath(item: row, section: 0)

    #expect(panel.controller.collectionView(panel.collectionView, shouldSelectItemAt: chosen))
    panel.controller.collectionView(panel.collectionView, didSelectItemAt: chosen)

    #expect(panel.changes.last == ClockSettings(face: Self.faceRows[row].0, showsDate: true))
    let marked = try (0..<3).filter {
      try panel.cell(at: IndexPath(item: $0, section: 0)).accessibilityTraits.contains(.selected)
    }
    #expect(marked == [row])
  }

  @Test(arguments: [true, false])
  func theDateSwitchShowsAndAppliesTheChoice(showsDate: Bool) throws {
    let panel = Panel(ClockSettings(face: .qrCode, showsDate: showsDate))
    let toggle = try panel.dateSwitch()
    #expect(toggle.isOn == showsDate)
    #expect(toggle.accessibilityLabel == "Date")

    toggle.isOn = !showsDate
    toggle.sendActions(for: .valueChanged)

    #expect(panel.changes == [ClockSettings(face: .qrCode, showsDate: !showsDate)])
    #expect(
      !panel.controller.collectionView(panel.collectionView, shouldSelectItemAt: Self.dateRow))
  }

  @Test
  func explainsTheCodeAndShowsWhatTheDateLooksLike() throws {
    let panel = Panel(ClockSettings())

    let faceFooter = try panel.text(
      ofSupplementary: UICollectionView.elementKindSectionFooter, inSection: 0)
    let dateFooter = try panel.text(
      ofSupplementary: UICollectionView.elementKindSectionFooter, inSection: 1)
    #expect(
      try panel.text(ofSupplementary: UICollectionView.elementKindSectionHeader, inSection: 0)
        == "Show")
    #expect(faceFooter.contains("Unix time"))
    #expect(dateFooter.firstMatch(of: /\d{4}-\d{2}-\d{2}/) != nil)
  }

  @Test
  func asksForAPopoverJustLargeEnoughForItsList() {
    let panel = Panel(ClockSettings())

    let size = panel.controller.preferredContentSize
    #expect(size.width == 375)
    #expect(size.height > 200)
    #expect(size.height == panel.collectionView.contentSize.height)
  }

  /// The settings panel at the size of a popover, with a record of the changes it reports.
  @MainActor
  private final class Panel {
    let controller: SettingsViewController
    private(set) var changes: [ClockSettings] = []

    var collectionView: UICollectionView { controller.collectionView }

    init(_ settings: ClockSettings) {
      var report: (ClockSettings) -> Void = { _ in }
      controller = SettingsViewController(settings: settings) { report($0) }
      report = { [unowned self] in changes.append($0) }
      controller.view.frame = CGRect(x: 0, y: 0, width: 375, height: 700)
      controller.view.layoutIfNeeded()
    }

    func cell(at indexPath: IndexPath) throws -> UICollectionViewCell {
      collectionView.layoutIfNeeded()
      return try #require(collectionView.cellForItem(at: indexPath))
    }

    func text(ofRow indexPath: IndexPath) throws -> String {
      try text(of: try cell(at: indexPath))
    }

    func text(ofSupplementary kind: String, inSection section: Int) throws -> String {
      collectionView.layoutIfNeeded()
      return try text(
        of: try #require(
          collectionView.supplementaryView(
            forElementKind: kind, at: IndexPath(item: 0, section: section))
            as? UICollectionViewCell))
    }

    func dateSwitch() throws -> UISwitch {
      func switches(in view: UIView) -> [UISwitch] {
        view.subviews.flatMap { ($0 as? UISwitch).map { [$0] } ?? switches(in: $0) }
      }
      return try #require(switches(in: try cell(at: IndexPath(item: 0, section: 1))).first)
    }

    private func text(of cell: UICollectionViewCell) throws -> String {
      try #require((cell.contentConfiguration as? UIListContentConfiguration)?.text)
    }
  }
}

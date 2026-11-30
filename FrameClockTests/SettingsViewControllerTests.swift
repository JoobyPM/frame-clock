import Testing
import UIKit

@testable import FrameClock

@MainActor
struct SettingsViewControllerTests {
  /// Settings with which the panel has a row for every setting.
  nonisolated private static let everyRow = ClockSettings(
    face: .digitsAndQRCode, format: .minutes, qrCodePosition: .right, showsDate: true,
    dateSize: .large, appearance: .system)

  nonisolated private static func everyRow(with change: (inout ClockSettings) -> Void)
    -> ClockSettings
  {
    var settings = everyRow
    change(&settings)
    return settings
  }

  @Test(arguments: [
    (ClockSettings(), [["Show", "Format"], ["Date and Time"], ["Appearance"]]),
    (ClockSettings(face: .qrCode), [["Show"], ["Date and Time"], ["Appearance"]]),
    (
      everyRow,
      [["Show", "Format", "QR Code Position"], ["Date and Time", "Size"], ["Appearance"]]
    ),
  ])
  func listsTheSettingsThatHaveAnEffect(settings: ClockSettings, rows: [[String]]) throws {
    let panel = Panel(settings)

    #expect(panel.controller.title == "Settings")
    #expect(try panel.rows() == rows)
  }

  @Test(arguments: [
    ("Show", ["Digits", "Digits and QR Code", "QR Code"], "Digits and QR Code"),
    ("Format", ["sss.s", "ss.s", "mm:ss", "mm:ss.s", "hh:mm:ss", "hh:mm:ss.s"], "mm:ss"),
    ("QR Code Position", ["Below", "Right"], "Right"),
    ("Size", ["Small", "Medium", "Large"], "Large"),
    ("Appearance", ["Dark", "Light", "System"], "System"),
  ])
  func offersEveryChoiceOfASettingInAMenuAndMarksTheOneInUse(
    row: String, choices: [String], inUse: String
  ) throws {
    let panel = Panel(Self.everyRow)

    let actions = try panel.choices(ofRow: row)

    #expect(actions.map(\.title) == choices)
    #expect(actions.filter { $0.state == .on }.map(\.title) == [inUse])
  }

  @Test
  func showsTheAppearancesWithASymbolEach() throws {
    let panel = Panel(Self.everyRow)

    #expect(try panel.choices(ofRow: "Appearance").allSatisfy { $0.image != nil })
    #expect(try panel.choices(ofRow: "Format").allSatisfy { $0.image == nil })
  }

  @Test(arguments: [
    ("Show", "QR Code", everyRow { $0.face = .qrCode }),
    ("Format", "hh:mm:ss.s", everyRow { $0.format = .hoursAndTenths }),
    ("QR Code Position", "Below", everyRow { $0.qrCodePosition = .below }),
    ("Size", "Small", everyRow { $0.dateSize = .small }),
    ("Appearance", "Light", everyRow { $0.appearance = .light }),
  ])
  func choosingFromAMenuAppliesTheChoiceAtOnceAndMarksIt(
    row: String, choice: String, expected: ClockSettings
  ) throws {
    let panel = Panel(Self.everyRow)

    try panel.choose(choice, inRow: row)

    #expect(panel.changes == [expected])
    #expect(panel.controller.settings == expected)
    #expect(try panel.choices(ofRow: row).filter { $0.state == .on }.map(\.title) == [choice])
  }

  @Test
  func showsAndHidesTheRowsThatDependOnAChoice() throws {
    let panel = Panel(ClockSettings())

    try panel.choose("Digits and QR Code", inRow: "Show")
    #expect(try panel.rows().first == ["Show", "Format", "QR Code Position"])

    try panel.choose("QR Code", inRow: "Show")
    #expect(try panel.rows().first == ["Show"])
  }

  @Test(arguments: [true, false])
  func theSwitchShowsAndAppliesWhetherTheDateIsShown(showsDate: Bool) throws {
    let panel = Panel(ClockSettings(showsDate: showsDate))
    let toggle = try panel.dateSwitch()
    #expect(toggle.isOn == showsDate)
    #expect(toggle.accessibilityLabel == "Date and Time")

    toggle.isOn = !showsDate
    toggle.sendActions(for: .valueChanged)

    #expect(panel.changes == [ClockSettings(showsDate: !showsDate)])
    #expect(try panel.rows()[1] == (showsDate ? ["Date and Time"] : ["Date and Time", "Size"]))
    #expect(try panel.dateSwitch() === toggle)
  }

  @Test
  func showsSettingsThatWereChangedSomewhereElseWithoutReportingThem() throws {
    let panel = Panel(ClockSettings())

    panel.controller.settings = Self.everyRow

    #expect(panel.changes.isEmpty)
    #expect(
      try panel.rows()
        == [["Show", "Format", "QR Code Position"], ["Date and Time", "Size"], ["Appearance"]])
    #expect(try panel.dateSwitch().isOn)
    #expect(
      try panel.choices(ofRow: "Show").filter { $0.state == .on }.map(\.title)
        == ["Digits and QR Code"])
    #expect(
      try panel.choices(ofRow: "Appearance").filter { $0.state == .on }.map(\.title) == ["System"])
  }

  @Test
  func explainsTheFormatsTheDateAndTheQRCodeOfTheDarkAppearance() throws {
    let panel = Panel(ClockSettings())

    let footers = try (0..<3).map { try panel.footer(ofSection: $0) }

    #expect(footers[0].contains("sss.s"))
    #expect(footers[0].contains("Unix time"))
    #expect(footers[1].firstMatch(of: /\d{1,2}:\d{2}/) != nil)
    #expect(footers[2].contains("light on dark"))
  }

  @Test
  func showsTheChoiceInUseOnTheButtonOfEachMenu() throws {
    let panel = Panel(Self.everyRow)

    let shown = try ["Show", "Format", "QR Code Position", "Size", "Appearance"].map {
      try panel.menuButton(ofRow: $0)
    }

    #expect(
      shown.map(\.accessibilityValue) == [
        "Digits and QR Code", "mm:ss", "Right", "Large", "System",
      ])
    #expect(
      shown.map(\.accessibilityLabel)
        == ["Show", "Format", "QR Code Position", "Size", "Appearance"])
    #expect(shown.allSatisfy { $0.showsMenuAsPrimaryAction && $0.changesSelectionAsPrimaryAction })
  }

  @Test
  func letsATapOnARowOpenItsMenuButLeavesTheSwitchRowToItsSwitch() throws {
    let panel = Panel(Self.everyRow)

    let selectable = try panel.rows().enumerated().map { section, rows in
      rows.indices.map {
        panel.controller.collectionView(
          panel.collectionView, shouldSelectItemAt: IndexPath(item: $0, section: section))
      }
    }

    #expect(selectable == [[true, true, true], [false, true], [true]])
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
      controller.view.frame = CGRect(x: 0, y: 0, width: 375, height: 900)
      controller.view.layoutIfNeeded()
    }

    /// The titles of the rows, section by section.
    func rows() throws -> [[String]] {
      collectionView.layoutIfNeeded()
      return try (0..<collectionView.numberOfSections).map { section in
        try (0..<collectionView.numberOfItems(inSection: section)).map { item in
          try text(of: try cell(at: IndexPath(item: item, section: section)))
        }
      }
    }

    func menuButton(ofRow title: String) throws -> UIButton {
      try #require(views(of: UIButton.self, in: try cell(titled: title)).first)
    }

    /// What the menu at the end of a row offers.
    func choices(ofRow title: String) throws -> [UIAction] {
      let menu = try #require(try menuButton(ofRow: title).menu)
      return try menu.children.map { try #require($0 as? UIAction) }
    }

    func choose(_ choice: String, inRow title: String) throws {
      let action = try #require(try choices(ofRow: title).first { $0.title == choice })
      action.performWithSender(nil, target: nil)
    }

    func dateSwitch() throws -> UISwitch {
      try #require(views(of: UISwitch.self, in: try cell(titled: "Date and Time")).first)
    }

    func footer(ofSection section: Int) throws -> String {
      collectionView.layoutIfNeeded()
      return try text(
        of: try #require(
          collectionView.supplementaryView(
            forElementKind: UICollectionView.elementKindSectionFooter,
            at: IndexPath(item: 0, section: section)) as? UICollectionViewCell))
    }

    private func cell(titled title: String) throws -> UICollectionViewCell {
      collectionView.layoutIfNeeded()
      for section in 0..<collectionView.numberOfSections {
        for item in 0..<collectionView.numberOfItems(inSection: section) {
          let cell = try cell(at: IndexPath(item: item, section: section))
          if try text(of: cell) == title {
            return cell
          }
        }
      }
      throw MissingRow(title: title)
    }

    private func cell(at indexPath: IndexPath) throws -> UICollectionViewCell {
      try #require(collectionView.cellForItem(at: indexPath))
    }

    private func text(of cell: UICollectionViewCell) throws -> String {
      try #require((cell.contentConfiguration as? UIListContentConfiguration)?.text)
    }

    private func views<View: UIView>(of type: View.Type, in view: UIView) -> [View] {
      view.subviews.flatMap { ($0 as? View).map { [$0] } ?? views(of: type, in: $0) }
    }
  }

  private struct MissingRow: Error {
    let title: String
  }
}

import UIKit

/// The reading in large digits, drawn from one pre-rendered image per character.
///
/// Rasterising digits this large takes longer than one 120 Hz refresh, so a label that redraws
/// whenever a digit changes puts that frame on screen late. Swapping in a cached image is free.
///
/// The digits fill the view from edge to edge when the view has the shape of `aspectRatio`, so
/// whoever lays the view out decides how much room to leave around them.
final class ReadingView: UIView {
  /// How far the digits reach above and below the baseline they stand on. Digits are much
  /// shorter than a line of text in the same font, which also has to fit accents and
  /// descenders, so the line height would reserve room the digits never use.
  private struct Ink {
    let aboveBaseline: CGFloat
    let belowBaseline: CGFloat

    var height: CGFloat { aboveBaseline + belowBaseline }

    init(of font: UIFont) {
      let line = CTLineCreateWithAttributedString(
        NSAttributedString(string: ClockReading.alphabet, attributes: [.font: font]))
      let bounds = CTLineGetBoundsWithOptions(line, .useGlyphPathBounds)
      aboveBaseline = bounds.maxY
      belowBaseline = -bounds.minY
    }
  }

  private static let referenceFontSize: CGFloat = 100

  /// Fixed-width digits give every reading the same shape, so one sample fixes the layout.
  private static let sample = ClockReading.text(unixTenths: 0)

  /// The width of a reading divided by its height.
  static let aspectRatio: CGFloat = {
    let size = readingSize(in: .clockDigits(ofSize: referenceFontSize))
    return size.width / size.height
  }()

  private let cells = ReadingView.sample.map { _ in UIView() }
  private var glyphs: [Character: UIImage] = [:]

  var text = "" {
    didSet {
      if text != oldValue {
        showGlyphs()
      }
    }
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    cells.forEach(addSubview)
    // The colour of the digits is part of their images, which the next layout renders anew.
    registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ReadingView, _) in
      view.setNeedsLayout()
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    // Each glyph is rounded up to whole points, which must not push the reading past the
    // bounds, and an image cannot be rendered at zero size.
    let available = CGSize(width: bounds.width - CGFloat(cells.count), height: bounds.height - 1)
    guard available.width > 0, available.height > 0 else { return }

    let font = Self.font(fitting: available)
    let ink = Ink(of: font)
    let cellSizes = Self.sample.map { Self.glyphSize(of: $0, in: font, ink: ink) }
    let width = cellSizes.reduce(0) { $0 + $1.width }
    var x = ((bounds.width - width) / 2).rounded()
    for (cell, size) in zip(cells, cellSizes) {
      cell.frame = CGRect(
        origin: CGPoint(x: x, y: ((bounds.height - size.height) / 2).rounded()),
        size: size)
      x += size.width
    }

    glyphs = Dictionary(
      uniqueKeysWithValues: ClockReading.alphabet.map {
        ($0, glyphImage(of: $0, in: font, ink: ink))
      })
    showGlyphs()
  }

  private func showGlyphs() {
    for (cell, character) in zip(cells, text) {
      cell.layer.contents = glyphs[character]?.cgImage
    }
  }

  private func glyphImage(of character: Character, in font: UIFont, ink: Ink) -> UIImage {
    let format = UIGraphicsImageRendererFormat(for: traitCollection)
    // Black or white on transparent needs no wide colour; the default would double the memory.
    format.preferredRange = .standard
    let size = Self.glyphSize(of: character, in: font, ink: ink)
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in
      // Text is drawn from the top of its line, which lies the font's ascent above the
      // baseline. Shifting it up puts the top of the digits at the top of the image.
      (String(character) as NSString).draw(
        at: CGPoint(x: 0, y: ink.aboveBaseline - font.ascender),
        withAttributes: [
          .font: font,
          .foregroundColor: UIColor.clockForeground.resolvedColor(with: traitCollection),
        ])
    }
  }

  /// Whole points, so a glyph image maps onto its cell pixel for pixel and stays sharp.
  private static func glyphSize(of character: Character, in font: UIFont, ink: Ink) -> CGSize {
    let width = (String(character) as NSString).size(withAttributes: [.font: font]).width
    return CGSize(width: width.rounded(.up), height: ink.height.rounded(.up))
  }

  private static func readingSize(in font: UIFont) -> CGSize {
    CGSize(
      width: (sample as NSString).size(withAttributes: [.font: font]).width,
      height: Ink(of: font).height)
  }

  private static func font(fitting size: CGSize) -> UIFont {
    let reference = UIFont.clockDigits(ofSize: referenceFontSize)
    let estimate = UIFont.clockDigits(
      ofSize: referenceFontSize * scale(fitting: reference, into: size))
    // The system font spaces its glyphs more widely at small sizes, so a size scaled from the
    // reference can come out too wide. Measuring the estimate itself corrects that.
    return .clockDigits(ofSize: estimate.pointSize * min(1, scale(fitting: estimate, into: size)))
  }

  private static func scale(fitting font: UIFont, into size: CGSize) -> CGFloat {
    let readingSize = readingSize(in: font)
    return min(size.width / readingSize.width, size.height / readingSize.height)
  }
}

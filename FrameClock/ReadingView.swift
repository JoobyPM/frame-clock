import UIKit

/// The reading in large digits, drawn from one pre-rendered image per character.
///
/// Rasterising digits this large takes longer than one 120 Hz refresh, so a label that redraws
/// whenever a digit changes puts that frame on screen late. Swapping in a cached image is free.
///
/// The digits fill the view from edge to edge when the view has the shape that `aspectRatio`
/// gives for its sample, so whoever lays the view out decides how much room to leave around them.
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

  private var cells: [UIView] = []
  private var glyphs: [Character: UIImage] = [:]

  /// A reading of the shape that `text` will have. Fixed-width digits make every reading of one
  /// shape equally wide, so the sample alone fixes the layout.
  var sample = "" {
    didSet {
      guard sample != oldValue else { return }
      for cell in cells {
        cell.removeFromSuperview()
      }
      cells = sample.map { _ in UIView() }
      cells.forEach(addSubview)
      // A reading of the old shape would put its characters in the wrong cells.
      text = ""
      setNeedsLayout()
    }
  }

  var text = "" {
    didSet {
      if text != oldValue {
        showGlyphs()
      }
    }
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    // The colour of the digits is part of their images, which the next layout renders anew.
    registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ReadingView, _) in
      view.setNeedsLayout()
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  /// The width of a reading of the sample's shape divided by its height.
  static func aspectRatio(of sample: String) -> CGFloat {
    let size = size(of: sample, in: .clockDigits(ofSize: referenceFontSize))
    return size.width / size.height
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    // Each glyph is rounded up to whole points, which must not push the reading past the
    // bounds, and an image cannot be rendered at zero size.
    let available = CGSize(width: bounds.width - CGFloat(cells.count), height: bounds.height - 1)
    guard !cells.isEmpty, available.width > 0, available.height > 0 else { return }

    let font = Self.font(fitting: sample, into: available)
    let ink = Ink(of: font)
    let cellSizes = sample.map { Self.glyphSize(of: $0, in: font, ink: ink) }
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

  /// Each character is measured on its own, the way it is drawn.
  private static func size(of sample: String, in font: UIFont) -> CGSize {
    CGSize(
      width: sample.reduce(0) {
        $0 + (String($1) as NSString).size(withAttributes: [.font: font]).width
      },
      height: Ink(of: font).height)
  }

  private static func font(fitting sample: String, into size: CGSize) -> UIFont {
    let reference = UIFont.clockDigits(ofSize: referenceFontSize)
    let estimate = UIFont.clockDigits(
      ofSize: referenceFontSize * scale(fitting: sample, in: reference, into: size))
    // The system font spaces its glyphs more widely at small sizes, so a size scaled from the
    // reference can come out too wide. Measuring the estimate itself corrects that.
    return .clockDigits(
      ofSize: estimate.pointSize * min(1, scale(fitting: sample, in: estimate, into: size)))
  }

  private static func scale(fitting sample: String, in font: UIFont, into size: CGSize) -> CGFloat {
    let sampleSize = Self.size(of: sample, in: font)
    return min(size.width / sampleSize.width, size.height / sampleSize.height)
  }
}

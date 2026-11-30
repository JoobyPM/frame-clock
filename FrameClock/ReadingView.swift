import UIKit

/// The reading in white digits, drawn from one pre-rendered image per character.
///
/// Rasterising digits this large takes longer than one 120 Hz refresh, so a label that redraws
/// whenever a digit changes puts that frame on screen late. Swapping in a cached image is free.
final class ReadingView: UIView {
  private static let referenceFontSize: CGFloat = 100

  /// Leaves a black margin around the digits so OCR never sees them touch the band.
  private static let fillFraction: CGFloat = 0.9

  /// Fixed-width digits give every reading the same shape, so one sample fixes the layout.
  private static let sample = ClockReading.text(unixTenths: 0)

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
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    // An image cannot be rendered at zero size.
    guard !bounds.isEmpty else { return }

    let font = Self.font(fitting: bounds.size)
    let cellSizes = Self.sample.map { Self.glyphSize(of: $0, in: font) }
    let width = cellSizes.reduce(0) { $0 + $1.width }
    var x = ((bounds.width - width) / 2).rounded()
    for (cell, size) in zip(cells, cellSizes) {
      cell.frame = CGRect(
        origin: CGPoint(x: x, y: ((bounds.height - size.height) / 2).rounded()),
        size: size)
      x += size.width
    }

    glyphs = Dictionary(
      uniqueKeysWithValues: ClockReading.alphabet.map { ($0, glyphImage(of: $0, in: font)) })
    showGlyphs()
  }

  private func showGlyphs() {
    for (cell, character) in zip(cells, text) {
      cell.layer.contents = glyphs[character]?.cgImage
    }
  }

  private func glyphImage(of character: Character, in font: UIFont) -> UIImage {
    let format = UIGraphicsImageRendererFormat(for: traitCollection)
    // White on transparent needs no wide colour; the default would double the memory.
    format.preferredRange = .standard
    let size = Self.glyphSize(of: character, in: font)
    return UIGraphicsImageRenderer(size: size, format: format).image { _ in
      (String(character) as NSString).draw(
        at: .zero, withAttributes: [.font: font, .foregroundColor: UIColor.white])
    }
  }

  /// Whole points, so a glyph image maps onto its cell pixel for pixel and stays sharp.
  private static func glyphSize(of character: Character, in font: UIFont) -> CGSize {
    let size = (String(character) as NSString).size(withAttributes: [.font: font])
    return CGSize(width: size.width.rounded(.up), height: size.height.rounded(.up))
  }

  private static func font(fitting size: CGSize) -> UIFont {
    let sampleSize = (sample as NSString).size(withAttributes: [
      .font: font(ofSize: referenceFontSize)
    ])
    let scale = min(size.width / sampleSize.width, size.height / sampleSize.height)
    return font(ofSize: referenceFontSize * scale * fillFraction)
  }

  /// Fixed-width digits keep every reading the same width, so the text never shifts between
  /// frames; the proportional system face avoids the slashed zero of monospaced fonts.
  private static func font(ofSize size: CGFloat) -> UIFont {
    .monospacedDigitSystemFont(ofSize: size, weight: .medium)
  }
}

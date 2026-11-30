import CoreImage.CIFilterBuiltins
import UIKit

/// A QR code of a short message, in the colours of the clock: light on dark in the dark
/// appearance, dark on light in the light one. The code stands in the middle of the view with
/// clear space all round it.
final class QRCodeView: UIView {
  /// The clear space the QR standard asks for on every side of a code, in modules.
  private static let clearSpaceModules = 4

  /// The image the system makes of a code already has this much of it on every side.
  private static let clearSpaceModulesInImage = 1

  /// The side of the smallest QR code there is, in modules. The message of the clock, ten
  /// digits, fits it.
  private static let smallestCodeModules = 21

  /// The clear space on every side of the code as a fraction of the side of the code, for a
  /// message that fits the smallest code. Whoever lays the view out needs it to make the view
  /// as much larger than the code is meant to be.
  static let clearSpace = CGFloat(clearSpaceModules) / CGFloat(smallestCodeModules)

  /// The strongest of the four levels: a reader can lose 30% of the code and still read it.
  private static let correctionLevel = "H"

  private let context = CIContext()
  private let codeView = UIView()

  /// The code with one pixel per module, or nil if the message is too long for a QR code.
  private var code: CGImage? {
    didSet {
      codeView.layer.contents = code
      if code?.width != oldValue?.width {
        setNeedsLayout()
      }
    }
  }

  var message = "" {
    didSet {
      if message != oldValue {
        drawCode()
      }
    }
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    backgroundColor = .clockBackground
    // Each module is one pixel of the image and many pixels of the screen. The default
    // smoothing would blur every edge between two modules.
    codeView.layer.magnificationFilter = .nearest
    addSubview(codeView)
    // The colours of the code are part of its image.
    registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: QRCodeView, _) in
      view.drawCode()
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    guard let code else { return }

    // Every module covers the same whole number of pixels, so all of them are equally wide
    // and sharp. The tile around the code only gets wider for it.
    let scale = traitCollection.displayScale
    let tileModules = CGFloat(
      code.width + 2 * (Self.clearSpaceModules - Self.clearSpaceModulesInImage))
    let modulePixels = (min(bounds.width, bounds.height) * scale / tileModules).rounded(.down)
    let sidePixels = CGFloat(code.width) * modulePixels
    codeView.frame = CGRect(
      x: ((bounds.width * scale - sidePixels) / 2).rounded() / scale,
      y: ((bounds.height * scale - sidePixels) / 2).rounded() / scale,
      width: sidePixels / scale, height: sidePixels / scale)
  }

  private func drawCode() {
    let generator = CIFilter.qrCodeGenerator()
    generator.message = Data(message.utf8)
    generator.correctionLevel = Self.correctionLevel
    // The generator draws black modules on white.
    let colours = CIFilter.falseColor()
    colours.inputImage = generator.outputImage
    colours.color0 = CIColor(color: UIColor.clockForeground.resolvedColor(with: traitCollection))
    colours.color1 = CIColor(color: UIColor.clockBackground.resolvedColor(with: traitCollection))
    code = colours.outputImage.flatMap { context.createCGImage($0, from: $0.extent) }
  }
}

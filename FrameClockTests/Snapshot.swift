import CoreImage
import Testing
import UIKit
import Vision

/// What a view draws, at one pixel per point.
@MainActor
struct Snapshot {
  struct Pixel {
    let red: UInt8
    let green: UInt8
    let blue: UInt8
    let alpha: UInt8

    var isUnpainted: Bool { alpha == 0 }
    var isPainted: Bool { alpha == 255 }
    var isBlack: Bool { alpha == 255 && red == 0 && green == 0 && blue == 0 }
    var isWhite: Bool { alpha == 255 && red == 255 && green == 255 && blue == 255 }
    var isBlue: Bool { alpha == 255 && Int(blue) - Int(red) > 60 }
    var isOrange: Bool { alpha == 255 && Int(red) - Int(blue) > 60 }
  }

  private static let bytesPerPixel = 4

  private let width: Int
  private let bytes: [UInt8]
  private let image: CGImage

  init(of view: UIView) throws {
    let width = Int(view.bounds.width)
    let height = Int(view.bounds.height)
    var bytes = [UInt8](repeating: 0, count: width * height * Self.bytesPerPixel)
    image = try bytes.withUnsafeMutableBytes { buffer in
      let context = try #require(
        CGContext(
          data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8,
          bytesPerRow: width * Self.bytesPerPixel, space: CGColorSpaceCreateDeviceRGB(),
          bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue))
      // Core Graphics counts rows from the bottom, UIKit from the top.
      context.translateBy(x: 0, y: CGFloat(height))
      context.scaleBy(x: 1, y: -1)
      view.layer.render(in: context)
      return try #require(context.makeImage())
    }
    self.width = width
    self.bytes = bytes
  }

  func hasPixel(where matches: (Pixel) -> Bool) -> Bool {
    stride(from: 0, to: bytes.count, by: Self.bytesPerPixel).contains { matches(pixel(at: $0)) }
  }

  func pixel(x: Int, y: Int) -> Pixel {
    pixel(at: (y * width + x) * Self.bytesPerPixel)
  }

  /// Every piece of text OCR finds in the snapshot.
  func recognizedText() throws -> [String] {
    let request = VNRecognizeTextRequest()
    request.usesLanguageCorrection = false
    try VNImageRequestHandler(cgImage: image).perform([request])
    return (request.results ?? []).compactMap { $0.topCandidates(1).first?.string }
  }

  /// The digits OCR finds, in reading order. OCR occasionally splits a reading at the decimal
  /// point or drops the point, so this is the stable way to check which digits are drawn.
  func recognizedDigits() throws -> String {
    try recognizedText().joined().filter(\.isNumber)
  }

  /// The message of every QR code a reader finds in the snapshot.
  /// Read with Core Image, because the barcode reader of Vision does not run in the simulator.
  func qrCodeMessages() throws -> [String] {
    let detector = try #require(CIDetector(ofType: CIDetectorTypeQRCode, context: nil))
    return detector.features(in: CIImage(cgImage: image))
      .compactMap { ($0 as? CIQRCodeFeature)?.messageString }
  }

  private func pixel(at offset: Int) -> Pixel {
    Pixel(
      red: bytes[offset], green: bytes[offset + 1], blue: bytes[offset + 2],
      alpha: bytes[offset + 3])
  }
}

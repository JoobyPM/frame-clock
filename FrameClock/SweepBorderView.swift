import UIKit

/// A band around the edge of the view that a new colour sweeps over once per second.
///
/// The sweep starts at the top centre and runs clockwise at constant speed, painting over the
/// previous second's colour. The position of its leading edge shows the fraction of the second
/// far more finely than the digits do.
final class SweepBorderView: UIView {
  private static let thicknessFraction: CGFloat = 0.05

  // Complementary hues at moderate saturation: easy to tell apart on video without outshining
  // the white digits.
  private static let evenSecondColor = UIColor(red: 0.35, green: 0.60, blue: 0.90, alpha: 1)
  private static let oddSecondColor = UIColor(red: 0.90, green: 0.65, blue: 0.35, alpha: 1)

  private let previousSecondBand = CAShapeLayer()
  private let currentSecondBand = CAShapeLayer()

  /// The area the band leaves free.
  var innerFrame: CGRect {
    frame.insetBy(dx: bandThickness, dy: bandThickness)
  }

  /// Whole points, so the area inside the band starts on a pixel boundary and whatever is drawn
  /// there stays sharp.
  private var bandThickness: CGFloat {
    (min(bounds.width, bounds.height) * Self.thicknessFraction).rounded()
  }

  override init(frame: CGRect) {
    super.init(frame: frame)
    // Added in drawing order, so the current second's band lies over the previous one's.
    for band in [previousSecondBand, currentSecondBand] {
      band.fillColor = nil
      layer.addSublayer(band)
    }
  }

  @available(*, unavailable)
  required init?(coder: NSCoder) {
    fatalError("init(coder:) has not been implemented")
  }

  override func layoutSubviews() {
    super.layoutSubviews()
    let centreLine = bounds.insetBy(dx: bandThickness / 2, dy: bandThickness / 2)
    let perimeter = UIBezierPath()
    perimeter.move(to: CGPoint(x: centreLine.midX, y: centreLine.minY))
    perimeter.addLine(to: CGPoint(x: centreLine.maxX, y: centreLine.minY))
    perimeter.addLine(to: CGPoint(x: centreLine.maxX, y: centreLine.maxY))
    perimeter.addLine(to: CGPoint(x: centreLine.minX, y: centreLine.maxY))
    perimeter.addLine(to: CGPoint(x: centreLine.minX, y: centreLine.minY))
    perimeter.close()

    withoutImplicitAnimation {
      for band in [previousSecondBand, currentSecondBand] {
        band.frame = bounds
        band.path = perimeter.cgPath
        band.lineWidth = bandThickness
      }
    }
  }

  func show(_ sweep: SecondSweep) {
    let evenColor = Self.evenSecondColor.cgColor
    let oddColor = Self.oddSecondColor.cgColor
    withoutImplicitAnimation {
      currentSecondBand.strokeColor = sweep.isEvenSecond ? evenColor : oddColor
      previousSecondBand.strokeColor = sweep.isEvenSecond ? oddColor : evenColor
      currentSecondBand.strokeEnd = sweep.progress
    }
  }

  /// Core Animation would otherwise ease every change to these layers in over a quarter of a
  /// second, and the band would lag behind the time it stands for.
  private func withoutImplicitAnimation(_ changes: () -> Void) {
    CATransaction.begin()
    CATransaction.setDisableActions(true)
    changes()
    CATransaction.commit()
  }
}

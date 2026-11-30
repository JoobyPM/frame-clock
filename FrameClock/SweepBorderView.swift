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

  /// The radius of the corners of the screen this view fills, or zero if they are square.
  ///
  /// The screen cuts the band's outer corners to its own shape. The band rounds its inner
  /// corners about the same centres, so it keeps its thickness all the way round.
  var outerCornerRadius: CGFloat = 0 {
    didSet {
      if outerCornerRadius != oldValue {
        setNeedsLayout()
      }
    }
  }

  /// The rectangle the band leaves free, ignoring any rounding of its inner corners.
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
    // Where the screen's corners are no rounder than the band is thick, the inner corners
    // stay square.
    let innerRadius = max(0, outerCornerRadius - bandThickness)
    let radius =
      innerRadius > 0
      ? min(innerRadius + bandThickness / 2, centreLine.width / 2, centreLine.height / 2) : 0

    // Clockwise from the top centre, which is where each second's sweep starts.
    let arcCentres = [
      CGPoint(x: centreLine.maxX - radius, y: centreLine.minY + radius),
      CGPoint(x: centreLine.maxX - radius, y: centreLine.maxY - radius),
      CGPoint(x: centreLine.minX + radius, y: centreLine.maxY - radius),
      CGPoint(x: centreLine.minX + radius, y: centreLine.minY + radius),
    ]
    let perimeter = UIBezierPath()
    perimeter.move(to: CGPoint(x: centreLine.midX, y: centreLine.minY))
    for (index, centre) in arcCentres.enumerated() {
      let startAngle = CGFloat(index - 1) * .pi / 2
      // Also draws the straight side that leads up to the arc.
      perimeter.addArc(
        withCenter: centre, radius: radius, startAngle: startAngle,
        endAngle: startAngle + .pi / 2, clockwise: true)
    }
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

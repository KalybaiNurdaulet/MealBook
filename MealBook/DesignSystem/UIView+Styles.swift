import UIKit

extension UIView {
    /// White rounded card with a hairline border (design radius 16–28 pt).
    func applyCardStyle(cornerRadius: CGFloat = 20) {
        backgroundColor = .mbCard
        applyRoundedCorners(cornerRadius)
        layer.borderWidth = 1
        layer.borderColor = UIColor.mbDivider.cgColor
    }

    func applyRoundedCorners(_ radius: CGFloat, corners: CACornerMask? = nil) {
        layer.cornerRadius = radius
        layer.cornerCurve = .continuous
        if let corners {
            layer.maskedCorners = corners
        }
        clipsToBounds = true
    }
}

/// View that always draws itself as a circle (avatar and icon backgrounds).
/// A subclass because the radius depends on the final size, known only in `layoutSubviews`.
final class CircleView: UIView {
    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = min(bounds.width, bounds.height) / 2
    }
}

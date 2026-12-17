import UIKit

/// Capsule label with inner padding, used for tags ("Chicken", "Cooked"), star ratings
/// and the step number badge. A UILabel subclass because padding needs `drawText(in:)`.
final class ChipLabel: UILabel {
    enum Style {
        case green
        case accent
        case accentFilled
    }

    var insets = UIEdgeInsets(top: 5, left: 10, bottom: 5, right: 10) {
        didSet { invalidateIntrinsicContentSize() }
    }

    func applyStyle(_ style: Style) {
        switch style {
        case .green:
            textColor = .mbGreen
            backgroundColor = .mbChip
        case .accent:
            textColor = .mbAccent
            backgroundColor = .mbAccentSoft
        case .accentFilled:
            textColor = .white
            backgroundColor = .mbAccent
        }
        clipsToBounds = true
    }

    // MARK: - Layout

    override func drawText(in rect: CGRect) {
        super.drawText(in: rect.inset(by: insets))
    }

    override var intrinsicContentSize: CGSize {
        let size = super.intrinsicContentSize
        return CGSize(width: size.width + insets.left + insets.right, height: size.height + insets.top + insets.bottom)
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        layer.cornerRadius = min(bounds.height / 2, 16)
    }
}

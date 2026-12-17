import UIKit

/// Fonts built on text styles so they scale with Dynamic Type.
///
/// The design uses Inter; the font files aren't bundled, so the system font is used.
/// Switching to Inter only requires changing `font(_:weight:)`.
enum Typography {
    static func font(_ style: UIFont.TextStyle, weight: UIFont.Weight = .regular) -> UIFont {
        scaled(.systemFont(ofSize: defaultPointSize(style), weight: weight), style: style)
    }

    /// Same size as the text style but with fixed-width digits, so a ticking timer doesn't jiggle.
    static func monospacedDigits(_ style: UIFont.TextStyle, weight: UIFont.Weight = .semibold) -> UIFont {
        scaled(.monospacedDigitSystemFont(ofSize: defaultPointSize(style), weight: weight), style: style)
    }

    // MARK: - Private

    /// Point size of the text style at the default ("Large") text size setting.
    private static func defaultPointSize(_ style: UIFont.TextStyle) -> CGFloat {
        UIFontDescriptor.preferredFontDescriptor(
            withTextStyle: style,
            compatibleWith: UITraitCollection(preferredContentSizeCategory: .large)
        ).pointSize
    }

    private static func scaled(_ font: UIFont, style: UIFont.TextStyle) -> UIFont {
        UIFontMetrics(forTextStyle: style).scaledFont(for: font)
    }
}

extension UILabel {
    /// Applies a scalable font and keeps it updated when the text size setting changes.
    func applyFont(_ style: UIFont.TextStyle, weight: UIFont.Weight = .regular) {
        font = Typography.font(style, weight: weight)
        adjustsFontForContentSizeCategory = true
    }
}

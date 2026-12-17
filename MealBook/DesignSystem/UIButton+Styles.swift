import UIKit

/// Button looks from the design. Applied in code because UIButton.Configuration
/// styling isn't fully expressible in Storyboard; layout stays in Storyboard.
enum ButtonStyle {
    /// Filled orange: "Rate this recipe", "Next", "Save", "Try again".
    case primary
    /// Outlined: "Start cooking", "Back".
    case secondary
    /// Tinted background: "View cooked", "Add note".
    case soft(foreground: UIColor, background: UIColor)
    /// Text only: "Close", "Cancel".
    case text
}

extension UIButton {
    static let cornerRadius: CGFloat = 16

    /// Styles the button, keeping the title set in Storyboard unless a new one is given.
    func applyStyle(_ style: ButtonStyle, title: String? = nil, systemImage: String? = nil) {
        var config: UIButton.Configuration
        switch style {
        case .primary:
            config = .filled()
            config.baseBackgroundColor = .mbAccent
            config.baseForegroundColor = .white
        case .secondary:
            config = .plain()
            config.baseForegroundColor = .mbAccent
            config.background.backgroundColor = .mbCard
            config.background.strokeColor = .mbAccent
            config.background.strokeWidth = 1.5
        case .soft(let foreground, let background):
            config = .filled()
            config.baseBackgroundColor = background
            config.baseForegroundColor = foreground
        case .text:
            config = .plain()
            config.baseForegroundColor = .mbAccent
            config.contentInsets = .zero
        }

        config.title = title ?? configuration?.title ?? self.title(for: .normal)
        // A Storyboard title set via setTitle(_:for:) would override the configuration's title.
        setTitle(nil, for: .normal)
        config.image = systemImage.flatMap { UIImage(systemName: $0) }
        config.imagePadding = 8
        config.preferredSymbolConfigurationForImage = UIImage.SymbolConfiguration(textStyle: .body, scale: .medium)
        config.background.cornerRadius = Self.cornerRadius
        config.cornerStyle = .fixed
        config.titleLineBreakMode = .byWordWrapping
        config.titleTextAttributesTransformer = UIConfigurationTextAttributesTransformer { attributes in
            var updated = attributes
            updated.font = Typography.font(.body, weight: .semibold)
            return updated
        }
        configuration = config

        // Disabled buttons change shape colors too, so state isn't shown by opacity alone.
        configurationUpdateHandler = { button in
            guard case .secondary = style, var updated = button.configuration else { return }
            updated.background.strokeColor = button.isEnabled ? .mbAccent : .mbDivider
            updated.baseForegroundColor = button.isEnabled ? .mbAccent : .mbTextSecondary.withAlphaComponent(0.5)
            button.configuration = updated
        }
    }
}

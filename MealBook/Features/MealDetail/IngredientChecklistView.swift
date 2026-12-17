import UIKit

/// Ingredient list on the meal screen. Tapping a row crosses the ingredient out
/// ("I already have it"). Set as the custom class of a stack view in Storyboard;
/// rows are plain stack views, so no constraints are created in code.
final class IngredientChecklistView: UIStackView {

    /// Called when the user taps an ingredient row.
    var onToggle: ((Ingredient) -> Void)?

    private var ingredients: [Ingredient] = []

    // MARK: - Configuration

    func configure(ingredients: [Ingredient], checkedNames: Set<String>) {
        self.ingredients = ingredients
        arrangedSubviews.forEach { $0.removeFromSuperview() }
        for (index, ingredient) in ingredients.enumerated() {
            let row = makeRow(for: ingredient, isChecked: checkedNames.contains(ingredient.name))
            row.tag = index
            addArrangedSubview(row)
        }
        layer.cornerRadius = 20
        layer.cornerCurve = .continuous
        clipsToBounds = true
    }

    // MARK: - Actions

    @objc private func rowTapped(_ gesture: UITapGestureRecognizer) {
        guard let index = gesture.view?.tag, ingredients.indices.contains(index) else { return }
        onToggle?(ingredients[index])
    }

    // MARK: - Rows

    private func makeRow(for ingredient: Ingredient, isChecked: Bool) -> UIView {
        let checkImage = UIImageView(image: UIImage(systemName: isChecked ? "checkmark.circle.fill" : "circle"))
        checkImage.tintColor = isChecked ? .mbGreen : .mbTextSecondary
        checkImage.setContentHuggingPriority(.required, for: .horizontal)
        checkImage.preferredSymbolConfiguration = UIImage.SymbolConfiguration(textStyle: .body)

        let nameLabel = UILabel()
        let measureLabel = UILabel()
        // Font first: setting it after attributedText could drop the strikethrough.
        for label in [nameLabel, measureLabel] {
            label.applyFont(.body)
            label.numberOfLines = 0
        }
        nameLabel.attributedText = Self.text(ingredient.name, isChecked: isChecked, color: .mbTextPrimary)
        measureLabel.attributedText = Self.text(ingredient.measure, isChecked: isChecked, color: .mbTextSecondary)
        measureLabel.textAlignment = .right
        nameLabel.setContentHuggingPriority(.defaultLow, for: .horizontal)
        measureLabel.setContentHuggingPriority(.required, for: .horizontal)

        let row = UIStackView(arrangedSubviews: [checkImage, nameLabel, measureLabel])
        row.axis = .horizontal
        row.spacing = 12
        row.alignment = .center
        row.backgroundColor = .mbCard
        row.isLayoutMarginsRelativeArrangement = true
        row.directionalLayoutMargins = NSDirectionalEdgeInsets(top: 12, leading: 16, bottom: 12, trailing: 16)
        row.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(rowTapped(_:))))

        // State is read out and shown by icon + strikethrough, not by color alone.
        row.isAccessibilityElement = true
        row.accessibilityLabel = "\(ingredient.name), \(ingredient.measure)"
        row.accessibilityValue = isChecked ? String(localized: "Have it") : String(localized: "Needed")
        row.accessibilityHint = String(localized: "Double-tap to cross out or bring back")
        row.accessibilityTraits = isChecked ? [.button, .selected] : .button
        row.accessibilityIdentifier = "ingredient.\(ingredient.name)"
        return row
    }

    /// Strikethrough + dimmed text for crossed-out ingredients.
    private static func text(_ string: String, isChecked: Bool, color: UIColor) -> NSAttributedString {
        var attributes: [NSAttributedString.Key: Any] = [.foregroundColor: isChecked ? UIColor.mbTextSecondary : color]
        if isChecked {
            attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
        }
        return NSAttributedString(string: string, attributes: attributes)
    }

}

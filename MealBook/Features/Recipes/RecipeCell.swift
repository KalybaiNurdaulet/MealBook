import Kingfisher
import UIKit

/// Recipe card used by the Recipes list and by the Cooked / Favorites lists.
/// Layout lives in RecipeCell.xib; the note section is shown only in collections.
final class RecipeCell: UITableViewCell {
    static let reuseIdentifier = "RecipeCell"
    static let nib = UINib(nibName: "RecipeCell", bundle: nil)

    // MARK: - Outlets

    @IBOutlet private weak var cardView: UIView!
    @IBOutlet private weak var thumbnailImageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var metaLabel: UILabel!
    @IBOutlet private weak var ratingLabel: ChipLabel!
    @IBOutlet private weak var chevronImageView: UIImageView!
    @IBOutlet private weak var dividerView: UIView!
    @IBOutlet private weak var noteSection: UIStackView!
    @IBOutlet private weak var statusLabel: ChipLabel!
    @IBOutlet private weak var noteTitleLabel: UILabel!
    @IBOutlet private weak var noteLabel: UILabel!
    @IBOutlet private weak var addNoteButton: UIButton!

    /// Called when "Add note" / "Edit note" is tapped (collections only).
    var onAddNote: (() -> Void)?

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        cardView.applyCardStyle()
        thumbnailImageView.applyRoundedCorners(14)
        nameLabel.applyFont(.body, weight: .semibold)
        metaLabel.applyFont(.footnote)
        ratingLabel.applyFont(.caption2)
        ratingLabel.applyStyle(.accent)
        statusLabel.applyFont(.footnote, weight: .medium)
        statusLabel.applyStyle(.green)
        noteTitleLabel.applyFont(.footnote, weight: .semibold)
        noteLabel.applyFont(.body)
        addNoteButton.applyStyle(.soft(foreground: .mbAccent, background: .mbAccentSoft))
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        // Cancel the old download so a reused cell never shows the previous meal's photo.
        thumbnailImageView.kf.cancelDownloadTask()
        thumbnailImageView.image = nil
        onAddNote = nil
    }

    // MARK: - Configuration

    /// Catalog row: photo, name, "Area · Category" and the user's rating if any.
    func configure(with summary: MealSummary, rating: Int?) {
        configureRow(summary: summary, rating: rating, showsChevron: true)
        dividerView.isHidden = true
        noteSection.isHidden = true

        isAccessibilityElement = true
        accessibilityLabel = [summary.name, summary.metaText, rating.map(Review.accessibilityText(for:))]
            .compactMap { $0 }
            .joined(separator: ", ")
        accessibilityTraits = .button
        accessibilityIdentifier = "recipe.row.\(summary.id)"
    }

    /// Collection row: the catalog row plus the personal note section.
    func configure(with entry: RecipeUserData, kind: UserCollectionKind) {
        configureRow(summary: entry.summary, rating: kind == .cooked ? entry.rating : nil, showsChevron: true)
        dividerView.isHidden = false
        noteSection.isHidden = false
        isAccessibilityElement = false
        accessibilityIdentifier = "collections.recipe.\(entry.recipeID)"

        let hasNote = !entry.note.isEmpty
        switch kind {
        case .cooked:
            statusLabel.isHidden = false
            statusLabel.text = String(localized: "✓ Cooked")
            noteTitleLabel.text = String(localized: "My note")
            noteLabel.text = hasNote ? entry.note : String(localized: "No note yet.")
            addNoteButton.isHidden = true
        case .favorites:
            statusLabel.isHidden = true
            noteTitleLabel.text = String(localized: "Personal note")
            noteLabel.text = hasNote ? entry.note : String(localized: "No note yet. Save an idea for next time.")
            addNoteButton.isHidden = false
            addNoteButton.applyStyle(
                .soft(foreground: .mbAccent, background: .mbAccentSoft),
                title: hasNote ? String(localized: "Edit note") : String(localized: "Add note")
            )
            addNoteButton.accessibilityIdentifier = "collections.addNote.\(entry.recipeID)"
        }
        noteLabel.textColor = hasNote ? .mbTextPrimary : .mbTextSecondary
    }

    // MARK: - Actions

    @IBAction private func addNoteTapped(_ sender: UIButton) {
        onAddNote?()
    }

    // MARK: - Private

    private func configureRow(summary: MealSummary, rating: Int?, showsChevron: Bool) {
        nameLabel.text = summary.name
        metaLabel.text = summary.metaText
        metaLabel.isHidden = summary.metaText.isEmpty
        chevronImageView.isHidden = !showsChevron

        if let rating {
            ratingLabel.isHidden = false
            ratingLabel.text = Review.starsText(for: rating)
            ratingLabel.accessibilityLabel = Review.accessibilityText(for: rating)
        } else {
            ratingLabel.isHidden = true
        }

        thumbnailImageView.kf.setImage(with: summary.thumbnailURL, options: [.transition(.fade(0.2))])
    }
}

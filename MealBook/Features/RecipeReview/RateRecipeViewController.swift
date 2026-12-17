import UIKit

/// Receives the review the user saved on the rating sheet.
protocol RateRecipeViewControllerDelegate: AnyObject {
    func rateRecipeViewController(_ controller: RateRecipeViewController, didSave review: Review)
}

/// Sheet with 1–5 stars, an "I cooked it" switch and a note.
/// Sends the result back to the presenting screen through its delegate.
final class RateRecipeViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var cancelButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var headingLabel: UILabel!
    @IBOutlet private weak var recipeNameLabel: UILabel!
    @IBOutlet private var starButtons: [UIButton]!
    @IBOutlet private weak var detailsCardView: UIView!
    @IBOutlet private weak var cookedLabel: UILabel!
    @IBOutlet private weak var cookedSwitch: UISwitch!
    @IBOutlet private weak var noteTitleLabel: UILabel!
    @IBOutlet private weak var noteTextField: UITextField!
    @IBOutlet private weak var saveButton: UIButton!

    // MARK: - State

    weak var delegate: RateRecipeViewControllerDelegate?

    private var recipeName = ""
    private var initialReview = Review.empty
    /// 0 means "not rated".
    private var rating = 0 {
        didSet { starButtons.renderStarRating(rating) }
    }

    func configure(recipeName: String, initialReview: Review) {
        self.recipeName = recipeName
        self.initialReview = initialReview
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        sheetPresentationController?.prefersGrabberVisible = true
        setUpViews()
        rating = initialReview.rating ?? 0
        cookedSwitch.isOn = initialReview.isCooked
        noteTextField.text = initialReview.note
    }

    // MARK: - Actions

    @IBAction private func starTapped(_ sender: UIButton) {
        rating = sender.tag
    }

    @IBAction private func cancelTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func saveTapped(_ sender: UIButton) {
        let review = Review(rating: rating, isCooked: cookedSwitch.isOn, note: noteTextField.text ?? "")
        delegate?.rateRecipeViewController(self, didSave: review)
        dismiss(animated: true)
    }

    // MARK: - Rendering

    private func setUpViews() {
        cancelButton.applyStyle(.text)
        cancelButton.accessibilityIdentifier = "review.cancel"
        titleLabel.applyFont(.headline, weight: .semibold)
        headingLabel.applyFont(.title2, weight: .bold)
        recipeNameLabel.applyFont(.body)
        recipeNameLabel.text = recipeName
        detailsCardView.applyCardStyle()
        cookedLabel.applyFont(.body)
        cookedSwitch.accessibilityIdentifier = "review.cooked"
        noteTitleLabel.applyFont(.footnote, weight: .semibold)
        noteTextField.font = Typography.font(.body)
        noteTextField.adjustsFontForContentSizeCategory = true
        noteTextField.accessibilityLabel = String(localized: "Note")
        noteTextField.accessibilityIdentifier = "review.note"
        noteTextField.delegate = self
        saveButton.applyStyle(.primary)
        saveButton.accessibilityIdentifier = "review.save"
        starButtons.configureAsStarRating(identifierPrefix: "rating.star")
    }
}

// MARK: - UITextFieldDelegate

extension RateRecipeViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        textField.resignFirstResponder()
        return true
    }
}

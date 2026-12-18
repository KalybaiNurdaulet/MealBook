import UIKit

/// Receives the profile the user saved on the edit sheet.
protocol EditProfileViewControllerDelegate: AnyObject {
    func editProfileViewController(_ controller: EditProfileViewController, didSave profile: UserProfile)
}

/// Sheet for editing the name, about text and favorite category.
final class EditProfileViewController: UIViewController {

    // MARK: - Outlets

    @IBOutlet private weak var cancelButton: UIButton!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var cardView: UIView!
    @IBOutlet private weak var nameTitleLabel: UILabel!
    @IBOutlet private weak var nameTextField: UITextField!
    @IBOutlet private weak var nameErrorLabel: UILabel!
    @IBOutlet private weak var aboutTitleLabel: UILabel!
    @IBOutlet private weak var aboutTextField: UITextField!
    @IBOutlet private weak var favoriteTitleLabel: UILabel!
    @IBOutlet private weak var favoriteControl: UISegmentedControl!
    @IBOutlet private weak var favoriteHintLabel: UILabel!
    @IBOutlet private weak var saveButton: UIButton!

    // MARK: - State

    weak var delegate: EditProfileViewControllerDelegate?
    private var profile = UserProfile.default

    /// Segment 0 is "Any"; the rest follow `MealCategory.allCases`.
    private var selectedCategory: MealCategory? {
        let index = favoriteControl.selectedSegmentIndex - 1
        return MealCategory.allCases.indices.contains(index) ? MealCategory.allCases[index] : nil
    }

    func configure(profile: UserProfile) {
        self.profile = profile
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        sheetPresentationController?.prefersGrabberVisible = true
        setUpViews()
        nameTextField.text = profile.name
        aboutTextField.text = profile.about
        favoriteControl.selectedSegmentIndex = profile.favoriteCategory
            .flatMap { MealCategory.allCases.firstIndex(of: $0) }
            .map { $0 + 1 } ?? 0
        validate()
    }

    // MARK: - Actions

    @IBAction private func cancelTapped(_ sender: UIButton) {
        dismiss(animated: true)
    }

    @IBAction private func saveTapped(_ sender: UIButton) {
        let edited = UserProfile(
            name: nameTextField.text ?? "",
            about: aboutTextField.text ?? "",
            favoriteCategory: selectedCategory
        )
        guard UserProfile.isValidName(edited.name) else { return }
        delegate?.editProfileViewController(self, didSave: edited.cleaned)
        dismiss(animated: true)
    }

    @objc private func nameChanged(_ sender: UITextField) {
        validate()
    }

    // MARK: - Rendering

    private func setUpViews() {
        cancelButton.applyStyle(.text)
        cancelButton.accessibilityIdentifier = "editProfile.cancel"
        titleLabel.applyFont(.headline, weight: .semibold)
        titleLabel.accessibilityTraits = .header
        cardView.applyCardStyle()
        for label in [nameTitleLabel, aboutTitleLabel, favoriteTitleLabel] {
            label?.applyFont(.footnote, weight: .semibold)
        }
        nameErrorLabel.applyFont(.footnote)
        favoriteHintLabel.applyFont(.footnote)

        for field in [nameTextField, aboutTextField] {
            field?.font = Typography.font(.body)
            field?.adjustsFontForContentSizeCategory = true
            field?.delegate = self
            field?.clearButtonMode = .whileEditing
        }
        nameTextField.accessibilityLabel = String(localized: "Name")
        nameTextField.accessibilityIdentifier = "editProfile.name"
        nameTextField.addTarget(self, action: #selector(nameChanged(_:)), for: .editingChanged)
        aboutTextField.accessibilityLabel = String(localized: "About")
        aboutTextField.accessibilityIdentifier = "editProfile.about"

        favoriteControl.setTitle(String(localized: "Any"), forSegmentAt: 0)
        for (index, category) in MealCategory.allCases.enumerated() {
            favoriteControl.setTitle(category.title, forSegmentAt: index + 1)
        }
        favoriteControl.selectedSegmentTintColor = .mbCard
        favoriteControl.accessibilityIdentifier = "editProfile.favorite"

        saveButton.applyStyle(.text)
        saveButton.accessibilityIdentifier = "editProfile.save"
    }

    /// Save is disabled and an error is shown while the name is invalid.
    private func validate() {
        let isValid = UserProfile.isValidName(nameTextField.text ?? "")
        saveButton.isEnabled = isValid
        nameErrorLabel.isHidden = isValid
    }
}

// MARK: - UITextFieldDelegate

extension EditProfileViewController: UITextFieldDelegate {
    func textFieldShouldReturn(_ textField: UITextField) -> Bool {
        if textField == nameTextField {
            aboutTextField.becomeFirstResponder()
        } else {
            textField.resignFirstResponder()
        }
        return true
    }
}

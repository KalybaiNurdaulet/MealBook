import UIKit

/// Profile: editable name, about text and favorite category, plus counters
/// for cooked dishes and favorites.
final class ProfileViewController: UIViewController, DependencyInjectable {

    private enum Segue {
        static let showCooked = "showCooked"
        static let showFavorites = "showFavorites"
        static let editProfile = "editProfile"
    }

    // MARK: - Outlets

    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var profileCardView: UIView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var aboutLabel: UILabel!
    @IBOutlet private weak var favoriteLabel: ChipLabel!
    @IBOutlet private weak var editBarButton: UIBarButtonItem!
    @IBOutlet private weak var collectionsTitleLabel: UILabel!
    @IBOutlet private weak var cookedTileView: UIView!
    @IBOutlet private weak var cookedBadgeView: UIView!
    @IBOutlet private weak var cookedCountLabel: UILabel!
    @IBOutlet private weak var cookedCaptionLabel: UILabel!
    @IBOutlet private weak var viewCookedButton: UIButton!
    @IBOutlet private weak var favoritesTileView: UIView!
    @IBOutlet private weak var favoritesBadgeView: UIView!
    @IBOutlet private weak var favoritesCountLabel: UILabel!
    @IBOutlet private weak var favoritesCaptionLabel: UILabel!
    @IBOutlet private weak var viewFavoritesButton: UIButton!

    // MARK: - State

    var dependencies: AppDependencies?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        renderProfile()
        renderCounts()
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        passDependencies(dependencies, along: segue)
        if segue.identifier == Segue.editProfile, let edit = segue.destination as? EditProfileViewController {
            edit.configure(profile: dependencies?.profileStore.load() ?? .default)
            edit.delegate = self
            return
        }
        guard let collections = segue.destination as? CollectionsViewController else { return }
        switch segue.identifier {
        case Segue.showCooked: collections.kind = .cooked
        case Segue.showFavorites: collections.kind = .favorites
        default: break
        }
    }

    // MARK: - Rendering

    private func setUpViews() {
        title = String(localized: "Profile")
        subtitleLabel.applyFont(.footnote)
        profileCardView.applyCardStyle()
        nameLabel.applyFont(.title2, weight: .bold)
        nameLabel.accessibilityIdentifier = "profile.name"
        aboutLabel.applyFont(.body)
        aboutLabel.accessibilityIdentifier = "profile.about"
        favoriteLabel.applyFont(.footnote, weight: .medium)
        favoriteLabel.applyStyle(.green)
        favoriteLabel.accessibilityIdentifier = "profile.favorite"
        editBarButton.accessibilityIdentifier = "profile.edit"
        collectionsTitleLabel.applyFont(.headline, weight: .semibold)
        collectionsTitleLabel.accessibilityTraits = .header

        for tile in [cookedTileView, favoritesTileView] {
            tile?.applyCardStyle()
        }
        for badge in [cookedBadgeView, favoritesBadgeView] {
            badge?.applyRoundedCorners(14)
        }
        for label in [cookedCountLabel, favoritesCountLabel] {
            label?.applyFont(.title2, weight: .bold)
        }
        for label in [cookedCaptionLabel, favoritesCaptionLabel] {
            label?.applyFont(.footnote)
        }

        viewCookedButton.applyStyle(.soft(foreground: .mbGreen, background: .mbChip))
        viewCookedButton.accessibilityIdentifier = "profile.view.cooked"
        viewFavoritesButton.applyStyle(.primary)
        viewFavoritesButton.accessibilityIdentifier = "profile.view.favorites"
    }

    private func renderProfile() {
        let profile = dependencies?.profileStore.load() ?? .default
        nameLabel.text = profile.name
        aboutLabel.text = profile.about
        aboutLabel.isHidden = profile.about.isEmpty
        favoriteLabel.text = profile.favoriteCategory.map { String(localized: "Favorite: \($0.title)") }
        favoriteLabel.isHidden = profile.favoriteCategory == nil
    }

    private func renderCounts() {
        let entries = (try? dependencies?.store.allEntries()) ?? []
        cookedCountLabel.text = "\(UserCollections.count(.cooked, in: entries))"
        favoritesCountLabel.text = "\(UserCollections.count(.favorites, in: entries))"
        cookedBadgeView.accessibilityLabel = "\(cookedCountLabel.text ?? "0") \(cookedCaptionLabel.text ?? "")"
        favoritesBadgeView.accessibilityLabel = "\(favoritesCountLabel.text ?? "0") \(favoritesCaptionLabel.text ?? "")"
    }
}

// MARK: - EditProfileViewControllerDelegate

extension ProfileViewController: EditProfileViewControllerDelegate {
    func editProfileViewController(_ controller: EditProfileViewController, didSave profile: UserProfile) {
        do {
            try dependencies?.profileStore.save(profile)
            renderProfile()
        } catch {
            showSaveErrorAlert()
        }
    }
}

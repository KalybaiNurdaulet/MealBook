import Kingfisher
import UIKit

/// Full meal: photo, tags, time and difficulty, ingredient checklist with shopping list,
/// instructions, favorite toggle, cooking mode, rating and "You may also like".
final class MealDetailViewController: UIViewController, DependencyInjectable {

    private enum Segue {
        static let startCooking = "startCooking"
        static let rateRecipe = "rateRecipe"
    }

    // MARK: - Outlets

    @IBOutlet private weak var heroImageView: UIImageView!
    @IBOutlet private weak var sheetView: UIView!
    @IBOutlet private weak var titleLabel: UILabel!
    @IBOutlet private weak var categoryChip: ChipLabel!
    @IBOutlet private weak var areaChip: ChipLabel!
    @IBOutlet private weak var ratingChip: ChipLabel!
    @IBOutlet private weak var cookedChip: ChipLabel!
    @IBOutlet private weak var timeChip: ChipLabel!
    @IBOutlet private weak var difficultyChip: ChipLabel!
    @IBOutlet private weak var loadingIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIStackView!
    @IBOutlet private weak var errorLabel: UILabel!
    @IBOutlet private weak var retryButton: UIButton!
    @IBOutlet private weak var detailsView: UIStackView!
    @IBOutlet private weak var ingredientsTitleLabel: UILabel!
    @IBOutlet private weak var ingredientsHintLabel: UILabel!
    @IBOutlet private weak var ingredientsStackView: IngredientChecklistView!
    @IBOutlet private weak var addToCartButton: UIButton!
    @IBOutlet private weak var instructionsTitleLabel: UILabel!
    @IBOutlet private weak var instructionsLabel: UILabel!
    @IBOutlet private weak var startCookingButton: UIButton!
    @IBOutlet private weak var rateButton: UIButton!
    @IBOutlet private weak var recommendationsView: UIStackView!
    @IBOutlet private weak var recommendationsTitleLabel: UILabel!
    @IBOutlet private weak var recommendationsCollectionView: UICollectionView!
    @IBOutlet private weak var favoriteButton: UIBarButtonItem!

    // MARK: - State

    var dependencies: AppDependencies?
    /// Passed forward from a list; enough to show the header while the full meal loads.
    var summary: MealSummary?

    private var state: ViewState<Meal> = .loading {
        didSet { renderState() }
    }
    /// Readable by the delegate extensions in MealDetailViewController+Delegates.swift.
    private(set) var review = Review.empty
    private var isFavorite = false
    /// Ingredients the user crossed out ("I have it").
    private var checkedNames: Set<String> = []
    private var loadTask: Task<Void, Never>?
    private let recommendations = RecommendationsDataSource()

    private var loadedMeal: Meal? {
        if case .loaded(let meal) = state { meal } else { nil }
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        renderHeader()
        loadUserData()
        renderState()
        loadMeal()
    }

    // MARK: - Actions

    @IBAction private func favoriteTapped(_ sender: UIBarButtonItem) {
        guard let summary = loadedMeal?.summary ?? summary, let store = dependencies?.store else { return }
        do {
            isFavorite = try store.toggleFavorite(for: summary)
            renderFavorite()
        } catch {
            showSaveErrorAlert()
        }
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadMeal()
    }

    @IBAction private func addToCartTapped(_ sender: UIButton) {
        updateShoppingList { list, meal in try list.addMissing(meal.ingredients, of: meal.summary) }
    }

    private func toggleIngredient(_ ingredient: Ingredient) {
        updateShoppingList { list, meal in try list.toggleChecked(ingredient, of: meal.summary) }
    }

    /// Runs a change on the shopping list for the loaded meal, then refreshes the checklist.
    private func updateShoppingList(_ change: (ShoppingListStore, Meal) throws -> Void) {
        guard let meal = loadedMeal, let shoppingList = dependencies?.shoppingList else { return }
        do {
            try change(shoppingList, meal)
            renderIngredients()
        } catch {
            showSaveErrorAlert()
        }
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        switch segue.identifier {
        case Segue.startCooking:
            guard let cooking = segue.destination as? CookingViewController, let meal = loadedMeal else { return }
            // Each presentation creates a new session that starts at step 1.
            cooking.configure(mealName: meal.name, steps: meal.steps, currentRating: review.rating)
            cooking.delegate = self
        case Segue.rateRecipe:
            guard let rate = segue.destination as? RateRecipeViewController else { return }
            rate.configure(recipeName: loadedMeal?.name ?? summary?.name ?? "", initialReview: review)
            rate.delegate = self
        default:
            break
        }
    }

    // MARK: - Loading

    private func loadMeal() {
        guard let id = summary?.id, let service = dependencies?.mealService else { return }
        loadTask?.cancel()
        state = .loading
        loadTask = Task { [weak self] in
            do {
                let meal = try await service.fetchMeal(id: id)
                guard !Task.isCancelled else { return }
                self?.state = .loaded(meal)
                await self?.loadRecommendations(for: meal.summary, service: service)
            } catch {
                guard !Task.isCancelled else { return }
                self?.state = .failure(error)
            }
        }
    }

    private func loadRecommendations(for meal: MealSummary, service: MealService) async {
        guard let dependencies else { return }
        let taste = TasteProfile(
            entries: (try? dependencies.store.allEntries()) ?? [],
            favoriteCategory: dependencies.profileStore.load().favoriteCategory
        )
        let items = await RecommendationLoader(service: service).recommendations(for: meal, taste: taste)
        recommendations.update(items, in: recommendationsCollectionView)
        recommendationsView.isHidden = items.isEmpty
    }

    /// Pushes another meal screen. Created from the storyboard ID because a segue
    /// from a scene to itself isn't supported by Interface Builder's compiler.
    private func openRecommendation(_ meal: MealSummary) {
        guard let detail = storyboard?.instantiateViewController(withIdentifier: "MealDetail") as? MealDetailViewController
        else { return }
        detail.dependencies = dependencies
        detail.summary = meal
        navigationController?.pushViewController(detail, animated: true)
    }

    private func loadUserData() {
        guard let id = summary?.id, let dependencies else { return }
        review = (try? dependencies.store.review(for: id)) ?? .empty
        isFavorite = (try? dependencies.store.isFavorite(id)) ?? false
        checkedNames = (try? dependencies.shoppingList.checkedNames(for: id)) ?? []
        renderFavorite()
        renderReview()
    }

    // MARK: - Rendering

    private func setUpViews() {
        useTransparentNavigationBarAtTop()
        favoriteButton.accessibilityIdentifier = "detail.favorite"

        sheetView.applyRoundedCorners(28, corners: [.layerMinXMinYCorner, .layerMaxXMinYCorner])
        titleLabel.applyFont(.title2, weight: .bold)
        titleLabel.accessibilityTraits = .header
        for heading in [ingredientsTitleLabel, instructionsTitleLabel, recommendationsTitleLabel] {
            heading?.applyFont(.headline, weight: .semibold)
            heading?.accessibilityTraits = .header
        }
        ingredientsHintLabel.applyFont(.footnote)
        instructionsLabel.applyFont(.body)
        errorLabel.applyFont(.body)

        let chips: [(ChipLabel?, ChipLabel.Style, String)] = [
            (categoryChip, .green, "detail.category"), (areaChip, .green, "detail.area"),
            (cookedChip, .green, "detail.cookedChip"), (ratingChip, .accent, "detail.ratingChip"),
            (timeChip, .accent, "detail.time"), (difficultyChip, .accent, "detail.difficulty"),
        ]
        for (chip, style, identifier) in chips {
            chip?.applyFont(.footnote, weight: .medium)
            chip?.applyStyle(style)
            chip?.accessibilityIdentifier = identifier
        }

        ingredientsStackView.onToggle = { [weak self] in self?.toggleIngredient($0) }
        addToCartButton.accessibilityIdentifier = "detail.addToCart"
        startCookingButton.applyStyle(.secondary, systemImage: "flame")
        startCookingButton.accessibilityIdentifier = "detail.startCooking"
        rateButton.applyStyle(.primary, systemImage: "star.fill")
        rateButton.accessibilityIdentifier = "detail.rate"
        retryButton.applyStyle(.primary)

        recommendationsCollectionView.dataSource = recommendations
        recommendationsCollectionView.delegate = recommendations
        recommendations.onSelect = { [weak self] meal in self?.openRecommendation(meal) }
        recommendationsView.isHidden = true
    }

    /// Header fields available both from the list summary and from the full meal.
    private func renderHeader() {
        let header = loadedMeal?.summary ?? summary
        titleLabel.text = header?.name
        setChip(categoryChip, text: header?.category)
        setChip(areaChip, text: header?.area)
        heroImageView.kf.setImage(with: header?.thumbnailURL, options: [.transition(.fade(0.2))])
    }

    private func renderState() {
        loadingIndicator.isHidden = true
        errorView.isHidden = true
        detailsView.isHidden = true
        switch state {
        case .loading:
            loadingIndicator.isHidden = false
            loadingIndicator.startAnimating()
            setChip(timeChip, text: nil)
            setChip(difficultyChip, text: nil)
        case .loaded(let meal):
            loadingIndicator.stopAnimating()
            detailsView.isHidden = false
            renderHeader()
            renderEstimate(meal.estimate)
            renderIngredients()
            instructionsLabel.text = meal.instructions
        case .failed(let message):
            loadingIndicator.stopAnimating()
            errorView.isHidden = false
            errorLabel.text = message
        }
    }

    /// Time and difficulty are estimates (see `MealEstimate`); text, not color, carries the meaning.
    private func renderEstimate(_ estimate: MealEstimate) {
        setChip(timeChip, text: "⏱ " + estimate.timeText,
                accessibilityLabel: String(localized: "Estimated time \(estimate.timeText)"))
        setChip(difficultyChip, text: estimate.difficulty.title,
                accessibilityLabel: String(localized: "Difficulty: \(estimate.difficulty.title)"))
    }

    private func renderIngredients() {
        guard let meal = loadedMeal else { return }
        checkedNames = (try? dependencies?.shoppingList.checkedNames(for: meal.id)) ?? checkedNames
        ingredientsStackView.configure(ingredients: meal.ingredients, checkedNames: checkedNames)

        let cart = CartButtonState(
            missing: meal.ingredients.filter { !checkedNames.contains($0.name) }.count,
            inCart: (try? dependencies?.shoppingList.cartCount(for: meal.id)) ?? 0
        )
        addToCartButton.applyStyle(.soft(foreground: .mbGreen, background: .mbChip), title: cart.title, systemImage: "cart")
        addToCartButton.isEnabled = cart.isEnabled
    }

    private func renderFavorite() {
        favoriteButton.image = UIImage(systemName: isFavorite ? "heart.fill" : "heart")
        favoriteButton.accessibilityLabel = isFavorite
            ? String(localized: "Remove from favorites")
            : String(localized: "Save to favorites")
    }

    private func renderReview() {
        setChip(ratingChip, text: review.rating.map(Review.starsText(for:)),
                accessibilityLabel: review.rating.map(Review.accessibilityText(for:)))
        setChip(cookedChip, text: review.isCooked ? String(localized: "✓ Cooked") : nil)
    }

    /// Shows a chip with the text, or hides it when there is no text.
    private func setChip(_ chip: ChipLabel, text: String?, accessibilityLabel: String? = nil) {
        chip.text = text
        chip.accessibilityLabel = accessibilityLabel ?? text
        chip.isHidden = (text ?? "").isEmpty
    }

    // MARK: - Saving

    /// Persists a review coming back from the rating sheet or from cooking mode.
    /// Internal (not private) because the delegate extensions live in another file.
    func save(_ newReview: Review) {
        guard let summary = loadedMeal?.summary ?? summary, let store = dependencies?.store else { return }
        do {
            try store.saveReview(newReview, for: summary)
            review = newReview
            renderReview()
        } catch {
            showSaveErrorAlert()
        }
    }
}

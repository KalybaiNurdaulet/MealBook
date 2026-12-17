import UIKit

/// Catalog screen: category picker and a list of meals from TheMealDB,
/// with visible loading and error states.
final class RecipesViewController: UIViewController, DependencyInjectable {

    private enum Segue {
        static let showMealDetail = "showMealDetail"
    }

    // MARK: - Outlets

    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var categoryControl: UISegmentedControl!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var loadingView: UIStackView!
    @IBOutlet private weak var loadingLabel: UILabel!
    @IBOutlet private weak var activityIndicator: UIActivityIndicatorView!
    @IBOutlet private weak var errorView: UIStackView!
    @IBOutlet private weak var errorTitleLabel: UILabel!
    @IBOutlet private weak var errorMessageLabel: UILabel!
    @IBOutlet private weak var retryButton: UIButton!
    @IBOutlet private weak var profileBarButton: UIBarButtonItem!
    @IBOutlet private weak var cartBarButton: UIBarButtonItem!

    // MARK: - State

    var dependencies: AppDependencies?

    private var state: ViewState<[MealSummary]> = .loading {
        didSet { render() }
    }
    /// The user's ratings by meal ID, shown as stars in the rows.
    private var ratings: [String: Int] = [:]
    private var loadTask: Task<Void, Never>?

    private var meals: [MealSummary] {
        if case .loaded(let meals) = state { meals } else { [] }
    }

    private var selectedCategory: MealCategory {
        let categories = MealCategory.allCases
        let index = categoryControl.selectedSegmentIndex
        return categories.indices.contains(index) ? categories[index] : .chicken
    }

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
        loadMeals()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        // Ratings may have changed on the detail screen.
        ratings = (try? dependencies?.store.ratingsByRecipeID()) ?? [:]
        tableView.reloadData()
    }

    // MARK: - Actions

    @IBAction private func categoryChanged(_ sender: UISegmentedControl) {
        loadMeals()
    }

    @IBAction private func retryTapped(_ sender: UIButton) {
        loadMeals()
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        passDependencies(dependencies, along: segue)
        if segue.identifier == Segue.showMealDetail,
           let detail = segue.destination as? MealDetailViewController,
           let summary = sender as? MealSummary {
            detail.summary = summary
        }
    }

    // MARK: - Loading

    private func loadMeals() {
        guard let service = dependencies?.mealService else { return }
        loadTask?.cancel()
        let category = selectedCategory
        state = .loading

        // The Task inherits the main actor from the view controller,
        // so `state` (and the UI) is always updated on the main thread.
        loadTask = Task { [weak self] in
            do {
                let meals = try await service.fetchMeals(in: category)
                guard !Task.isCancelled else { return }
                self?.state = .loaded(meals)
            } catch {
                guard !Task.isCancelled else { return }
                self?.state = .failure(error)
            }
        }
    }

    // MARK: - Rendering

    private func setUpViews() {
        title = String(localized: "Recipes")
        profileBarButton.accessibilityLabel = String(localized: "Profile")
        profileBarButton.accessibilityIdentifier = "recipes.profile"
        cartBarButton.accessibilityLabel = String(localized: "Shopping list")
        cartBarButton.accessibilityIdentifier = "recipes.cart"

        subtitleLabel.applyFont(.footnote)
        loadingLabel.applyFont(.body)
        errorTitleLabel.applyFont(.headline, weight: .semibold)
        errorMessageLabel.applyFont(.body)
        retryButton.applyStyle(.primary)
        retryButton.accessibilityIdentifier = "recipes.retry"

        for (index, category) in MealCategory.allCases.enumerated() {
            categoryControl.setTitle(category.title, forSegmentAt: index)
        }
        categoryControl.selectedSegmentTintColor = .mbCard
        categoryControl.setTitleTextAttributes([.foregroundColor: UIColor.mbGreen, .font: Typography.font(.footnote, weight: .semibold)], for: .selected)
        categoryControl.setTitleTextAttributes([.foregroundColor: UIColor.mbTextSecondary, .font: Typography.font(.footnote)], for: .normal)

        tableView.register(RecipeCell.nib, forCellReuseIdentifier: RecipeCell.reuseIdentifier)
    }

    private func render() {
        switch state {
        case .loading:
            loadingView.isHidden = false
            activityIndicator.startAnimating()
            errorView.isHidden = true
            tableView.isHidden = true
        case .loaded:
            loadingView.isHidden = true
            activityIndicator.stopAnimating()
            errorView.isHidden = true
            tableView.isHidden = false
            tableView.reloadData()
        case .failed(let message):
            loadingView.isHidden = true
            activityIndicator.stopAnimating()
            errorView.isHidden = false
            errorMessageLabel.text = message
            tableView.isHidden = true
        }
    }
}

// MARK: - UITableViewDataSource

extension RecipesViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        meals.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        // Force cast is safe: the identifier is registered with RecipeCell in setUpViews().
        let cell = tableView.dequeueReusableCell(withIdentifier: RecipeCell.reuseIdentifier, for: indexPath) as! RecipeCell
        let meal = meals[indexPath.row]
        cell.configure(with: meal, rating: ratings[meal.id])
        return cell
    }
}

// MARK: - UITableViewDelegate

extension RecipesViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        performSegue(withIdentifier: Segue.showMealDetail, sender: meals[indexPath.row])
    }
}

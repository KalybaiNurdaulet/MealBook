import UIKit

/// "Cooked dishes" and "Favorites" lists, switched with a segmented control.
final class CollectionsViewController: UIViewController, DependencyInjectable {

    private enum Segue {
        static let showMealDetail = "showMealDetail"
        static let editNote = "editNote"
    }

    // MARK: - Outlets

    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var kindControl: UISegmentedControl!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var emptyLabel: UILabel!

    // MARK: - State

    var dependencies: AppDependencies?
    /// Passed forward from Profile.
    var kind: UserCollectionKind = .cooked

    private var entries: [RecipeUserData] = []
    /// The meal whose note is being edited on the rating sheet.
    private var editingSummary: MealSummary?

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reloadEntries()
    }

    // MARK: - Actions

    @IBAction private func kindChanged(_ sender: UISegmentedControl) {
        let kinds = UserCollectionKind.allCases
        guard kinds.indices.contains(sender.selectedSegmentIndex) else { return }
        kind = kinds[sender.selectedSegmentIndex]
        reloadEntries()
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        passDependencies(dependencies, along: segue)
        guard let summary = sender as? MealSummary else { return }
        switch segue.identifier {
        case Segue.showMealDetail:
            (segue.destination as? MealDetailViewController)?.summary = summary
        case Segue.editNote:
            guard let rate = segue.destination as? RateRecipeViewController else { return }
            editingSummary = summary
            let review = (try? dependencies?.store.review(for: summary.id)) ?? .empty
            rate.configure(recipeName: summary.name, initialReview: review)
            rate.delegate = self
        default:
            break
        }
    }

    // MARK: - Data

    private func reloadEntries() {
        let all = (try? dependencies?.store.allEntries()) ?? []
        entries = UserCollections.entries(kind, from: all)
        render()
    }

    // MARK: - Rendering

    private func setUpViews() {
        subtitleLabel.applyFont(.footnote)
        emptyLabel.applyFont(.body)
        for (index, kind) in UserCollectionKind.allCases.enumerated() {
            kindControl.setTitle(kind == .cooked ? String(localized: "Cooked") : String(localized: "Favorites"), forSegmentAt: index)
        }
        kindControl.selectedSegmentIndex = UserCollectionKind.allCases.firstIndex(of: kind) ?? 0
        kindControl.selectedSegmentTintColor = .mbCard
        tableView.register(RecipeCell.nib, forCellReuseIdentifier: RecipeCell.reuseIdentifier)
    }

    private func render() {
        title = kind.title
        subtitleLabel.text = kind.subtitle
        emptyLabel.text = kind.emptyMessage
        emptyLabel.isHidden = !entries.isEmpty
        tableView.reloadData()
    }
}

// MARK: - UITableViewDataSource

extension CollectionsViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        entries.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        // Force cast is safe: the identifier is registered with RecipeCell in setUpViews().
        let cell = tableView.dequeueReusableCell(withIdentifier: RecipeCell.reuseIdentifier, for: indexPath) as! RecipeCell
        let entry = entries[indexPath.row]
        cell.configure(with: entry, kind: kind)
        let summary = entry.summary
        cell.onAddNote = { [weak self] in
            self?.performSegue(withIdentifier: Segue.editNote, sender: summary)
        }
        return cell
    }
}

// MARK: - UITableViewDelegate

extension CollectionsViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        performSegue(withIdentifier: Segue.showMealDetail, sender: entries[indexPath.row].summary)
    }
}

// MARK: - RateRecipeViewControllerDelegate

extension CollectionsViewController: RateRecipeViewControllerDelegate {
    func rateRecipeViewController(_ controller: RateRecipeViewController, didSave review: Review) {
        guard let summary = editingSummary, let store = dependencies?.store else { return }
        do {
            try store.saveReview(review, for: summary)
            reloadEntries()
        } catch {
            showSaveErrorAlert()
        }
        editingSummary = nil
    }
}

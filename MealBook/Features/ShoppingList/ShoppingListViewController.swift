import UIKit

/// Ingredients to buy, grouped by dish. Tap to cross out (bought), swipe left to remove,
/// swipe right to open the recipe.
final class ShoppingListViewController: UIViewController, DependencyInjectable {

    private enum Segue {
        static let showMealDetail = "showMealDetail"
    }

    private static let cellIdentifier = "ShoppingItemCell"

    // MARK: - Outlets

    @IBOutlet private weak var subtitleLabel: UILabel!
    @IBOutlet private weak var tableView: UITableView!
    @IBOutlet private weak var emptyLabel: UILabel!
    @IBOutlet private weak var clearBarButton: UIBarButtonItem!

    // MARK: - State

    var dependencies: AppDependencies?
    private var sections: [ShoppingListSection] = []

    // MARK: - Lifecycle

    override func viewDidLoad() {
        super.viewDidLoad()
        setUpViews()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        reload()
    }

    // MARK: - Actions

    @IBAction private func clearBoughtTapped(_ sender: UIBarButtonItem) {
        perform { try $0.clearBought() }
    }

    // MARK: - Navigation

    override func prepare(for segue: UIStoryboardSegue, sender: Any?) {
        passDependencies(dependencies, along: segue)
        if segue.identifier == Segue.showMealDetail {
            (segue.destination as? MealDetailViewController)?.summary = sender as? MealSummary
        }
    }

    // MARK: - Data

    private func reload() {
        sections = ShoppingListSection.make(from: (try? dependencies?.shoppingList.cartItems()) ?? [])
        render()
    }

    /// Runs a change on the shopping list and reloads, or shows an error.
    private func perform(_ change: (ShoppingListStore) throws -> Void) {
        guard let shoppingList = dependencies?.shoppingList else { return }
        do {
            try change(shoppingList)
            reload()
        } catch {
            showSaveErrorAlert()
        }
    }

    private func item(at indexPath: IndexPath) -> IngredientItem {
        sections[indexPath.section].items[indexPath.row]
    }

    // MARK: - Rendering

    private func setUpViews() {
        title = String(localized: "Shopping list")
        subtitleLabel.applyFont(.footnote)
        emptyLabel.applyFont(.body)
        clearBarButton.title = String(localized: "Clear bought")
        clearBarButton.accessibilityIdentifier = "shopping.clear"
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: Self.cellIdentifier)
        tableView.backgroundColor = .clear
    }

    private func render() {
        emptyLabel.isHidden = !sections.isEmpty
        clearBarButton.isEnabled = sections.contains { $0.items.contains(where: \.isChecked) }
        tableView.reloadData()
    }
}

// MARK: - UITableViewDataSource

extension ShoppingListViewController: UITableViewDataSource {
    func numberOfSections(in tableView: UITableView) -> Int {
        sections.count
    }

    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        sections[section].items.count
    }

    func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? {
        sections[section].recipeName
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: Self.cellIdentifier, for: indexPath)
        let item = item(at: indexPath)

        var content = UIListContentConfiguration.subtitleCell()
        // Bought items: strikethrough + dimmed + checkmark icon, so state isn't shown by color alone.
        var attributes: [NSAttributedString.Key: Any] = [
            .font: Typography.font(.body),
            .foregroundColor: item.isChecked ? UIColor.mbTextSecondary : UIColor.mbTextPrimary,
        ]
        if item.isChecked {
            attributes[.strikethroughStyle] = NSUnderlineStyle.single.rawValue
        }
        content.attributedText = NSAttributedString(string: item.name, attributes: attributes)
        content.secondaryText = item.measure
        content.secondaryTextProperties.color = .mbTextSecondary
        content.image = UIImage(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
        content.imageProperties.tintColor = item.isChecked ? .mbGreen : .mbTextSecondary
        cell.contentConfiguration = content

        cell.accessibilityValue = item.isChecked ? String(localized: "Bought") : String(localized: "To buy")
        cell.accessibilityTraits = item.isChecked ? [.button, .selected] : .button
        cell.accessibilityIdentifier = "shopping.item.\(item.name)"
        return cell
    }
}

// MARK: - UITableViewDelegate

extension ShoppingListViewController: UITableViewDelegate {
    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        let item = item(at: indexPath)
        perform { try $0.toggleBought(item) }
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let item = item(at: indexPath)
        let remove = UIContextualAction(style: .destructive, title: String(localized: "Remove")) { [weak self] _, _, done in
            self?.perform { try $0.removeFromCart(item) }
            done(true)
        }
        return UISwipeActionsConfiguration(actions: [remove])
    }

    func tableView(
        _ tableView: UITableView,
        leadingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let item = item(at: indexPath)
        let summary = MealSummary(id: item.recipeID, name: item.recipeName, area: nil, category: nil, thumbnailURL: nil)
        let open = UIContextualAction(style: .normal, title: String(localized: "Recipe")) { [weak self] _, _, done in
            self?.performSegue(withIdentifier: Segue.showMealDetail, sender: summary)
            done(true)
        }
        open.backgroundColor = .mbGreen
        return UISwipeActionsConfiguration(actions: [open])
    }
}

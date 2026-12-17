import Kingfisher
import UIKit

/// Card in the "You may also like" collection view. Layout lives in Main.storyboard.
final class RecommendationCell: UICollectionViewCell {
    static let reuseIdentifier = "RecommendationCell"

    // MARK: - Outlets

    @IBOutlet private weak var imageView: UIImageView!
    @IBOutlet private weak var nameLabel: UILabel!
    @IBOutlet private weak var reasonLabel: UILabel!

    // MARK: - Lifecycle

    override func awakeFromNib() {
        super.awakeFromNib()
        imageView.applyRoundedCorners(14)
        nameLabel.applyFont(.subheadline, weight: .semibold)
        reasonLabel.applyFont(.caption1)
        isAccessibilityElement = true
        accessibilityTraits = .button
    }

    override func prepareForReuse() {
        super.prepareForReuse()
        // Cancel the old download so a reused cell never shows the previous meal's photo.
        imageView.kf.cancelDownloadTask()
        imageView.image = nil
    }

    // MARK: - Configuration

    func configure(with recommendation: Recommendation) {
        nameLabel.text = recommendation.meal.name
        reasonLabel.text = recommendation.reason.text
        imageView.kf.setImage(with: recommendation.meal.thumbnailURL, options: [.transition(.fade(0.2))])
        accessibilityLabel = "\(recommendation.meal.name), \(recommendation.reason.text)"
        accessibilityIdentifier = "recommendation.\(recommendation.meal.id)"
    }
}

/// Data source and delegate for the recommendations collection view.
/// A separate class keeps MealDetailViewController small; it is a class because
/// UIKit data sources must be NSObject subclasses.
final class RecommendationsDataSource: NSObject {
    private(set) var items: [Recommendation] = []
    /// Called when the user taps a recommended meal.
    var onSelect: ((MealSummary) -> Void)?

    func update(_ items: [Recommendation], in collectionView: UICollectionView) {
        self.items = items
        collectionView.reloadData()
    }
}

// MARK: - UICollectionViewDataSource

extension RecommendationsDataSource: UICollectionViewDataSource {
    func collectionView(_ collectionView: UICollectionView, numberOfItemsInSection section: Int) -> Int {
        items.count
    }

    func collectionView(_ collectionView: UICollectionView, cellForItemAt indexPath: IndexPath) -> UICollectionViewCell {
        // Force cast is safe: the prototype cell in Main.storyboard has this class and identifier.
        let cell = collectionView.dequeueReusableCell(
            withReuseIdentifier: RecommendationCell.reuseIdentifier, for: indexPath
        ) as! RecommendationCell
        cell.configure(with: items[indexPath.item])
        return cell
    }
}

// MARK: - UICollectionViewDelegate

extension RecommendationsDataSource: UICollectionViewDelegate {
    func collectionView(_ collectionView: UICollectionView, didSelectItemAt indexPath: IndexPath) {
        onSelect?(items[indexPath.item].meal)
    }
}

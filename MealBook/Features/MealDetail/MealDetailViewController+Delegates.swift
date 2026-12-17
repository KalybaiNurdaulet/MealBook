import UIKit

// MARK: - RateRecipeViewControllerDelegate

extension MealDetailViewController: RateRecipeViewControllerDelegate {
    func rateRecipeViewController(_ controller: RateRecipeViewController, didSave review: Review) {
        save(review)
    }
}

// MARK: - CookingViewControllerDelegate

extension MealDetailViewController: CookingViewControllerDelegate {
    /// Done on the last step adds the dish to "Cooked dishes" with the chosen rating.
    func cookingViewController(_ controller: CookingViewController, didFinishWithRating rating: Int?) {
        save(review.finishedCooking(rating: rating))
    }
}

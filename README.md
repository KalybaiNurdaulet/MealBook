# MealBook

Recipe browser for iPhone: pick a category, open a meal, see how long and how hard it is, check off the ingredients you have, send the rest to a shopping list, cook step by step with timers, rate it, and get recommendations.

**Team:** Kalybay Nurdaulet, Arystanbekov Artur

## API

[TheMealDB](https://www.themealdb.com/api.php), a free public recipe API.

| Endpoint | Used for |
| --- | --- |
| `filter.php?c=<Category>` | Recipes list (Chicken / Beef / Seafood / Dessert) |
| `lookup.php?i=<id>` | Meal detail: ingredients, instructions, photo |

The `1` in `https://www.themealdb.com/api/json/v1/1/` is TheMealDB's documented public test key for development and education. It is not a private secret, so there are no API keys in the code.

## Screenshots

| Recipes | Loading | Error |
| --- | --- | --- |
| ![Recipes](docs/screenshots/01_recipes.png) | ![Loading](docs/screenshots/02_loading.png) | ![Error](docs/screenshots/09_error.png) |

| Meal detail | Detail after Done | Rate recipe (sheet) |
| --- | --- | --- |
| ![Detail](docs/screenshots/03_detail.png) | ![Rated](docs/screenshots/03c_detail_rated.png) | ![Rate](docs/screenshots/04_rate.png) |

| Cooking: step 1 | Cooking: step 2 | Cooking: last step (rate + Done) |
| --- | --- | --- |
| ![Step 1](docs/screenshots/05_cooking_step1.png) | ![Step 2](docs/screenshots/05b_cooking_step2.png) | ![Last step](docs/screenshots/05c_cooking_last.png) |

| Profile | Edit profile | Cooked dishes | Favorites |
| --- | --- | --- | --- |
| ![Profile](docs/screenshots/06_profile.png) | ![Edit profile](docs/screenshots/14_edit_profile.png) | ![Cooked](docs/screenshots/07_cooked.png) | ![Favorites](docs/screenshots/08_favorites.png) |

| Time, difficulty, ingredient checklist | Add missing to shopping list | You may also like | Step timer | Shopping list |
| --- | --- | --- | --- | --- |
| ![Checklist](docs/screenshots/03_detail.png) | ![Add to list](docs/screenshots/10_detail_ingredients.png) | ![Recommendations](docs/screenshots/11_detail_recommendations.png) | ![Timer](docs/screenshots/12_cooking_timer.png) | ![Shopping list](docs/screenshots/13_shopping_list.png) |

## Swift packages

| Package | Why |
| --- | --- |
| [Kingfisher](https://github.com/onevcat/Kingfisher) 8.x | Downloads and caches meal photos in table cells. `prepareForReuse` cancels the old download, so a reused cell never shows another meal's photo. Writing this by hand (cache + cancellation + reuse) would be much more code. |

Added through SPM; `MealBook.xcodeproj/project.xcworkspace/xcshareddata/swiftpm/Package.resolved` is committed.

## Screens and flow

```
UINavigationController
└─ Recipes (UITableView, custom cell)
   ├─ push → Meal detail ──── present (full screen) → Cooking mode (step timers) ─ delegate (Done + rating) → back
   │     │              ├─── present (page sheet)  → Rate recipe ─ delegate → back to detail
   │     │              └─── "You may also like" (UICollectionView) → push another Meal detail
   ├─ push → Shopping list ─ swipe → push Meal detail
   └─ push → Profile ─ present (page sheet) → Edit profile ─ delegate → back to profile
             └─ push → Cooked dishes / Favorites ─ push → Meal detail
                                                 └─ present (sheet) → Rate recipe (Add / Edit note)
```

- **Data forward:** `prepare(for:sender:)` passes `MealSummary`, collection kind, steps and `AppDependencies`.
- **Data back:** custom delegate protocols `CookingViewControllerDelegate` (Done + rating from the last step), `RateRecipeViewControllerDelegate` (saved `Review`) and `EditProfileViewControllerDelegate` (saved `UserProfile`); closures: `RecipeCell.onAddNote`, `IngredientChecklistView.onToggle`, `RecommendationsDataSource.onSelect`.
- **Cooking mode:** one `CookingViewController` is reused for every step. `CookingSession` (a struct) holds the step logic: Back is disabled on step 1, Next never skips a step, and Done replaces Next on the last step.
- **Finishing a dish:** the last step shows "How was it?" with 1–5 stars, pre-selected with the user's existing rating. **Done** marks the dish as cooked, saves the chosen rating and returns to the recipe, so the dish appears in Cooked dishes immediately (`Review.finishedCooking(rating:)`). Rating is optional: Done without stars still marks the dish cooked and keeps any earlier rating. **Close** (from any step) leaves without marking it cooked. The rating sheet can still change the rating, the cooked mark and the note later.
- **Step timer:** a step whose text mentions a time ("bake for 25 minutes", "20 to 25 mins", "1 hour") shows a timer with Start / Pause / Resume and Reset. Timers keep running when the user moves to another step (one timer per step). When time is up the phone gives haptic feedback, the card says "Time's up!", and VoiceOver announces it. `CountdownTimer` is a pure struct that stores the end date, so it stays accurate even if the screen skips a tick. Steps without a time have no timer.
- **Time and difficulty:** shown on the meal screen as "⏱ ~55 min" and "Medium" (see the assumptions below for how they are estimated).
- **Ingredient checklist:** on the meal screen every ingredient can be tapped to cross it out ("I have it"; checkmark + strikethrough). **Add N missing to shopping list** adds only the ingredients that are not crossed out.
- **Shopping list** (cart icon on Recipes): ingredients grouped by dish. Tap to mark as bought (crossed out), swipe left to remove, swipe right to open the recipe, **Clear bought** removes the bought ones. One `IngredientItem` row backs both the checklist and the list, so buying something also crosses it out on the recipe.
- **Edit profile** (Edit on Profile): name (required, up to 40 characters; Save is disabled with a message otherwise), About, favorite category. Sent back with a delegate and stored in UserDefaults.
- **Recommendations** ("You may also like" at the bottom of the meal screen, a horizontal UICollectionView): meals from the same category (and the favorite category from the profile), ranked by `RecommendationEngine`: +3 for a cuisine you favorited or rated 4–5 stars, +2 for the same cuisine as the open meal, +1 for your favorite category. Already cooked meals and the open meal are skipped. Each card shows why it was suggested ("You like Japanese food", "Also Japanese", ...).
- **Persistence:** favorites, ratings, notes, the cooked mark, ingredient checks and the shopping list are stored with SwiftData; the profile is stored in UserDefaults. Everything survives relaunch.

## Project structure

```
MealBook/
  App/            AppDelegate, SceneDelegate, AppDependencies (DI + launch arguments), Info.plist
  Features/
    Recipes/      RecipesViewController, RecipeCell (+ .xib)
    MealDetail/   MealDetailViewController (+ Delegates extension), IngredientChecklistView,
                  RecommendationCell + RecommendationsDataSource, CartButtonState
    CookingMode/  CookingSession, CountdownTimer (logic), CookingViewController
    RecipeReview/ RateRecipeViewController + delegate protocol
    Profile/      ProfileViewController, EditProfileViewController + delegate, CollectionsViewController, UserCollections
    ShoppingList/ ShoppingListViewController
    Shared/       ViewState (loading / loaded / failed)
  Domain/         Meal, MealSummary, Ingredient, CookingStep, Review, CookingStepsParser,
                  CookingDuration, MealEstimate (+ Difficulty), UserProfile, RecommendationEngine
  Data/
    Networking/   HTTPClient (URLSession), MealDBEndpoint, DTOs with CodingKeys, APIError
    MealService   protocol + TheMealDBService + BundledMealService (+ FailFirstLoadMealService for tests)
    CuratedStepsCatalog, RecipeUserData (@Model), UserRecipeStore,
    IngredientItem (@Model), ShoppingListStore (+ ShoppingListSection), ProfileStore, RecommendationLoader
  DesignSystem/   Typography (Dynamic Type), button styles, card styles, ChipLabel, CircleView
  Resources/      Assets (palette colors, icon), Base.lproj/Main + LaunchScreen storyboards,
                  Localizable.xcstrings, Main.xcstrings, curated_steps.json, Fixtures/ (saved API responses)
MealBookTests/    Swift Testing unit tests
MealBookUITests/  XCUITest end-to-end flows
```

## Topic coverage

| Topic | Where |
| --- | --- |
| Storyboard, outlets (all `private`), actions | `Main.storyboard`, every view controller |
| Standard components | UILabel, UIButton, UIImageView, UITextField, UISwitch, UISegmentedControl, UIActivityIndicatorView, UIProgressView, UIStackView, UIScrollView, UITableView, UICollectionView |
| Auto Layout, UIStackView | Storyboard and `RecipeCell.xib` only; no `NSLayoutConstraint` in code (ingredient rows are plain stack views) |
| Table and collection views, custom cells | `RecipeCell` (xib, used by Recipes and Collections), `RecommendationCell` (collection view prototype); the shopping list uses `UIListContentConfiguration`. All cells cancel image downloads on reuse. |
| Navigation | push (show segues; recommended meals pushed from code via the `MealDetail` storyboard ID), modals: full-screen cooking, page-sheet rating and edit profile |
| Delegate / closure | `CookingViewControllerDelegate`, `RateRecipeViewControllerDelegate`, `EditProfileViewControllerDelegate`; closures in cells and data sources; functions that take a closure: `updateShoppingList(_:)`, `ShoppingListViewController.perform(_:)` |
| Networking | `HTTPClient` (URLSession), `Codable` DTOs with `CodingKeys` and dynamic keys for `strIngredient1…20` |
| Main thread | View controllers are `@MainActor` (UIKit); `Task {}` started from them updates the UI on the main thread |
| Protocol with 2+ types | `MealService`: `TheMealDBService`, `BundledMealService`, `FailFirstLoadMealService` |
| Extensions for conformances | `extension …: UITableViewDataSource`, `UITableViewDelegate`, `RateRecipeViewControllerDelegate`, `CookingViewControllerDelegate`, `UITextFieldDelegate` |
| No duplicated logic | Star buttons: one `[UIButton]` extension (`UIButton+StarRating.swift`) used by cooking mode and the rating sheet; saving a review: one `save(_:)` in Meal detail used by both delegates; UI test helpers in one `XCUIApplication` extension |
| Enums | `ViewState`, `MealCategory`, `UserCollectionKind`, `APIError`, `ButtonStyle`, `MealDBEndpoint`, `Difficulty`, `CountdownTimer.State`, `Recommendation.Reason` |
| Structs vs classes | Models, stores and services are structs. Classes: view controllers, cells and `IngredientChecklistView` (UIKit subclassing), `RecommendationsDataSource` (UIKit data sources must be NSObject), `RecipeUserData` and `IngredientItem` (SwiftData models need identity), `FailFirstLoadMealService` (shared mutable flag) |

## Run

1. Open `MealBook.xcodeproj` in Xcode (Xcode 26 or later; the project was built with Xcode 27).
2. Wait for SPM to resolve Kingfisher.
3. Select the **MealBook** scheme and an iPhone simulator, then press **Run**. iOS 17+ is required; the app needs internet access for TheMealDB.

## Tests

Run with **Product ▸ Test** (⌘U), or:

```sh
xcodebuild test -project MealBook.xcodeproj -scheme MealBook \
  -destination 'platform=iOS Simulator,name=iPhone 17'
```

- **Unit tests** (`MealBookTests`, Swift Testing): `CookingSession` navigation boundaries and progress (including recipes with 1 step, 0 steps and no durations), DTO decoding / `CodingKeys` / ingredients, the instructions parser, endpoints, the SwiftData store (including reopening the store from disk) and `Review` rules, including `finishedCooking(rating:)`; time parsing (`CookingDuration`), time/difficulty estimates, `CountdownTimer` (start / pause / resume / finish / reset with injected dates), profile validation and storage, recommendation ranking, the ingredient checklist + shopping list store and `CartButtonState`.
- **UI tests** (`MealBookUITests`): list → detail → full-screen cooking through all 5 steps → Done → back on the recipe; Close from a middle step and restart at step 1; stars only on the last step, Done with 4 stars → "Cooked" + rating on the detail and the dish in Cooked dishes, Close does not mark it cooked; favorite + rating + note + cooked mark survive an app relaunch; error state + Try again; step timer counts down and keeps running between steps; time and difficulty on the meal screen; cross out an ingredient → add the rest to the shopping list → buy → clear; edit profile (empty name can't be saved) and it survives a relaunch; "You may also like" opens another meal.

UI tests launch the app with `-ui-testing`, so meals come from saved TheMealDB responses in `Resources/Fixtures` and the tests don't depend on the network. `-ui-testing-reset` clears saved user data; `-ui-testing-fail-first-load` makes the first request fail.

## Assumptions and decisions

- **UIKit + Storyboard:** the course requires it, and the Figma captions name UIKit controllers (`RecipesViewController`, `RateViewController … delegate`).
- **Cooking steps:** TheMealDB has only one `strInstructions` text and no steps or durations. Steps are made by splitting that text into lines (or sentences); times stay inside the step text. For the demo recipe **Teriyaki Chicken Casserole** the app uses the five steps from the design (`curated_steps.json`), including step 2: "Pour the sauce over the chicken and bake for 25 minutes until cooked through."
- **Time and difficulty are estimates.** TheMealDB has no such fields. Time = times written in the steps + preparation (2 min per ingredient, at least 10) + 3 min for each step without a written time, rounded up to 5 minutes. Difficulty = ingredients + 2 × steps: up to 18 Easy, up to 30 Medium, more Hard. Teriyaki Chicken Casserole: 25 + 18 + 12 = ~55 min, Medium.
- **Timers** exist only for steps that mention a time; they are not saved when cooking mode is closed, and there are no background notifications (that would need notification permission).
- **Recommendations** come from the open meal's category plus the favorite category from the profile (one API request each) and are re-ranked on the device; there is no server-side personalisation.
- **Meal detail** shows the full instructions from the API ("showing the full item"); the design's short summary isn't available from the API.
- **Profile:** local only (no accounts); the default name "Alex Morgan" comes from the design and can be edited.
- **Font:** Inter is not bundled, so the system font is used (with Dynamic Type via text styles). Switching fonts only requires changing `Typography.font(_:weight:)`.
- **Light appearance only:** the design defines a single light palette.
- **Portrait iPhone only.**
- **Strings:** user-facing strings from code are in `Localizable.xcstrings`, and Storyboard strings in `Main.xcstrings` (English only for now).
- **Loading screenshot:** TheMealDB responds in a fraction of a second, so the loading screenshot was taken by briefly pausing the app in the debugger. The app has no artificial delay.

## Out of scope for the MVP

- Search, pagination, offline caching of meal details.
- Background timer notifications; profile photo.
- Ratings from other users (stars are the user's own rating only).
- iPad and landscape layouts, dark mode.
- Translations into other languages.

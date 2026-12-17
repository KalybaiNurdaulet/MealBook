import UIKit

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {

    var window: UIWindow?

    /// Created once per scene and passed forward to every screen.
    private var dependencies: AppDependencies?

    // MARK: - UIWindowSceneDelegate

    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        // The window and the root navigation controller come from Main.storyboard.
        guard scene is UIWindowScene else { return }

        let dependencies = AppDependencies.make()
        self.dependencies = dependencies

        guard
            let navigationController = window?.rootViewController as? UINavigationController,
            let rootScreen = navigationController.viewControllers.first as? DependencyInjectable
        else { return }
        rootScreen.dependencies = dependencies
    }
}

import UIKit

class MainTabBarController: UITabBarController {

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
        setupTabBar()
    }

    private func setupTabBar() {
        let homeVC = UINavigationController(rootViewController: HomeViewController())
        homeVC.navigationBar.prefersLargeTitles = false
        homeVC.tabBarItem = UITabBarItem(
            title: "Início",
            image: UIImage(named: "home"),
            selectedImage: UIImage(named: "home")
        )
        
        let favoritesVC = UINavigationController(rootViewController: FavoritesViewController())
        favoritesVC.navigationBar.prefersLargeTitles = false
        let starIcon = UIImage(systemName: "star.fill")
        favoritesVC.tabBarItem = UITabBarItem(
            title: "Minha Lista",
            image: starIcon,
            selectedImage: starIcon
        )

        viewControllers = [homeVC, favoritesVC]

        let tabBarAppearance = UITabBarAppearance()
        tabBarAppearance.configureWithOpaqueBackground()
        tabBarAppearance.backgroundEffect = nil
        tabBarAppearance.backgroundColor = .black

        let itemAppearance = UITabBarItemAppearance()
        itemAppearance.normal.iconColor = .lightGray
        itemAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.lightGray]
        itemAppearance.selected.iconColor = .white
        itemAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.white]
        tabBarAppearance.stackedLayoutAppearance = itemAppearance
        tabBarAppearance.inlineLayoutAppearance = itemAppearance
        tabBarAppearance.compactInlineLayoutAppearance = itemAppearance

        tabBar.isTranslucent = false
        tabBar.standardAppearance = tabBarAppearance
        tabBar.scrollEdgeAppearance = tabBarAppearance
        tabBar.tintColor = .white
        tabBar.unselectedItemTintColor = .lightGray

        let navBarAppearance = UINavigationBarAppearance()
        navBarAppearance.configureWithOpaqueBackground()
        navBarAppearance.backgroundColor = .black
        navBarAppearance.titleTextAttributes = [.foregroundColor: UIColor.white]
        navBarAppearance.largeTitleTextAttributes = [.foregroundColor: UIColor.white]

        viewControllers?.forEach { vc in
            let nav = vc as? UINavigationController
            nav?.navigationBar.standardAppearance = navBarAppearance
            nav?.navigationBar.scrollEdgeAppearance = navBarAppearance
            nav?.navigationBar.tintColor = .white
            nav?.navigationBar.prefersLargeTitles = false
        }
    }
}


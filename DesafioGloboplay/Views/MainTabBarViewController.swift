import UIKit

class MainTabBarController: UITabBarController {
    
    override func viewDidLoad() {
        super.viewDidLoad()
        setupTabBar()
    }
    
    private func setupTabBar() {
        let homeVC = UINavigationController(rootViewController: HomeViewController())
        homeVC.tabBarItem = UITabBarItem(
            title: "Início",
            image: UIImage(named: "home"),
            selectedImage: UIImage(named: "home")
        )
        
        let favoritesVC = UINavigationController(rootViewController: FavoritesViewController())
        let symbolConfig = UIImage.SymbolConfiguration(pointSize: 12)
        let starIcon = UIImage(systemName: "star.fill", withConfiguration: symbolConfig)
        
        favoritesVC.tabBarItem = UITabBarItem(
            title: "Minha Lista",
            image: starIcon,
            selectedImage: starIcon
        )
        
        viewControllers = [homeVC, favoritesVC]
        
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = .black
        
        appearance.stackedLayoutAppearance.selected.iconColor = .white
        appearance.stackedLayoutAppearance.selected.titleTextAttributes = [.foregroundColor: UIColor.white]
        
        appearance.stackedLayoutAppearance.normal.iconColor = .lightGray
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [.foregroundColor: UIColor.lightGray]
        
        appearance.stackedItemPositioning = .centered
        
        tabBar.standardAppearance = appearance
        tabBar.scrollEdgeAppearance = appearance
    }
}


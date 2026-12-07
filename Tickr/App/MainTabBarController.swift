import UIKit

final class MainTabBarController: UITabBarController {
    override func viewDidLoad() {
        super.viewDidLoad()

        let watchlist = WatchlistRouter.createModule()
        let watchlistNav = UINavigationController(rootViewController: watchlist)
        watchlistNav.tabBarItem = UITabBarItem(
            title: "Watchlist",
            image: UIImage(systemName: "list.bullet"),
            selectedImage: UIImage(systemName: "list.bullet")
        )

        let portfolio = PortfolioRouter.createModule()
        let portfolioNav = UINavigationController(rootViewController: portfolio)
        portfolioNav.tabBarItem = UITabBarItem(
            title: "Portfolio",
            image: UIImage(systemName: "chart.pie"),
            selectedImage: UIImage(systemName: "chart.pie.fill")
        )

        let settings = SettingsRouter.createModule()
        let settingsNav = UINavigationController(rootViewController: settings)
        settingsNav.tabBarItem = UITabBarItem(
            title: "Settings",
            image: UIImage(systemName: "gearshape"),
            selectedImage: UIImage(systemName: "gearshape.fill")
        )

        viewControllers = [watchlistNav, portfolioNav, settingsNav]
    }
}

import UIKit

final class WatchlistRouter: WatchlistRouterProtocol {
    private weak var viewController: UIViewController?

    static func createModule() -> UIViewController {
        let view = WatchlistViewController()
        let presenter = WatchlistPresenter()
        let interactor = WatchlistInteractor()
        let router = WatchlistRouter()

        view.presenter = presenter
        presenter.view = view
        presenter.interactor = interactor
        presenter.router = router
        interactor.presenter = presenter
        router.viewController = view

        return view
    }

    func openAddSymbols(from view: WatchlistViewProtocol?) {
        let search = SearchRouter.createModule()
        let host = (view as? UIViewController) ?? viewController
        host?.navigationController?.pushViewController(search, animated: true)
    }
}

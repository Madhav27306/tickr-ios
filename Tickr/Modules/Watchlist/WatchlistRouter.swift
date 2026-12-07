import UIKit

final class WatchlistRouter: WatchlistRouterProtocol {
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

        return view
    }
}

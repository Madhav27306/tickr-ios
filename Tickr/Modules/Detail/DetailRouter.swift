import UIKit

final class DetailRouter: DetailRouterProtocol {
    private weak var viewController: UIViewController?

    static func createModule(symbol: DirectorySymbol) -> UIViewController {
        let view = DetailViewController()
        let presenter = DetailPresenter()
        let interactor = DetailInteractor(symbol: symbol)
        let router = DetailRouter()

        view.presenter = presenter
        presenter.view = view
        presenter.interactor = interactor
        presenter.router = router
        interactor.presenter = presenter
        router.viewController = view

        return view
    }
}

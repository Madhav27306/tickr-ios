import UIKit

final class SearchRouter: SearchRouterProtocol {
    private weak var viewController: UIViewController?

    static func createModule() -> UIViewController {
        let view = SearchViewController()
        let presenter = SearchPresenter()
        let interactor = SearchInteractor()
        let router = SearchRouter()

        view.presenter = presenter
        presenter.view = view
        presenter.interactor = interactor
        presenter.router = router
        interactor.presenter = presenter
        router.viewController = view

        return view
    }

    func openDetail(for symbol: DirectorySymbol, from view: SearchViewProtocol?) {
        let detail = DetailRouter.createModule(symbol: symbol)
        let host = (view as? UIViewController) ?? viewController
        host?.navigationController?.pushViewController(detail, animated: true)
    }
}

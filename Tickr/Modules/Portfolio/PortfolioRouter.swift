import UIKit

final class PortfolioRouter: PortfolioRouterProtocol {
    static func createModule() -> UIViewController {
        let view = PortfolioViewController()
        let presenter = PortfolioPresenter()
        let interactor = PortfolioInteractor()
        let router = PortfolioRouter()

        view.presenter = presenter
        presenter.view = view
        presenter.interactor = interactor
        presenter.router = router
        interactor.presenter = presenter

        return view
    }
}

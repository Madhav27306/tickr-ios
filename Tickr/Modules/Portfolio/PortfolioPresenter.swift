import Foundation

final class PortfolioPresenter: PortfolioPresenterProtocol, PortfolioInteractorOutputProtocol {
    weak var view: PortfolioViewProtocol?
    var interactor: PortfolioInteractorProtocol?
    var router: PortfolioRouterProtocol?

    func viewDidLoad() {}
}

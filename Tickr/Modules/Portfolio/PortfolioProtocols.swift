import UIKit

protocol PortfolioViewProtocol: AnyObject {
    var presenter: PortfolioPresenterProtocol? { get set }
}

protocol PortfolioPresenterProtocol: AnyObject {
    var view: PortfolioViewProtocol? { get set }
    var interactor: PortfolioInteractorProtocol? { get set }
    var router: PortfolioRouterProtocol? { get set }

    func viewDidLoad()
}

protocol PortfolioInteractorProtocol: AnyObject {
    var presenter: PortfolioInteractorOutputProtocol? { get set }
}

protocol PortfolioInteractorOutputProtocol: AnyObject {}

protocol PortfolioRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

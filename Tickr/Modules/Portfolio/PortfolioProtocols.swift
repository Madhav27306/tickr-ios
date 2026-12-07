import UIKit
import RxSwift
import RxCocoa

protocol PortfolioViewProtocol: AnyObject {
    var presenter: PortfolioPresenterProtocol? { get set }
    func bind(snapshot: Driver<PortfolioSnapshotViewModel>)
}

protocol PortfolioPresenterProtocol: AnyObject {
    var view: PortfolioViewProtocol? { get set }
    var interactor: PortfolioInteractorProtocol? { get set }
    var router: PortfolioRouterProtocol? { get set }

    var snapshot: Driver<PortfolioSnapshotViewModel> { get }

    func viewDidLoad()
    func viewWillAppear()
}

protocol PortfolioInteractorProtocol: AnyObject {
    var presenter: PortfolioInteractorOutputProtocol? { get set }

    func start()
    func refresh()
    func stop()
}

protocol PortfolioInteractorOutputProtocol: AnyObject {
    func didUpdate(cash: Double, positions: [PaperPosition])
    func didReceiveQuote(_ quote: Quote)
    func didFail(_ error: Error)
}

protocol PortfolioRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

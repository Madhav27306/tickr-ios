import UIKit
import RxSwift
import RxCocoa

protocol WatchlistViewProtocol: AnyObject {
    var presenter: WatchlistPresenterProtocol? { get set }
    func bind(rows: Driver<[WatchlistRowViewModel]>)
    func bind(isEmpty: Driver<Bool>)
    func endRefreshing()
}

protocol WatchlistPresenterProtocol: AnyObject {
    var view: WatchlistViewProtocol? { get set }
    var interactor: WatchlistInteractorProtocol? { get set }
    var router: WatchlistRouterProtocol? { get set }

    var rows: Driver<[WatchlistRowViewModel]> { get }
    var isEmpty: Driver<Bool> { get }

    func viewDidLoad()
    func viewWillAppear()
    func didPullToRefresh()
    func didSwipeToDelete(symbol: String)
    func didTapAddSymbols()
}

protocol WatchlistInteractorProtocol: AnyObject {
    var presenter: WatchlistInteractorOutputProtocol? { get set }

    func start()
    func refresh()
    func deleteSymbol(_ symbol: String)
    func stop()
}

protocol WatchlistInteractorOutputProtocol: AnyObject {
    func didUpdateSymbols(_ symbols: [StockSymbol])
    func didReceiveQuote(_ quote: Quote)
    func didFail(_ error: Error)
}

protocol WatchlistRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
    func openAddSymbols(from view: WatchlistViewProtocol?)
}

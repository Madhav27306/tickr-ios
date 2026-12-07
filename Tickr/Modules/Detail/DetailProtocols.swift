import UIKit
import RxSwift
import RxCocoa

protocol DetailViewProtocol: AnyObject {
    var presenter: DetailPresenterProtocol? { get set }
    func bind(viewModel: Driver<DetailViewModel?>)
}

protocol DetailPresenterProtocol: AnyObject {
    var view: DetailViewProtocol? { get set }
    var interactor: DetailInteractorProtocol? { get set }
    var router: DetailRouterProtocol? { get set }

    var viewModel: Driver<DetailViewModel?> { get }

    func viewDidLoad()
    func didTapWatchlistToggle()
}

protocol DetailInteractorProtocol: AnyObject {
    var presenter: DetailInteractorOutputProtocol? { get set }

    func start()
    func toggleWatchlist()
    func stop()
}

protocol DetailInteractorOutputProtocol: AnyObject {
    func didLoad(symbol: DirectorySymbol, isWatched: Bool, history: [PricePoint], stats: SymbolStats)
    func didReceiveQuote(_ quote: Quote)
    func didUpdateWatchlistState(isWatched: Bool)
    func didFail(_ error: Error)
}

protocol DetailRouterProtocol: AnyObject {
    static func createModule(symbol: DirectorySymbol) -> UIViewController
}

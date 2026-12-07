import Foundation

final class WatchlistPresenter: WatchlistPresenterProtocol, WatchlistInteractorOutputProtocol {
    weak var view: WatchlistViewProtocol?
    var interactor: WatchlistInteractorProtocol?
    var router: WatchlistRouterProtocol?

    func viewDidLoad() {}
}

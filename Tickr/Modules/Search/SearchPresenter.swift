import Foundation

final class SearchPresenter: SearchPresenterProtocol, SearchInteractorOutputProtocol {
    weak var view: SearchViewProtocol?
    var interactor: SearchInteractorProtocol?
    var router: SearchRouterProtocol?

    func viewDidLoad() {}
}

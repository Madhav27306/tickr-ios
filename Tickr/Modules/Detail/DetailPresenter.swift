import Foundation

final class DetailPresenter: DetailPresenterProtocol, DetailInteractorOutputProtocol {
    weak var view: DetailViewProtocol?
    var interactor: DetailInteractorProtocol?
    var router: DetailRouterProtocol?

    func viewDidLoad() {}
}

import Foundation
import RxSwift
import RxCocoa
import RxRelay

final class SearchPresenter: SearchPresenterProtocol, SearchInteractorOutputProtocol {
    weak var view: SearchViewProtocol?
    var interactor: SearchInteractorProtocol?
    var router: SearchRouterProtocol?

    private let resultsRelay = BehaviorRelay<[DirectorySymbol]>(value: [])
    private let disposeBag = DisposeBag()

    var results: Driver<[DirectorySymbol]> {
        resultsRelay.asDriver()
    }

    func viewDidLoad() {
        view?.bind(results: results)
        resultsRelay.accept(interactor?.search(query: "") ?? [])
    }

    func bindSearchText(_ text: Observable<String>) {
        text
            .debounce(.milliseconds(300), scheduler: MainScheduler.instance)
            .distinctUntilChanged()
            .map { [weak self] query in
                self?.interactor?.search(query: query) ?? []
            }
            .bind(to: resultsRelay)
            .disposed(by: disposeBag)
    }

    func didSelectSymbol(_ symbol: DirectorySymbol) {
        router?.openDetail(for: symbol, from: view)
    }
}

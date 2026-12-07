import UIKit
import RxSwift
import RxCocoa

protocol SearchViewProtocol: AnyObject {
    var presenter: SearchPresenterProtocol? { get set }
    func bind(results: Driver<[DirectorySymbol]>)
}

protocol SearchPresenterProtocol: AnyObject {
    var view: SearchViewProtocol? { get set }
    var interactor: SearchInteractorProtocol? { get set }
    var router: SearchRouterProtocol? { get set }

    var results: Driver<[DirectorySymbol]> { get }

    func viewDidLoad()
    func bindSearchText(_ text: Observable<String>)
    func didSelectSymbol(_ symbol: DirectorySymbol)
}

protocol SearchInteractorProtocol: AnyObject {
    var presenter: SearchInteractorOutputProtocol? { get set }
    func search(query: String) -> [DirectorySymbol]
}

protocol SearchInteractorOutputProtocol: AnyObject {}

protocol SearchRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
    func openDetail(for symbol: DirectorySymbol, from view: SearchViewProtocol?)
}

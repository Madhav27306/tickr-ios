import UIKit

protocol WatchlistViewProtocol: AnyObject {
    var presenter: WatchlistPresenterProtocol? { get set }
}

protocol WatchlistPresenterProtocol: AnyObject {
    var view: WatchlistViewProtocol? { get set }
    var interactor: WatchlistInteractorProtocol? { get set }
    var router: WatchlistRouterProtocol? { get set }

    func viewDidLoad()
}

protocol WatchlistInteractorProtocol: AnyObject {
    var presenter: WatchlistInteractorOutputProtocol? { get set }
}

protocol WatchlistInteractorOutputProtocol: AnyObject {}

protocol WatchlistRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

import UIKit

protocol SearchViewProtocol: AnyObject {
    var presenter: SearchPresenterProtocol? { get set }
}

protocol SearchPresenterProtocol: AnyObject {
    var view: SearchViewProtocol? { get set }
    var interactor: SearchInteractorProtocol? { get set }
    var router: SearchRouterProtocol? { get set }

    func viewDidLoad()
}

protocol SearchInteractorProtocol: AnyObject {
    var presenter: SearchInteractorOutputProtocol? { get set }
}

protocol SearchInteractorOutputProtocol: AnyObject {}

protocol SearchRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

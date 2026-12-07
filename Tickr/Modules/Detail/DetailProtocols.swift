import UIKit

protocol DetailViewProtocol: AnyObject {
    var presenter: DetailPresenterProtocol? { get set }
}

protocol DetailPresenterProtocol: AnyObject {
    var view: DetailViewProtocol? { get set }
    var interactor: DetailInteractorProtocol? { get set }
    var router: DetailRouterProtocol? { get set }

    func viewDidLoad()
}

protocol DetailInteractorProtocol: AnyObject {
    var presenter: DetailInteractorOutputProtocol? { get set }
}

protocol DetailInteractorOutputProtocol: AnyObject {}

protocol DetailRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

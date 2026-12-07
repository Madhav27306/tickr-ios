import UIKit

protocol SettingsViewProtocol: AnyObject {
    var presenter: SettingsPresenterProtocol? { get set }
}

protocol SettingsPresenterProtocol: AnyObject {
    var view: SettingsViewProtocol? { get set }
    var interactor: SettingsInteractorProtocol? { get set }
    var router: SettingsRouterProtocol? { get set }

    func viewDidLoad()
}

protocol SettingsInteractorProtocol: AnyObject {
    var presenter: SettingsInteractorOutputProtocol? { get set }
}

protocol SettingsInteractorOutputProtocol: AnyObject {}

protocol SettingsRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

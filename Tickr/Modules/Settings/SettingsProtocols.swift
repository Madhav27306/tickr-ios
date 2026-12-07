import UIKit

protocol SettingsViewProtocol: AnyObject {
    var presenter: SettingsPresenterProtocol? { get set }
    func render(mode: MarketDataMode)
}

protocol SettingsPresenterProtocol: AnyObject {
    var view: SettingsViewProtocol? { get set }
    var interactor: SettingsInteractorProtocol? { get set }
    var router: SettingsRouterProtocol? { get set }

    func viewDidLoad()
    func didSelectMode(_ mode: MarketDataMode)
}

protocol SettingsInteractorProtocol: AnyObject {
    var presenter: SettingsInteractorOutputProtocol? { get set }
    func currentMode() -> MarketDataMode
    func setMode(_ mode: MarketDataMode)
}

protocol SettingsInteractorOutputProtocol: AnyObject {
    func didUpdateMode(_ mode: MarketDataMode)
}

protocol SettingsRouterProtocol: AnyObject {
    static func createModule() -> UIViewController
}

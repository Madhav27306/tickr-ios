import Foundation

final class SettingsPresenter: SettingsPresenterProtocol, SettingsInteractorOutputProtocol {
    weak var view: SettingsViewProtocol?
    var interactor: SettingsInteractorProtocol?
    var router: SettingsRouterProtocol?

    func viewDidLoad() {}
}

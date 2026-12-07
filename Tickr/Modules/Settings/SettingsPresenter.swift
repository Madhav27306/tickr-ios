import Foundation

final class SettingsPresenter: SettingsPresenterProtocol, SettingsInteractorOutputProtocol {
    weak var view: SettingsViewProtocol?
    var interactor: SettingsInteractorProtocol?
    var router: SettingsRouterProtocol?

    func viewDidLoad() {
        let mode = interactor?.currentMode() ?? .mock
        view?.render(mode: mode)
    }

    func didSelectMode(_ mode: MarketDataMode) {
        interactor?.setMode(mode)
    }

    func didUpdateMode(_ mode: MarketDataMode) {
        view?.render(mode: mode)
    }
}

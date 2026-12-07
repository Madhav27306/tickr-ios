import Foundation

final class SettingsInteractor: SettingsInteractorProtocol {
    weak var presenter: SettingsInteractorOutputProtocol?

    private let settings: MarketDataSettingsProtocol

    init(settings: MarketDataSettingsProtocol = MarketDataSettings.shared) {
        self.settings = settings
    }

    func currentMode() -> MarketDataMode {
        settings.mode
    }

    func setMode(_ mode: MarketDataMode) {
        settings.mode = mode
        presenter?.didUpdateMode(mode)
    }
}

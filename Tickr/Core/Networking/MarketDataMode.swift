import Foundation

enum MarketDataMode: String, CaseIterable {
    case mock
    case live

    var title: String {
        switch self {
        case .mock: return "Mock"
        case .live: return "Live (Stooq)"
        }
    }
}

protocol MarketDataSettingsProtocol: AnyObject {
    var mode: MarketDataMode { get set }
    func makeService() -> MarketDataService
}

final class MarketDataSettings: MarketDataSettingsProtocol {
    static let shared = MarketDataSettings()

    private let defaults: UserDefaults
    private let modeKey = "tickr.marketDataMode"

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var mode: MarketDataMode {
        get {
            guard let raw = defaults.string(forKey: modeKey),
                  let mode = MarketDataMode(rawValue: raw) else {
                return .mock
            }
            return mode
        }
        set {
            defaults.set(newValue.rawValue, forKey: modeKey)
        }
    }

    func makeService() -> MarketDataService {
        switch mode {
        case .mock:
            return MockMarketDataService.shared
        case .live:
            return LiveMarketDataService.shared
        }
    }
}

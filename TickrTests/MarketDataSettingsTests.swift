import XCTest
@testable import Tickr

final class MarketDataSettingsTests: XCTestCase {
    func testDefaultsToMockAndPersistsLiveSelection() {
        let defaults = UserDefaults(suiteName: "tickr.tests.market.\(UUID().uuidString)")!
        let settings = MarketDataSettings(defaults: defaults)

        XCTAssertEqual(settings.mode, .mock)
        XCTAssertTrue(settings.makeService() is MockMarketDataService)

        settings.mode = .live
        XCTAssertEqual(settings.mode, .live)
        XCTAssertTrue(settings.makeService() is LiveMarketDataService)

        settings.mode = .mock
        XCTAssertTrue(settings.makeService() is MockMarketDataService)
    }

    func testStooqSymbolMapping() {
        XCTAssertEqual(LiveMarketDataService.stooqSymbol(for: "AAPL"), "aapl.us")
        XCTAssertEqual(LiveMarketDataService.stooqSymbol(for: "BTC"), "btcusd")
        XCTAssertEqual(LiveMarketDataService.stooqSymbol(for: "BRK.B"), "brk-b.us")
        XCTAssertEqual(LiveMarketDataService.appSymbol(fromStooq: "aapl.us"), "AAPL")
        XCTAssertEqual(LiveMarketDataService.appSymbol(fromStooq: "btcusd"), "BTC")
    }
}

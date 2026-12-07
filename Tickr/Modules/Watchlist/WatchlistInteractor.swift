import Foundation
import RxSwift

final class WatchlistInteractor: WatchlistInteractorProtocol {
    weak var presenter: WatchlistInteractorOutputProtocol?

    private let repository: WatchlistRepository
    private let marketDataService: MarketDataService
    private var quoteDisposeBag = DisposeBag()

    init(
        repository: WatchlistRepository = CoreDataWatchlistRepository(),
        marketDataService: MarketDataService = MockMarketDataService.shared
    ) {
        self.repository = repository
        self.marketDataService = marketDataService
    }

    func start() {
        do {
            try repository.seedDefaultSymbolsIfNeeded()
            let symbols = try repository.fetchWatchedSymbols()
            presenter?.didUpdateSymbols(symbols)
            subscribeToQuotes(for: symbols)
        } catch {
            presenter?.didFail(error)
        }
    }

    func refresh() {
        do {
            let symbols = try repository.fetchWatchedSymbols()
            presenter?.didUpdateSymbols(symbols)
            subscribeToQuotes(for: symbols)
        } catch {
            presenter?.didFail(error)
        }
    }

    func deleteSymbol(_ symbol: String) {
        do {
            try repository.deleteSymbol(symbol)
            let symbols = try repository.fetchWatchedSymbols()
            presenter?.didUpdateSymbols(symbols)
            subscribeToQuotes(for: symbols)
        } catch {
            presenter?.didFail(error)
        }
    }

    func stop() {
        quoteDisposeBag = DisposeBag()
    }

    private func subscribeToQuotes(for symbols: [StockSymbol]) {
        quoteDisposeBag = DisposeBag()

        let tickers = symbols.map(\.symbol)
        guard !tickers.isEmpty else { return }

        marketDataService.quoteStream(for: tickers)
            .observe(on: MainScheduler.instance)
            .subscribe(
                onNext: { [weak self] quote in
                    self?.presenter?.didReceiveQuote(quote)
                },
                onError: { [weak self] error in
                    self?.presenter?.didFail(error)
                }
            )
            .disposed(by: quoteDisposeBag)
    }
}

import Foundation
import RxSwift

final class WatchlistInteractor: WatchlistInteractorProtocol {
    weak var presenter: WatchlistInteractorOutputProtocol?

    private let repository: WatchlistRepository
    private let marketDataProvider: () -> MarketDataService
    private let observeScheduler: SchedulerType
    private var quoteDisposeBag = DisposeBag()

    init(
        repository: WatchlistRepository = CoreDataWatchlistRepository(),
        marketDataProvider: @escaping () -> MarketDataService = { MarketDataSettings.shared.makeService() },
        observeScheduler: SchedulerType = MainScheduler.instance
    ) {
        self.repository = repository
        self.marketDataProvider = marketDataProvider
        self.observeScheduler = observeScheduler
    }

    /// Test-friendly convenience keeping an explicit service instance.
    convenience init(
        repository: WatchlistRepository,
        marketDataService: MarketDataService,
        observeScheduler: SchedulerType = MainScheduler.instance
    ) {
        self.init(
            repository: repository,
            marketDataProvider: { marketDataService },
            observeScheduler: observeScheduler
        )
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

        marketDataProvider().quoteStream(for: tickers)
            .observe(on: observeScheduler)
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

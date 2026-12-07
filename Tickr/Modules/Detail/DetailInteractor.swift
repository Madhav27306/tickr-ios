import Foundation
import RxSwift

final class DetailInteractor: DetailInteractorProtocol {
    weak var presenter: DetailInteractorOutputProtocol?

    private let symbol: DirectorySymbol
    private let marketDataService: MarketDataService
    private let watchlistRepository: WatchlistRepository
    private let portfolioRepository: PortfolioRepository
    private let observeScheduler: SchedulerType
    private var quoteDisposeBag = DisposeBag()
    private var latestPrice: Double?

    init(
        symbol: DirectorySymbol,
        marketDataService: MarketDataService = MarketDataSettings.shared.makeService(),
        watchlistRepository: WatchlistRepository = CoreDataWatchlistRepository(),
        portfolioRepository: PortfolioRepository = CoreDataPortfolioRepository(),
        observeScheduler: SchedulerType = MainScheduler.instance
    ) {
        self.symbol = symbol
        self.marketDataService = marketDataService
        self.watchlistRepository = watchlistRepository
        self.portfolioRepository = portfolioRepository
        self.observeScheduler = observeScheduler
    }

    func start() {
        do {
            try portfolioRepository.ensureAccount()
            let watched = try watchlistRepository.isWatched(symbol.symbol)
            let history = marketDataService.priceHistory(for: symbol.symbol)
            let stats = marketDataService.stats(for: symbol.symbol)
            presenter?.didLoad(
                symbol: symbol,
                isWatched: watched,
                history: history,
                stats: stats
            )
            subscribeToQuotes()
        } catch {
            presenter?.didFail(error)
        }
    }

    func toggleWatchlist() {
        do {
            if try watchlistRepository.isWatched(symbol.symbol) {
                try watchlistRepository.deleteSymbol(symbol.symbol)
                presenter?.didUpdateWatchlistState(isWatched: false)
            } else {
                try watchlistRepository.addSymbol(symbol.asStockSymbol)
                presenter?.didUpdateWatchlistState(isWatched: true)
            }
        } catch {
            presenter?.didFail(error)
        }
    }

    func currentPrice() -> Double? {
        latestPrice
    }

    func tradeContext() throws -> (cash: Double, ownedShares: Double) {
        try portfolioRepository.ensureAccount()
        let cash = try portfolioRepository.cashBalance()
        let owned = try portfolioRepository.position(for: symbol.symbol)?.shares ?? 0
        return (cash, owned)
    }

    func stop() {
        quoteDisposeBag = DisposeBag()
    }

    private func subscribeToQuotes() {
        quoteDisposeBag = DisposeBag()
        marketDataService.quoteStream(for: [symbol.symbol])
            .observe(on: observeScheduler)
            .subscribe(
                onNext: { [weak self] quote in
                    self?.latestPrice = quote.price
                    self?.presenter?.didReceiveQuote(quote)
                },
                onError: { [weak self] error in
                    self?.presenter?.didFail(error)
                }
            )
            .disposed(by: quoteDisposeBag)
    }
}

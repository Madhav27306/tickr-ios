import Foundation
import RxSwift

final class DetailInteractor: DetailInteractorProtocol {
    weak var presenter: DetailInteractorOutputProtocol?

    private let symbol: DirectorySymbol
    private let marketDataService: MarketDataService
    private let repository: WatchlistRepository
    private var quoteDisposeBag = DisposeBag()

    init(
        symbol: DirectorySymbol,
        marketDataService: MarketDataService = MockMarketDataService.shared,
        repository: WatchlistRepository = CoreDataWatchlistRepository()
    ) {
        self.symbol = symbol
        self.marketDataService = marketDataService
        self.repository = repository
    }

    func start() {
        do {
            let watched = try repository.isWatched(symbol.symbol)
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
            if try repository.isWatched(symbol.symbol) {
                try repository.deleteSymbol(symbol.symbol)
                presenter?.didUpdateWatchlistState(isWatched: false)
            } else {
                try repository.addSymbol(symbol.asStockSymbol)
                presenter?.didUpdateWatchlistState(isWatched: true)
            }
        } catch {
            presenter?.didFail(error)
        }
    }

    func stop() {
        quoteDisposeBag = DisposeBag()
    }

    private func subscribeToQuotes() {
        quoteDisposeBag = DisposeBag()
        marketDataService.quoteStream(for: [symbol.symbol])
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

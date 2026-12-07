import Foundation
import RxSwift
import RxCocoa
import RxRelay

final class DetailPresenter: DetailPresenterProtocol, DetailInteractorOutputProtocol {
    weak var view: DetailViewProtocol?
    var interactor: DetailInteractorProtocol?
    var router: DetailRouterProtocol?

    private let viewModelRelay = BehaviorRelay<DetailViewModel?>(value: nil)
    private var symbol: DirectorySymbol?
    private var isWatched = false
    private var history: [PricePoint] = []
    private var stats: SymbolStats?
    private var quote: Quote?

    private lazy var currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter
    }()

    private lazy var percentFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        formatter.positivePrefix = "+"
        return formatter
    }()

    private lazy var volumeFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 0
        return formatter
    }()

    var viewModel: Driver<DetailViewModel?> {
        viewModelRelay.asDriver()
    }

    func viewDidLoad() {
        view?.bind(viewModel: viewModel)
        interactor?.start()
    }

    func didTapWatchlistToggle() {
        interactor?.toggleWatchlist()
    }

    func didTapBuy() {
        openTrade(side: .buy)
    }

    func didTapSell() {
        openTrade(side: .sell)
    }

    func didCompleteTrade() {
        // Portfolio tab refreshes on appear; Detail keeps streaming live price.
    }

    func didLoad(
        symbol: DirectorySymbol,
        isWatched: Bool,
        history: [PricePoint],
        stats: SymbolStats
    ) {
        self.symbol = symbol
        self.isWatched = isWatched
        self.history = history
        self.stats = stats
        publish()
    }

    func didReceiveQuote(_ quote: Quote) {
        self.quote = quote

        var updatedHistory = history
        updatedHistory.append(PricePoint(timestamp: quote.timestamp, price: quote.price))
        if updatedHistory.count > 78 {
            updatedHistory.removeFirst(updatedHistory.count - 78)
        }
        history = updatedHistory

        if let current = stats {
            stats = SymbolStats(
                open: current.open,
                high: max(current.high, quote.price),
                low: min(current.low, quote.price),
                previousClose: quote.previousClose,
                volume: current.volume
            )
        }
        publish()
    }

    func didUpdateWatchlistState(isWatched: Bool) {
        self.isWatched = isWatched
        publish()
    }

    func didFail(_ error: Error) {
        #if DEBUG
        print("DetailPresenter error: \(error)")
        #endif
    }

    private func openTrade(side: TradeSide) {
        guard let symbol else { return }
        guard let price = interactor?.currentPrice() ?? quote?.price else { return }

        do {
            let context = try interactor?.tradeContext() ?? (cash: 0, ownedShares: 0)
            router?.openTradeSheet(
                side: side,
                symbol: symbol,
                price: price,
                cash: context.cash,
                ownedShares: context.ownedShares,
                from: view,
                delegate: view as? TradeSheetViewControllerDelegate
            )
        } catch {
            didFail(error)
        }
    }

    private func publish() {
        guard let symbol, let stats else {
            viewModelRelay.accept(nil)
            return
        }

        let price = quote?.price
        let changePercent = quote?.changePercent ?? 0
        let priceText = price.flatMap { currencyFormatter.string(from: NSNumber(value: $0)) } ?? "—"
        let changeText: String
        if quote == nil {
            changeText = "—"
        } else if let formatted = percentFormatter.string(from: NSNumber(value: changePercent)) {
            changeText = "\(formatted)%"
        } else {
            changeText = String(format: "%+.2f%%", changePercent)
        }

        viewModelRelay.accept(
            DetailViewModel(
                symbol: symbol.symbol,
                companyName: symbol.companyName,
                priceText: priceText,
                changePercentText: changeText,
                isChangePositive: quote != nil && changePercent > 0,
                isChangeNegative: quote != nil && changePercent < 0,
                openText: currencyFormatter.string(from: NSNumber(value: stats.open)) ?? "—",
                highText: currencyFormatter.string(from: NSNumber(value: stats.high)) ?? "—",
                lowText: currencyFormatter.string(from: NSNumber(value: stats.low)) ?? "—",
                previousCloseText: currencyFormatter.string(from: NSNumber(value: stats.previousClose)) ?? "—",
                volumeText: volumeFormatter.string(from: NSNumber(value: stats.volume)) ?? "—",
                history: history,
                isWatched: isWatched,
                watchlistButtonTitle: isWatched ? "Remove from Watchlist" : "Add to Watchlist"
            )
        )
    }
}

import Foundation
import RxSwift
import RxCocoa
import RxRelay

final class WatchlistPresenter: WatchlistPresenterProtocol, WatchlistInteractorOutputProtocol {
    weak var view: WatchlistViewProtocol?
    var interactor: WatchlistInteractorProtocol?
    var router: WatchlistRouterProtocol?

    private let symbolsRelay = BehaviorRelay<[StockSymbol]>(value: [])
    private let quotesRelay = BehaviorRelay<[String: Quote]>(value: [:])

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

    var rows: Driver<[WatchlistRowViewModel]> {
        Observable
            .combineLatest(symbolsRelay.asObservable(), quotesRelay.asObservable())
            .map { [weak self] symbols, quotes in
                guard let self else { return [] }
                return symbols.map { self.makeRow(for: $0, quote: quotes[$0.symbol]) }
            }
            .asDriver(onErrorJustReturn: [])
    }

    var isEmpty: Driver<Bool> {
        symbolsRelay
            .map(\.isEmpty)
            .asDriver(onErrorJustReturn: true)
    }

    func viewDidLoad() {
        view?.bind(rows: rows)
        view?.bind(isEmpty: isEmpty)
        interactor?.start()
    }

    func viewWillAppear() {
        interactor?.refresh()
    }

    func didPullToRefresh() {
        interactor?.refresh()
        view?.endRefreshing()
    }

    func didSwipeToDelete(symbol: String) {
        interactor?.deleteSymbol(symbol)
        var quotes = quotesRelay.value
        quotes.removeValue(forKey: symbol)
        quotesRelay.accept(quotes)
    }

    func didTapAddSymbols() {
        router?.openAddSymbols(from: view)
    }

    func didUpdateSymbols(_ symbols: [StockSymbol]) {
        let active = Set(symbols.map(\.symbol))
        quotesRelay.accept(quotesRelay.value.filter { active.contains($0.key) })
        symbolsRelay.accept(symbols)
    }

    func didReceiveQuote(_ quote: Quote) {
        var quotes = quotesRelay.value
        quotes[quote.symbol] = quote
        quotesRelay.accept(quotes)
    }

    func didFail(_ error: Error) {
        #if DEBUG
        print("WatchlistPresenter error: \(error)")
        #endif
        view?.endRefreshing()
    }

    private func makeRow(for symbol: StockSymbol, quote: Quote?) -> WatchlistRowViewModel {
        let price = quote?.price
        let changePercent = quote?.changePercent ?? 0

        let priceText: String
        if let price, let formatted = currencyFormatter.string(from: NSNumber(value: price)) {
            priceText = formatted
        } else {
            priceText = "—"
        }

        let changePercentText: String
        if quote == nil {
            changePercentText = "—"
        } else if let formatted = percentFormatter.string(from: NSNumber(value: changePercent)) {
            changePercentText = "\(formatted)%"
        } else {
            changePercentText = String(format: "%+.2f%%", changePercent)
        }

        return WatchlistRowViewModel(
            symbol: symbol.symbol,
            companyName: symbol.companyName,
            priceText: priceText,
            changePercentText: changePercentText,
            isChangePositive: quote != nil && changePercent > 0,
            isChangeNegative: quote != nil && changePercent < 0
        )
    }
}

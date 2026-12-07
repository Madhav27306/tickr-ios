import Foundation
import RxSwift
import RxCocoa
import RxRelay

final class PortfolioPresenter: PortfolioPresenterProtocol, PortfolioInteractorOutputProtocol {
    weak var view: PortfolioViewProtocol?
    var interactor: PortfolioInteractorProtocol?
    var router: PortfolioRouterProtocol?

    private let cashRelay = BehaviorRelay<Double>(value: CoreDataPortfolioRepository.startingCash)
    private let positionsRelay = BehaviorRelay<[PaperPosition]>(value: [])
    private let quotesRelay = BehaviorRelay<[String: Quote]>(value: [:])

    private lazy var currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        formatter.maximumFractionDigits = 2
        formatter.minimumFractionDigits = 2
        return formatter
    }()

    private lazy var sharesFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.maximumFractionDigits = 4
        formatter.minimumFractionDigits = 0
        return formatter
    }()

    var snapshot: Driver<PortfolioSnapshotViewModel> {
        Observable
            .combineLatest(
                cashRelay.asObservable(),
                positionsRelay.asObservable(),
                quotesRelay.asObservable()
            )
            .map { [weak self] cash, positions, quotes in
                self?.makeSnapshot(cash: cash, positions: positions, quotes: quotes)
                    ?? PortfolioSnapshotViewModel(
                        cashText: "—",
                        equityText: "—",
                        totalPnLText: "—",
                        isTotalProfit: false,
                        isTotalLoss: false,
                        rows: []
                    )
            }
            .asDriver(onErrorJustReturn: PortfolioSnapshotViewModel(
                cashText: "—",
                equityText: "—",
                totalPnLText: "—",
                isTotalProfit: false,
                isTotalLoss: false,
                rows: []
            ))
    }

    func viewDidLoad() {
        view?.bind(snapshot: snapshot)
        interactor?.start()
    }

    func viewWillAppear() {
        interactor?.refresh()
    }

    func didUpdate(cash: Double, positions: [PaperPosition]) {
        let active = Set(positions.map(\.symbol))
        quotesRelay.accept(quotesRelay.value.filter { active.contains($0.key) })
        cashRelay.accept(cash)
        positionsRelay.accept(positions)
    }

    func didReceiveQuote(_ quote: Quote) {
        var quotes = quotesRelay.value
        quotes[quote.symbol] = quote
        quotesRelay.accept(quotes)
    }

    func didFail(_ error: Error) {
        #if DEBUG
        print("PortfolioPresenter error: \(error)")
        #endif
    }

    private func makeSnapshot(
        cash: Double,
        positions: [PaperPosition],
        quotes: [String: Quote]
    ) -> PortfolioSnapshotViewModel {
        var equity = cash
        var totalPnL = 0.0

        let rows: [PortfolioRowViewModel] = positions.map { position in
            let price = quotes[position.symbol]?.price ?? position.avgCost
            let marketValue = position.shares * price
            let costBasis = position.shares * position.avgCost
            let pnl = marketValue - costBasis
            equity += marketValue
            totalPnL += pnl

            return PortfolioRowViewModel(
                symbol: position.symbol,
                sharesText: sharesFormatter.string(from: NSNumber(value: position.shares)) ?? "\(position.shares)",
                avgCostText: currencyFormatter.string(from: NSNumber(value: position.avgCost)) ?? "—",
                marketValueText: currencyFormatter.string(from: NSNumber(value: marketValue)) ?? "—",
                pnlText: signedCurrency(pnl),
                isProfit: pnl > 0.005,
                isLoss: pnl < -0.005
            )
        }

        return PortfolioSnapshotViewModel(
            cashText: currencyFormatter.string(from: NSNumber(value: cash)) ?? "—",
            equityText: currencyFormatter.string(from: NSNumber(value: equity)) ?? "—",
            totalPnLText: signedCurrency(totalPnL),
            isTotalProfit: totalPnL > 0.005,
            isTotalLoss: totalPnL < -0.005,
            rows: rows
        )
    }

    private func signedCurrency(_ value: Double) -> String {
        let formatted = currencyFormatter.string(from: NSNumber(value: abs(value))) ?? "$0.00"
        if value > 0.005 { return "+\(formatted)" }
        if value < -0.005 { return "-\(formatted)" }
        return formatted
    }
}

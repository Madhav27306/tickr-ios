import Foundation
import RxSwift

final class PortfolioInteractor: PortfolioInteractorProtocol {
    weak var presenter: PortfolioInteractorOutputProtocol?

    private let repository: PortfolioRepository
    private let marketDataService: MarketDataService
    private var quoteDisposeBag = DisposeBag()

    init(
        repository: PortfolioRepository = CoreDataPortfolioRepository(),
        marketDataService: MarketDataService = MockMarketDataService.shared
    ) {
        self.repository = repository
        self.marketDataService = marketDataService
    }

    func start() {
        refresh()
    }

    func refresh() {
        do {
            try repository.ensureAccount()
            let cash = try repository.cashBalance()
            let positions = try repository.fetchPositions()
            presenter?.didUpdate(cash: cash, positions: positions)
            subscribeToQuotes(for: positions)
        } catch {
            presenter?.didFail(error)
        }
    }

    func stop() {
        quoteDisposeBag = DisposeBag()
    }

    private func subscribeToQuotes(for positions: [PaperPosition]) {
        quoteDisposeBag = DisposeBag()
        let symbols = positions.map(\.symbol)
        guard !symbols.isEmpty else { return }

        marketDataService.quoteStream(for: symbols)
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

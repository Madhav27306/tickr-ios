import Foundation
import RxSwift

final class PortfolioInteractor: PortfolioInteractorProtocol {
    weak var presenter: PortfolioInteractorOutputProtocol?

    private let repository: PortfolioRepository
    private let marketDataProvider: () -> MarketDataService
    private let observeScheduler: SchedulerType
    private var quoteDisposeBag = DisposeBag()

    init(
        repository: PortfolioRepository = CoreDataPortfolioRepository(),
        marketDataProvider: @escaping () -> MarketDataService = { MarketDataSettings.shared.makeService() },
        observeScheduler: SchedulerType = MainScheduler.instance
    ) {
        self.repository = repository
        self.marketDataProvider = marketDataProvider
        self.observeScheduler = observeScheduler
    }

    convenience init(
        repository: PortfolioRepository,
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

        marketDataProvider().quoteStream(for: symbols)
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

import UIKit

final class DetailRouter: DetailRouterProtocol {
    private weak var viewController: UIViewController?

    static func createModule(symbol: DirectorySymbol) -> UIViewController {
        let view = DetailViewController()
        let presenter = DetailPresenter()
        let interactor = DetailInteractor(symbol: symbol)
        let router = DetailRouter()

        view.presenter = presenter
        presenter.view = view
        presenter.interactor = interactor
        presenter.router = router
        interactor.presenter = presenter
        router.viewController = view

        return view
    }

    func openTradeSheet(
        side: TradeSide,
        symbol: DirectorySymbol,
        price: Double,
        cash: Double,
        ownedShares: Double,
        from view: DetailViewProtocol?,
        delegate: TradeSheetViewControllerDelegate?
    ) {
        let sheet = TradeSheetViewController(
            side: side,
            symbol: symbol.symbol,
            companyName: symbol.companyName,
            price: price,
            availableCash: cash,
            ownedShares: ownedShares
        )
        sheet.delegate = delegate
        sheet.modalPresentationStyle = .pageSheet

        let host = (view as? UIViewController) ?? viewController
        host?.present(sheet, animated: true)
    }
}

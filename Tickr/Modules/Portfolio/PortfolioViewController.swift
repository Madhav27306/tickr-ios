import UIKit

final class PortfolioViewController: UIViewController, PortfolioViewProtocol {
    var presenter: PortfolioPresenterProtocol?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = "Portfolio"
        presenter?.viewDidLoad()
    }
}

import UIKit

final class SearchViewController: UIViewController, SearchViewProtocol {
    var presenter: SearchPresenterProtocol?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = "Search"
        presenter?.viewDidLoad()
    }
}

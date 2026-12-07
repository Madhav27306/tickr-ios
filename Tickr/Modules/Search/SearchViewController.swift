import UIKit
import RxSwift
import RxCocoa

final class SearchViewController: UIViewController, SearchViewProtocol {
    var presenter: SearchPresenterProtocol?

    private let disposeBag = DisposeBag()
    private var results: [DirectorySymbol] = []

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.delegate = self
        tableView.keyboardDismissMode = .onDrag
        tableView.tableFooterView = UIView()
        tableView.register(UITableViewCell.self, forCellReuseIdentifier: "SearchCell")
        return tableView
    }()

    private lazy var searchController: UISearchController = {
        let controller = UISearchController(searchResultsController: nil)
        controller.obscuresBackgroundDuringPresentation = false
        controller.searchBar.placeholder = "Symbol, company, or sector"
        return controller
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = "Search"
        navigationItem.searchController = searchController
        navigationItem.hidesSearchBarWhenScrolling = false
        definesPresentationContext = true

        layout()
        presenter?.viewDidLoad()
        bindSearchBar()
    }

    func bind(results: Driver<[DirectorySymbol]>) {
        results
            .drive(onNext: { [weak self] rows in
                self?.results = rows
                self?.tableView.reloadData()
            })
            .disposed(by: disposeBag)
    }

    private func bindSearchBar() {
        let text = searchController.searchBar.rx.text.orEmpty.asObservable()
        presenter?.bindSearchText(text)
    }

    private func layout() {
        view.addSubview(tableView)
        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
    }
}

extension SearchViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        results.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = tableView.dequeueReusableCell(withIdentifier: "SearchCell", for: indexPath)
        let item = results[indexPath.row]
        var content = cell.defaultContentConfiguration()
        content.text = item.symbol
        content.secondaryText = "\(item.companyName) · \(item.sector)"
        cell.contentConfiguration = content
        cell.accessoryType = .disclosureIndicator
        return cell
    }

    func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        presenter?.didSelectSymbol(results[indexPath.row])
    }
}

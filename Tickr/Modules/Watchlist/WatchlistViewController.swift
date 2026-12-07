import UIKit
import RxSwift
import RxCocoa

final class WatchlistViewController: UIViewController, WatchlistViewProtocol {
    var presenter: WatchlistPresenterProtocol?

    private let disposeBag = DisposeBag()
    private var rows: [WatchlistRowViewModel] = []

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 64
        tableView.tableFooterView = UIView()
        tableView.dataSource = self
        tableView.delegate = self
        tableView.register(WatchlistCell.self, forCellReuseIdentifier: WatchlistCell.reuseIdentifier)
        tableView.refreshControl = refreshControl
        return tableView
    }()

    private lazy var refreshControl: UIRefreshControl = {
        let control = UIRefreshControl()
        control.addTarget(self, action: #selector(handleRefresh), for: .valueChanged)
        return control
    }()

    private let emptyStateView: UIView = {
        let view = UIView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.isHidden = true
        return view
    }()

    private let emptyTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Your watchlist is empty"
        label.font = .systemFont(ofSize: 20, weight: .semibold)
        label.textAlignment = .center
        label.textColor = .label
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let emptySubtitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Track symbols to see live paper quotes here."
        label.font = .systemFont(ofSize: 15, weight: .regular)
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var addSymbolsButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Add symbols"
        config.cornerStyle = .medium
        let button = UIButton(configuration: config)
        button.translatesAutoresizingMaskIntoConstraints = false
        button.addTarget(self, action: #selector(handleAddSymbols), for: .touchUpInside)
        return button
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = "Watchlist"
        navigationItem.rightBarButtonItem = UIBarButtonItem(
            barButtonSystemItem: .add,
            target: self,
            action: #selector(handleAddSymbols)
        )
        layout()
        presenter?.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenter?.viewWillAppear()
    }

    func bind(rows: Driver<[WatchlistRowViewModel]>) {
        rows
            .drive(onNext: { [weak self] newRows in
                self?.apply(rows: newRows)
            })
            .disposed(by: disposeBag)
    }

    func bind(isEmpty: Driver<Bool>) {
        isEmpty
            .drive(onNext: { [weak self] isEmpty in
                self?.emptyStateView.isHidden = !isEmpty
                self?.tableView.isHidden = isEmpty
            })
            .disposed(by: disposeBag)
    }

    func endRefreshing() {
        refreshControl.endRefreshing()
    }

    private func layout() {
        view.addSubview(tableView)
        view.addSubview(emptyStateView)
        emptyStateView.addSubview(emptyTitleLabel)
        emptyStateView.addSubview(emptySubtitleLabel)
        emptyStateView.addSubview(addSymbolsButton)

        NSLayoutConstraint.activate([
            tableView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyStateView.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            emptyStateView.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),
            emptyStateView.centerYAnchor.constraint(equalTo: view.centerYAnchor),

            emptyTitleLabel.topAnchor.constraint(equalTo: emptyStateView.topAnchor),
            emptyTitleLabel.leadingAnchor.constraint(equalTo: emptyStateView.leadingAnchor),
            emptyTitleLabel.trailingAnchor.constraint(equalTo: emptyStateView.trailingAnchor),

            emptySubtitleLabel.topAnchor.constraint(equalTo: emptyTitleLabel.bottomAnchor, constant: 8),
            emptySubtitleLabel.leadingAnchor.constraint(equalTo: emptyStateView.leadingAnchor),
            emptySubtitleLabel.trailingAnchor.constraint(equalTo: emptyStateView.trailingAnchor),

            addSymbolsButton.topAnchor.constraint(equalTo: emptySubtitleLabel.bottomAnchor, constant: 20),
            addSymbolsButton.centerXAnchor.constraint(equalTo: emptyStateView.centerXAnchor),
            addSymbolsButton.bottomAnchor.constraint(equalTo: emptyStateView.bottomAnchor),
            addSymbolsButton.widthAnchor.constraint(greaterThanOrEqualToConstant: 160)
        ])
    }

    /// Price ticks update visible cells in place (no `reloadData`). Structural list changes reload once.
    private func apply(rows newRows: [WatchlistRowViewModel]) {
        let oldSymbols = rows.map(\.symbol)
        let newSymbols = newRows.map(\.symbol)

        if oldSymbols == newSymbols {
            rows = newRows
            for (index, row) in newRows.enumerated() {
                let indexPath = IndexPath(row: index, section: 0)
                if let cell = tableView.cellForRow(at: indexPath) as? WatchlistCell {
                    cell.configure(with: row)
                }
            }
            return
        }

        rows = newRows
        tableView.reloadData()
    }

    @objc
    private func handleRefresh() {
        presenter?.didPullToRefresh()
    }

    @objc
    private func handleAddSymbols() {
        presenter?.didTapAddSymbols()
    }
}

extension WatchlistViewController: UITableViewDataSource, UITableViewDelegate {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: WatchlistCell.reuseIdentifier,
            for: indexPath
        ) as? WatchlistCell else {
            return UITableViewCell()
        }
        cell.configure(with: rows[indexPath.row])
        return cell
    }

    func tableView(
        _ tableView: UITableView,
        trailingSwipeActionsConfigurationForRowAt indexPath: IndexPath
    ) -> UISwipeActionsConfiguration? {
        let symbol = rows[indexPath.row].symbol
        let delete = UIContextualAction(style: .destructive, title: "Delete") { [weak self] _, _, completion in
            self?.presenter?.didSwipeToDelete(symbol: symbol)
            completion(true)
        }
        return UISwipeActionsConfiguration(actions: [delete])
    }
}

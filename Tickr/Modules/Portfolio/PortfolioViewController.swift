import UIKit
import RxSwift
import RxCocoa

final class PortfolioViewController: UIViewController, PortfolioViewProtocol {
    var presenter: PortfolioPresenterProtocol?

    private let disposeBag = DisposeBag()
    private var rows: [PortfolioRowViewModel] = []

    private let cashTitleLabel = PortfolioViewController.makeCaption("Cash")
    private let cashValueLabel = PortfolioViewController.makeHeroValue()
    private let equityTitleLabel = PortfolioViewController.makeCaption("Equity")
    private let equityValueLabel = PortfolioViewController.makeHeroValue()
    private let pnlTitleLabel = PortfolioViewController.makeCaption("Total P&L")
    private let pnlValueLabel = PortfolioViewController.makeHeroValue()

    private lazy var tableView: UITableView = {
        let tableView = UITableView(frame: .zero, style: .plain)
        tableView.translatesAutoresizingMaskIntoConstraints = false
        tableView.dataSource = self
        tableView.tableFooterView = UIView()
        tableView.rowHeight = UITableView.automaticDimension
        tableView.estimatedRowHeight = 68
        tableView.register(PortfolioCell.self, forCellReuseIdentifier: PortfolioCell.reuseIdentifier)
        return tableView
    }()

    private let emptyLabel: UILabel = {
        let label = UILabel()
        label.text = "No positions yet.\nBuy shares from a symbol’s detail screen."
        label.numberOfLines = 0
        label.textAlignment = .center
        label.textColor = .secondaryLabel
        label.font = .systemFont(ofSize: 15)
        label.translatesAutoresizingMaskIntoConstraints = false
        label.isHidden = true
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = "Portfolio"
        layout()
        presenter?.viewDidLoad()
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        presenter?.viewWillAppear()
    }

    func bind(snapshot: Driver<PortfolioSnapshotViewModel>) {
        snapshot
            .drive(onNext: { [weak self] snapshot in
                self?.apply(snapshot)
            })
            .disposed(by: disposeBag)
    }

    private func apply(_ snapshot: PortfolioSnapshotViewModel) {
        cashValueLabel.text = snapshot.cashText
        equityValueLabel.text = snapshot.equityText
        pnlValueLabel.text = snapshot.totalPnLText

        if snapshot.isTotalProfit {
            pnlValueLabel.textColor = .systemGreen
        } else if snapshot.isTotalLoss {
            pnlValueLabel.textColor = .systemRed
        } else {
            pnlValueLabel.textColor = .label
        }

        let oldSymbols = rows.map(\.symbol)
        let newSymbols = snapshot.rows.map(\.symbol)
        rows = snapshot.rows
        emptyLabel.isHidden = !rows.isEmpty
        tableView.isHidden = rows.isEmpty

        if oldSymbols == newSymbols {
            for (index, row) in rows.enumerated() {
                if let cell = tableView.cellForRow(at: IndexPath(row: index, section: 0)) as? PortfolioCell {
                    cell.configure(with: row)
                }
            }
        } else {
            tableView.reloadData()
        }
    }

    private func layout() {
        let summary = UIStackView(arrangedSubviews: [
            makeSummaryColumn(title: cashTitleLabel, value: cashValueLabel),
            makeSummaryColumn(title: equityTitleLabel, value: equityValueLabel),
            makeSummaryColumn(title: pnlTitleLabel, value: pnlValueLabel)
        ])
        summary.axis = .horizontal
        summary.distribution = .fillEqually
        summary.spacing = 8
        summary.translatesAutoresizingMaskIntoConstraints = false

        view.addSubview(summary)
        view.addSubview(tableView)
        view.addSubview(emptyLabel)

        NSLayoutConstraint.activate([
            summary.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 12),
            summary.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            summary.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),

            tableView.topAnchor.constraint(equalTo: summary.bottomAnchor, constant: 16),
            tableView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            tableView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            tableView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            emptyLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            emptyLabel.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            emptyLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            emptyLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }

    private func makeSummaryColumn(title: UILabel, value: UILabel) -> UIStackView {
        let stack = UIStackView(arrangedSubviews: [title, value])
        stack.axis = .vertical
        stack.spacing = 4
        return stack
    }

    private static func makeCaption(_ text: String) -> UILabel {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 12, weight: .medium)
        label.textColor = .secondaryLabel
        return label
    }

    private static func makeHeroValue() -> UILabel {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 16, weight: .semibold)
        label.text = "—"
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.7
        return label
    }
}

extension PortfolioViewController: UITableViewDataSource {
    func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int {
        rows.count
    }

    func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        guard let cell = tableView.dequeueReusableCell(
            withIdentifier: PortfolioCell.reuseIdentifier,
            for: indexPath
        ) as? PortfolioCell else {
            return UITableViewCell()
        }
        cell.configure(with: rows[indexPath.row])
        return cell
    }
}

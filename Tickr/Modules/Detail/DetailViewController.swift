import UIKit
import RxSwift
import RxCocoa

final class DetailViewController: UIViewController, DetailViewProtocol {
    var presenter: DetailPresenterProtocol?

    private let disposeBag = DisposeBag()

    private let scrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.translatesAutoresizingMaskIntoConstraints = false
        scrollView.alwaysBounceVertical = true
        return scrollView
    }()

    private let contentStack: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 16
        stack.translatesAutoresizingMaskIntoConstraints = false
        return stack
    }()

    private let symbolLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 28, weight: .bold)
        label.textColor = .label
        return label
    }()

    private let companyLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15, weight: .regular)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        return label
    }()

    private let priceLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 34, weight: .semibold)
        label.textColor = .label
        return label
    }()

    private let changeLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 17, weight: .medium)
        return label
    }()

    private let chartView: IntradayChartView = {
        let view = IntradayChartView()
        view.translatesAutoresizingMaskIntoConstraints = false
        view.heightAnchor.constraint(equalToConstant: 220).isActive = true
        return view
    }()

    private let statsGrid: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        return stack
    }()

    private lazy var tradeButtons: UIStackView = {
        let stack = UIStackView(arrangedSubviews: [buyButton, sellButton])
        stack.axis = .horizontal
        stack.spacing = 12
        stack.distribution = .fillEqually
        return stack
    }()

    private lazy var buyButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Buy"
        config.baseBackgroundColor = .systemGreen
        config.cornerStyle = .medium
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(handleBuy), for: .touchUpInside)
        return button
    }()

    private lazy var sellButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Sell"
        config.baseBackgroundColor = .systemOrange
        config.cornerStyle = .medium
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(handleSell), for: .touchUpInside)
        return button
    }()

    private lazy var watchlistButton: UIButton = {
        var config = UIButton.Configuration.filled()
        config.title = "Add to Watchlist"
        config.cornerStyle = .medium
        let button = UIButton(configuration: config)
        button.addTarget(self, action: #selector(handleWatchlistTap), for: .touchUpInside)
        return button
    }()

    private var openValue = DetailViewController.makeStatValueLabel()
    private var highValue = DetailViewController.makeStatValueLabel()
    private var lowValue = DetailViewController.makeStatValueLabel()
    private var prevCloseValue = DetailViewController.makeStatValueLabel()
    private var volumeValue = DetailViewController.makeStatValueLabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.largeTitleDisplayMode = .never
        layout()
        presenter?.viewDidLoad()
    }

    func bind(viewModel: Driver<DetailViewModel?>) {
        viewModel
            .drive(onNext: { [weak self] model in
                self?.render(model)
            })
            .disposed(by: disposeBag)
    }

    private func render(_ model: DetailViewModel?) {
        guard let model else { return }
        navigationItem.title = model.symbol
        symbolLabel.text = model.symbol
        companyLabel.text = model.companyName
        priceLabel.text = model.priceText
        changeLabel.text = model.changePercentText

        if model.isChangePositive {
            changeLabel.textColor = .systemGreen
            chartView.lineColor = .systemGreen
        } else if model.isChangeNegative {
            changeLabel.textColor = .systemRed
            chartView.lineColor = .systemRed
        } else {
            changeLabel.textColor = .secondaryLabel
            chartView.lineColor = .systemBlue
        }

        chartView.points = model.history
        openValue.text = model.openText
        highValue.text = model.highText
        lowValue.text = model.lowText
        prevCloseValue.text = model.previousCloseText
        volumeValue.text = model.volumeText

        var config = watchlistButton.configuration ?? .filled()
        config.title = model.watchlistButtonTitle
        config.baseBackgroundColor = model.isWatched ? .systemRed : .systemBlue
        watchlistButton.configuration = config
    }

    private func layout() {
        view.addSubview(scrollView)
        scrollView.addSubview(contentStack)

        let header = UIStackView(arrangedSubviews: [symbolLabel, companyLabel, priceLabel, changeLabel])
        header.axis = .vertical
        header.spacing = 4

        statsGrid.addArrangedSubview(makeStatRow(title: "Open", valueLabel: openValue, title2: "High", valueLabel2: highValue))
        statsGrid.addArrangedSubview(makeStatRow(title: "Low", valueLabel: lowValue, title2: "Prev Close", valueLabel2: prevCloseValue))
        statsGrid.addArrangedSubview(makeStatRow(title: "Volume", valueLabel: volumeValue, title2: nil, valueLabel2: nil))

        contentStack.addArrangedSubview(header)
        contentStack.addArrangedSubview(chartView)
        contentStack.addArrangedSubview(statsGrid)
        contentStack.addArrangedSubview(tradeButtons)
        contentStack.addArrangedSubview(watchlistButton)

        NSLayoutConstraint.activate([
            scrollView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor),
            scrollView.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            scrollView.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            scrollView.bottomAnchor.constraint(equalTo: view.bottomAnchor),

            contentStack.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor, constant: 16),
            contentStack.leadingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.leadingAnchor, constant: 16),
            contentStack.trailingAnchor.constraint(equalTo: scrollView.frameLayoutGuide.trailingAnchor, constant: -16),
            contentStack.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor, constant: -24)
        ])
    }

    private func makeStatRow(
        title: String,
        valueLabel: UILabel,
        title2: String?,
        valueLabel2: UILabel?
    ) -> UIStackView {
        let left = makeStatColumn(title: title, valueLabel: valueLabel)
        let row = UIStackView(arrangedSubviews: [left])
        row.axis = .horizontal
        row.distribution = .fillEqually
        row.spacing = 12
        if let title2, let valueLabel2 {
            row.addArrangedSubview(makeStatColumn(title: title2, valueLabel: valueLabel2))
        } else {
            row.addArrangedSubview(UIView())
        }
        return row
    }

    private func makeStatColumn(title: String, valueLabel: UILabel) -> UIStackView {
        let titleLabel = UILabel()
        titleLabel.text = title
        titleLabel.font = .systemFont(ofSize: 13, weight: .regular)
        titleLabel.textColor = .secondaryLabel

        let stack = UIStackView(arrangedSubviews: [titleLabel, valueLabel])
        stack.axis = .vertical
        stack.spacing = 2
        return stack
    }

    private static func makeStatValueLabel() -> UILabel {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 16, weight: .semibold)
        label.textColor = .label
        label.text = "—"
        return label
    }

    @objc
    private func handleWatchlistTap() {
        presenter?.didTapWatchlistToggle()
    }

    @objc
    private func handleBuy() {
        presenter?.didTapBuy()
    }

    @objc
    private func handleSell() {
        presenter?.didTapSell()
    }
}

extension DetailViewController: TradeSheetViewControllerDelegate {
    func tradeSheetDidComplete(_ sheet: TradeSheetViewController) {
        presenter?.didCompleteTrade()
    }
}

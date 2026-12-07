import UIKit

protocol TradeSheetViewControllerDelegate: AnyObject {
    func tradeSheetDidComplete(_ sheet: TradeSheetViewController)
}

final class TradeSheetViewController: UIViewController {
    weak var delegate: TradeSheetViewControllerDelegate?

    private let side: TradeSide
    private let symbol: String
    private let companyName: String
    private let price: Double
    private let availableCash: Double
    private let ownedShares: Double
    private let repository: PortfolioRepository

    private let titleLabel = UILabel()
    private let priceLabel = UILabel()
    private let sharesField = UITextField()
    private let stepper = UIStepper()
    private let estimateLabel = UILabel()
    private let errorLabel = UILabel()
    private let confirmButton = UIButton(type: .system)
    private let cashHintLabel = UILabel()

    private lazy var currencyFormatter: NumberFormatter = {
        let formatter = NumberFormatter()
        formatter.numberStyle = .currency
        formatter.currencyCode = "USD"
        return formatter
    }()

    init(
        side: TradeSide,
        symbol: String,
        companyName: String,
        price: Double,
        availableCash: Double,
        ownedShares: Double,
        repository: PortfolioRepository = CoreDataPortfolioRepository()
    ) {
        self.side = side
        self.symbol = symbol
        self.companyName = companyName
        self.price = price
        self.availableCash = availableCash
        self.ownedShares = ownedShares
        self.repository = repository
        super.init(nibName: nil, bundle: nil)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        if let sheet = sheetPresentationController {
            sheet.detents = [.medium(), .large()]
            sheet.prefersGrabberVisible = true
        }
        layout()
        configureInitialState()
        updateEstimate()
    }

    private func configureInitialState() {
        titleLabel.text = "\(side.title) \(symbol)"
        titleLabel.font = .systemFont(ofSize: 22, weight: .bold)

        priceLabel.text = "Price \(currencyFormatter.string(from: NSNumber(value: price)) ?? "—") · \(companyName)"
        priceLabel.font = .systemFont(ofSize: 14)
        priceLabel.textColor = .secondaryLabel
        priceLabel.numberOfLines = 0

        sharesField.keyboardType = .decimalPad
        sharesField.borderStyle = .roundedRect
        sharesField.placeholder = "Shares"
        sharesField.text = side == .buy ? "1" : (ownedShares > 0 ? "1" : "0")
        sharesField.addTarget(self, action: #selector(sharesChanged), for: .editingChanged)

        stepper.minimumValue = 0
        stepper.maximumValue = side == .sell ? max(ownedShares, 1) : 10_000
        stepper.stepValue = 1
        stepper.value = Double(sharesField.text ?? "1") ?? 1
        stepper.addTarget(self, action: #selector(stepperChanged), for: .valueChanged)

        estimateLabel.font = .monospacedDigitSystemFont(ofSize: 17, weight: .semibold)
        errorLabel.font = .systemFont(ofSize: 13, weight: .regular)
        errorLabel.textColor = .systemRed
        errorLabel.numberOfLines = 0
        errorLabel.isHidden = true

        cashHintLabel.font = .systemFont(ofSize: 13)
        cashHintLabel.textColor = .secondaryLabel
        cashHintLabel.numberOfLines = 0
        cashHintLabel.text = side == .buy
            ? "Cash available: \(currencyFormatter.string(from: NSNumber(value: availableCash)) ?? "—")"
            : "Shares owned: \(ownedShares.formatted())"

        var config = UIButton.Configuration.filled()
        config.title = "Confirm \(side.title)"
        config.cornerStyle = .medium
        config.baseBackgroundColor = side == .buy ? .systemGreen : .systemOrange
        confirmButton.configuration = config
        confirmButton.addTarget(self, action: #selector(confirmTapped), for: .touchUpInside)
    }

    private func layout() {
        let stack = UIStackView(arrangedSubviews: [
            titleLabel,
            priceLabel,
            sharesRow(),
            estimateLabel,
            cashHintLabel,
            errorLabel,
            confirmButton
        ])
        stack.axis = .vertical
        stack.spacing = 14
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)

        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            stack.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            stack.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }

    private func sharesRow() -> UIStackView {
        let label = UILabel()
        label.text = "Shares"
        label.font = .systemFont(ofSize: 15, weight: .medium)

        let row = UIStackView(arrangedSubviews: [label, sharesField, stepper])
        row.axis = .horizontal
        row.spacing = 10
        row.alignment = .center
        sharesField.widthAnchor.constraint(equalToConstant: 96).isActive = true
        return row
    }

    private var parsedShares: Double {
        Double(sharesField.text ?? "") ?? 0
    }

    private func updateEstimate() {
        let shares = parsedShares
        let total = shares * price
        estimateLabel.text = "Estimated total: \(currencyFormatter.string(from: NSNumber(value: total)) ?? "—")"
        validate(showErrors: false)
    }

    @discardableResult
    private func validate(showErrors: Bool) -> Bool {
        let shares = parsedShares
        do {
            guard shares > 0 else { throw TradeError.invalidShares }
            switch side {
            case .buy:
                let cost = shares * price
                guard cost <= availableCash + 0.000_001 else {
                    throw TradeError.insufficientCash(needed: cost, available: availableCash)
                }
            case .sell:
                guard shares <= ownedShares + 0.000_001 else {
                    throw TradeError.insufficientShares(owned: ownedShares)
                }
            }
            errorLabel.isHidden = true
            errorLabel.text = nil
            confirmButton.isEnabled = true
            return true
        } catch {
            if showErrors {
                errorLabel.text = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
                errorLabel.isHidden = false
            }
            confirmButton.isEnabled = false
            return false
        }
    }

    @objc
    private func sharesChanged() {
        if let value = Double(sharesField.text ?? "") {
            stepper.value = min(max(value, stepper.minimumValue), stepper.maximumValue)
        }
        updateEstimate()
        validate(showErrors: true)
    }

    @objc
    private func stepperChanged() {
        sharesField.text = stepper.value.formatted()
        updateEstimate()
        validate(showErrors: true)
    }

    @objc
    private func confirmTapped() {
        guard validate(showErrors: true) else { return }
        do {
            try repository.executeTrade(
                side: side,
                symbol: symbol,
                shares: parsedShares,
                price: price
            )
            dismiss(animated: true) { [weak self] in
                guard let self else { return }
                self.delegate?.tradeSheetDidComplete(self)
            }
        } catch {
            errorLabel.text = (error as? LocalizedError)?.errorDescription ?? error.localizedDescription
            errorLabel.isHidden = false
        }
    }
}

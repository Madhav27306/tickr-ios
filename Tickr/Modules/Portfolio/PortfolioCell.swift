import UIKit

final class PortfolioCell: UITableViewCell {
    static let reuseIdentifier = "PortfolioCell"

    private let symbolLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let metaLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 13, weight: .regular)
        label.textColor = .secondaryLabel
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let valueLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 17, weight: .semibold)
        label.textAlignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let pnlLabel: UILabel = {
        let label = UILabel()
        label.font = .monospacedDigitSystemFont(ofSize: 13, weight: .medium)
        label.textAlignment = .right
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)
        selectionStyle = .none
        setup()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(with row: PortfolioRowViewModel) {
        symbolLabel.text = row.symbol
        metaLabel.text = "\(row.sharesText) sh · Avg \(row.avgCostText)"
        valueLabel.text = row.marketValueText
        pnlLabel.text = row.pnlText

        if row.isProfit {
            pnlLabel.textColor = .systemGreen
        } else if row.isLoss {
            pnlLabel.textColor = .systemRed
        } else {
            pnlLabel.textColor = .secondaryLabel
        }
    }

    private func setup() {
        let left = UIStackView(arrangedSubviews: [symbolLabel, metaLabel])
        left.axis = .vertical
        left.spacing = 2
        left.translatesAutoresizingMaskIntoConstraints = false

        let right = UIStackView(arrangedSubviews: [valueLabel, pnlLabel])
        right.axis = .vertical
        right.spacing = 2
        right.alignment = .trailing
        right.translatesAutoresizingMaskIntoConstraints = false

        contentView.addSubview(left)
        contentView.addSubview(right)

        NSLayoutConstraint.activate([
            left.leadingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.leadingAnchor),
            left.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),
            left.trailingAnchor.constraint(lessThanOrEqualTo: right.leadingAnchor, constant: -12),

            right.trailingAnchor.constraint(equalTo: contentView.layoutMarginsGuide.trailingAnchor),
            right.centerYAnchor.constraint(equalTo: contentView.centerYAnchor),

            contentView.heightAnchor.constraint(greaterThanOrEqualToConstant: 68)
        ])
    }
}

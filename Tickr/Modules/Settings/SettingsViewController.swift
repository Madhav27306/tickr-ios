import UIKit

final class SettingsViewController: UIViewController, SettingsViewProtocol {
    var presenter: SettingsPresenterProtocol?

    private let titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Market Data"
        label.font = .systemFont(ofSize: 22, weight: .bold)
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private let subtitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Choose Mock random-walk quotes or Live quotes from Stooq. Default is Mock."
        label.font = .systemFont(ofSize: 14)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    private lazy var segmentedControl: UISegmentedControl = {
        let control = UISegmentedControl(items: MarketDataMode.allCases.map(\.title))
        control.translatesAutoresizingMaskIntoConstraints = false
        control.addTarget(self, action: #selector(modeChanged), for: .valueChanged)
        return control
    }()

    private let noteLabel: UILabel = {
        let label = UILabel()
        label.text = "Live mode polls https://stooq.com/q/l/ every 3 seconds. Restart streaming screens (or switch tabs) after changing the source."
        label.font = .systemFont(ofSize: 13)
        label.textColor = .secondaryLabel
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        return label
    }()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        navigationItem.title = "Settings"
        layout()
        presenter?.viewDidLoad()
    }

    func render(mode: MarketDataMode) {
        let index = MarketDataMode.allCases.firstIndex(of: mode) ?? 0
        segmentedControl.selectedSegmentIndex = index
    }

    private func layout() {
        view.addSubview(titleLabel)
        view.addSubview(subtitleLabel)
        view.addSubview(segmentedControl)
        view.addSubview(noteLabel)

        NSLayoutConstraint.activate([
            titleLabel.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 24),
            titleLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            titleLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),

            subtitleLabel.topAnchor.constraint(equalTo: titleLabel.bottomAnchor, constant: 8),
            subtitleLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            subtitleLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),

            segmentedControl.topAnchor.constraint(equalTo: subtitleLabel.bottomAnchor, constant: 20),
            segmentedControl.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            segmentedControl.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor),

            noteLabel.topAnchor.constraint(equalTo: segmentedControl.bottomAnchor, constant: 16),
            noteLabel.leadingAnchor.constraint(equalTo: view.layoutMarginsGuide.leadingAnchor),
            noteLabel.trailingAnchor.constraint(equalTo: view.layoutMarginsGuide.trailingAnchor)
        ])
    }

    @objc
    private func modeChanged() {
        let index = segmentedControl.selectedSegmentIndex
        guard MarketDataMode.allCases.indices.contains(index) else { return }
        presenter?.didSelectMode(MarketDataMode.allCases[index])
    }
}

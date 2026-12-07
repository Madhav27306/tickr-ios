import Foundation

protocol SymbolDirectoryProtocol {
    var allSymbols: [DirectorySymbol] { get }
    func search(query: String) -> [DirectorySymbol]
    func symbol(for ticker: String) -> DirectorySymbol?
}

final class SymbolDirectory: SymbolDirectoryProtocol {
    static let shared = SymbolDirectory()

    let allSymbols: [DirectorySymbol]

    init(bundle: Bundle = .main) {
        if let url = bundle.url(forResource: "SymbolDirectory", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode([DirectorySymbol].self, from: data) {
            allSymbols = decoded.sorted { $0.symbol < $1.symbol }
        } else {
            allSymbols = []
            assertionFailure("SymbolDirectory.json missing from bundle")
        }
    }

    func search(query: String) -> [DirectorySymbol] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return allSymbols }

        let needle = trimmed.lowercased()
        return allSymbols.filter { entry in
            entry.symbol.lowercased().contains(needle)
                || entry.companyName.lowercased().contains(needle)
                || entry.sector.lowercased().contains(needle)
        }
    }

    func symbol(for ticker: String) -> DirectorySymbol? {
        let upper = ticker.uppercased()
        return allSymbols.first { $0.symbol.uppercased() == upper }
    }
}

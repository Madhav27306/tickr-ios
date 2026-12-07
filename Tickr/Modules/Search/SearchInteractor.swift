import Foundation

final class SearchInteractor: SearchInteractorProtocol {
    weak var presenter: SearchInteractorOutputProtocol?

    private let directory: SymbolDirectoryProtocol

    init(directory: SymbolDirectoryProtocol = SymbolDirectory.shared) {
        self.directory = directory
    }

    func search(query: String) -> [DirectorySymbol] {
        directory.search(query: query)
    }
}

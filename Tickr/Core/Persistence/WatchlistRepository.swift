import Foundation
import CoreData

protocol WatchlistRepository {
    func fetchWatchedSymbols() throws -> [StockSymbol]
    func addSymbol(_ symbol: StockSymbol) throws
    func deleteSymbol(_ symbol: String) throws
    func isWatched(_ symbol: String) throws -> Bool
    func seedDefaultSymbolsIfNeeded() throws
}

final class CoreDataWatchlistRepository: WatchlistRepository {
    private let persistence: PersistenceController
    private let defaults: UserDefaults
    private let seededKey = "tickr.hasSeededWatchlist"

    private let defaultSeeds: [StockSymbol] = [
        StockSymbol(symbol: "AAPL", companyName: "Apple Inc."),
        StockSymbol(symbol: "NVDA", companyName: "NVIDIA Corporation")
    ]

    init(
        persistence: PersistenceController = .shared,
        defaults: UserDefaults = .standard
    ) {
        self.persistence = persistence
        self.defaults = defaults
    }

    func fetchWatchedSymbols() throws -> [StockSymbol] {
        let request = WatchedSymbol.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "addedAt", ascending: true),
            NSSortDescriptor(key: "symbol", ascending: true)
        ]

        let results = try persistence.viewContext.fetch(request)
        return results.compactMap { entity in
            guard let symbol = entity.symbol, !symbol.isEmpty else { return nil }
            return StockSymbol(
                symbol: symbol,
                companyName: entity.companyName ?? symbol
            )
        }
    }

    func addSymbol(_ symbol: StockSymbol) throws {
        let context = persistence.viewContext
        let request = WatchedSymbol.fetchRequest()
        request.predicate = NSPredicate(format: "symbol == %@", symbol.symbol)
        request.fetchLimit = 1

        if try context.fetch(request).first != nil {
            return
        }

        let entity = WatchedSymbol(context: context)
        entity.symbol = symbol.symbol
        entity.companyName = symbol.companyName
        entity.addedAt = Date()
        try context.save()
    }

    func deleteSymbol(_ symbol: String) throws {
        let context = persistence.viewContext
        let request = WatchedSymbol.fetchRequest()
        request.predicate = NSPredicate(format: "symbol == %@", symbol)

        let matches = try context.fetch(request)
        matches.forEach(context.delete)
        if context.hasChanges {
            try context.save()
        }
    }

    func isWatched(_ symbol: String) throws -> Bool {
        let request = WatchedSymbol.fetchRequest()
        request.predicate = NSPredicate(format: "symbol == %@", symbol)
        request.fetchLimit = 1
        return try persistence.viewContext.fetch(request).first != nil
    }

    func seedDefaultSymbolsIfNeeded() throws {
        guard defaults.bool(forKey: seededKey) == false else { return }

        for symbol in defaultSeeds {
            try addSymbol(symbol)
        }

        defaults.set(true, forKey: seededKey)
    }
}

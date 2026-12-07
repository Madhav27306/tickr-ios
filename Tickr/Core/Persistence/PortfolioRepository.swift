import Foundation
import CoreData

enum TradeError: LocalizedError, Equatable {
    case invalidShares
    case insufficientCash(needed: Double, available: Double)
    case insufficientShares(owned: Double)
    case missingPrice
    case persistence(String)

    var errorDescription: String? {
        switch self {
        case .invalidShares:
            return "Enter a share quantity greater than zero."
        case .insufficientCash(let needed, let available):
            return String(
                format: "Not enough cash. Need $%.2f, have $%.2f.",
                needed,
                available
            )
        case .insufficientShares(let owned):
            return String(format: "You only own %.4g shares.", owned)
        case .missingPrice:
            return "Price unavailable. Try again."
        case .persistence(let message):
            return message
        }
    }
}

protocol PortfolioRepository {
    func ensureAccount() throws
    func cashBalance() throws -> Double
    func fetchPositions() throws -> [PaperPosition]
    func position(for symbol: String) throws -> PaperPosition?
    func executeTrade(
        side: TradeSide,
        symbol: String,
        shares: Double,
        price: Double
    ) throws
}

final class CoreDataPortfolioRepository: PortfolioRepository {
    static let startingCash: Double = 100_000
    private let accountId = "default"
    private let persistence: PersistenceController

    init(persistence: PersistenceController = .shared) {
        self.persistence = persistence
    }

    func ensureAccount() throws {
        _ = try accountEntity()
        if persistence.viewContext.hasChanges {
            try persistence.viewContext.save()
        }
    }

    func cashBalance() throws -> Double {
        try accountEntity().cashBalance
    }

    func fetchPositions() throws -> [PaperPosition] {
        let request = Position.fetchRequest()
        request.sortDescriptors = [
            NSSortDescriptor(key: "openedAt", ascending: true),
            NSSortDescriptor(key: "symbol", ascending: true)
        ]
        let results = try persistence.viewContext.fetch(request)
        return results.compactMap { entity in
            guard let symbol = entity.symbol, entity.shares > 0 else { return nil }
            return PaperPosition(
                symbol: symbol,
                shares: entity.shares,
                avgCost: entity.avgCost,
                openedAt: entity.openedAt
            )
        }
    }

    func position(for symbol: String) throws -> PaperPosition? {
        try fetchPositions().first { $0.symbol.uppercased() == symbol.uppercased() }
    }

    func executeTrade(
        side: TradeSide,
        symbol: String,
        shares: Double,
        price: Double
    ) throws {
        guard shares > 0 else { throw TradeError.invalidShares }
        guard price > 0 else { throw TradeError.missingPrice }

        let context = persistence.viewContext
        let account = try accountEntity()
        let ticker = symbol.uppercased()
        let existing = try positionEntity(for: ticker)

        switch side {
        case .buy:
            let cost = shares * price
            guard cost <= account.cashBalance + 0.000_001 else {
                throw TradeError.insufficientCash(needed: cost, available: account.cashBalance)
            }

            if let existing {
                let totalShares = existing.shares + shares
                let weighted = ((existing.shares * existing.avgCost) + (shares * price)) / totalShares
                existing.shares = totalShares
                existing.avgCost = weighted
            } else {
                let position = Position(context: context)
                position.symbol = ticker
                position.shares = shares
                position.avgCost = price
                position.openedAt = Date()
            }
            account.cashBalance -= cost

        case .sell:
            guard let existing else {
                throw TradeError.insufficientShares(owned: 0)
            }
            guard shares <= existing.shares + 0.000_001 else {
                throw TradeError.insufficientShares(owned: existing.shares)
            }

            let proceeds = shares * price
            let remaining = existing.shares - shares
            if remaining <= 0.000_001 {
                context.delete(existing)
            } else {
                existing.shares = remaining
            }
            account.cashBalance += proceeds
        }

        do {
            try context.save()
        } catch {
            context.rollback()
            throw TradeError.persistence(error.localizedDescription)
        }
    }

    private func accountEntity() throws -> PaperAccount {
        let request = PaperAccount.fetchRequest()
        request.predicate = NSPredicate(format: "accountId == %@", accountId)
        request.fetchLimit = 1

        if let existing = try persistence.viewContext.fetch(request).first {
            return existing
        }

        let account = PaperAccount(context: persistence.viewContext)
        account.accountId = accountId
        account.cashBalance = Self.startingCash
        return account
    }

    private func positionEntity(for symbol: String) throws -> Position? {
        let request = Position.fetchRequest()
        request.predicate = NSPredicate(format: "symbol == %@", symbol)
        request.fetchLimit = 1
        return try persistence.viewContext.fetch(request).first
    }
}

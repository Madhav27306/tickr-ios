import Foundation

struct DirectorySymbol: Codable, Equatable, Hashable {
    let symbol: String
    let companyName: String
    let sector: String

    var asStockSymbol: StockSymbol {
        StockSymbol(symbol: symbol, companyName: companyName)
    }
}

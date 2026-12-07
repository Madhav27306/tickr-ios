import Foundation
import RxSwift

/// Live quotes from Stooq's free CSV endpoint.
/// Example: https://stooq.com/q/l/?s=aapl.us&f=sd2t2ohlcv&h&e=csv
final class LiveMarketDataService: MarketDataService {
    static let shared = LiveMarketDataService()

    private let session: URLSession
    private let scheduler: SchedulerType
    private let lock = NSLock()
    private var histories: [String: [PricePoint]] = [:]
    private var latestStats: [String: SymbolStats] = [:]
    private var latestQuotes: [String: Quote] = [:]

    init(
        session: URLSession = .shared,
        scheduler: SchedulerType = MainScheduler.instance
    ) {
        self.session = session
        self.scheduler = scheduler
    }

    func quoteStream(for symbols: [String]) -> Observable<Quote> {
        let unique = Array(Set(symbols.map { $0.uppercased() }.filter { !$0.isEmpty })).sorted()
        guard !unique.isEmpty else { return .empty() }

        let poll = Observable<Int>
            .timer(.seconds(0), period: .seconds(3), scheduler: scheduler)
            .flatMapLatest { [weak self] _ -> Observable<Quote> in
                guard let self else { return .empty() }
                return self.fetchQuotes(for: unique)
                    .asObservable()
                    .flatMap { Observable.from($0) }
                    .catch { error in
                        Observable.error(error)
                    }
            }

        return poll
    }

    func priceHistory(for symbol: String) -> [PricePoint] {
        lock.lock()
        defer { lock.unlock() }
        let key = symbol.uppercased()
        if let history = histories[key], !history.isEmpty {
            return history
        }
        if let quote = latestQuotes[key] {
            return [PricePoint(timestamp: quote.timestamp, price: quote.price)]
        }
        return []
    }

    func stats(for symbol: String) -> SymbolStats {
        lock.lock()
        defer { lock.unlock() }
        let key = symbol.uppercased()
        if let stats = latestStats[key] {
            return stats
        }
        if let quote = latestQuotes[key] {
            return SymbolStats(
                open: quote.previousClose,
                high: quote.price,
                low: quote.price,
                previousClose: quote.previousClose,
                volume: 0
            )
        }
        return SymbolStats(open: 0, high: 0, low: 0, previousClose: 0, volume: 0)
    }

    private func fetchQuotes(for symbols: [String]) -> Single<[Quote]> {
        Single.create { [weak self] single in
            guard let self else {
                single(.failure(LiveMarketDataError.unavailable))
                return Disposables.create()
            }

            let stooqSymbols = symbols.map(Self.stooqSymbol(for:))
            var components = URLComponents(string: "https://stooq.com/q/l/")!
            components.queryItems = [
                URLQueryItem(name: "s", value: stooqSymbols.joined(separator: ",")),
                URLQueryItem(name: "f", value: "sd2t2ohlcv"),
                URLQueryItem(name: "h", value: ""),
                URLQueryItem(name: "e", value: "csv")
            ]

            guard let url = components.url else {
                single(.failure(LiveMarketDataError.invalidURL))
                return Disposables.create()
            }

            var request = URLRequest(url: url)
            request.setValue("text/csv,text/plain,*/*", forHTTPHeaderField: "Accept")
            request.setValue(
                "Mozilla/5.0 (iPhone; CPU iPhone OS 17_0 like Mac OS X) AppleWebKit/605.1.15",
                forHTTPHeaderField: "User-Agent"
            )

            let task = self.session.dataTask(with: request) { data, response, error in
                if let error {
                    single(.failure(error))
                    return
                }
                guard let data,
                      let http = response as? HTTPURLResponse,
                      (200..<300).contains(http.statusCode),
                      let body = String(data: data, encoding: .utf8),
                      !body.lowercased().contains("<html") else {
                    single(.failure(LiveMarketDataError.badResponse))
                    return
                }

                do {
                    let quotes = try self.parseCSV(body, requested: symbols)
                    single(.success(quotes))
                } catch {
                    single(.failure(error))
                }
            }
            task.resume()
            return Disposables.create { task.cancel() }
        }
    }

    private func parseCSV(_ csv: String, requested: [String]) throws -> [Quote] {
        let lines = csv
            .split(whereSeparator: \.isNewline)
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        guard lines.count >= 2 else { throw LiveMarketDataError.emptyPayload }

        let header = lines[0].lowercased()
        guard header.contains("symbol") else { throw LiveMarketDataError.emptyPayload }

        var quotes: [Quote] = []
        for line in lines.dropFirst() {
            let cols = line.split(separator: ",", omittingEmptySubsequences: false).map(String.init)
            guard cols.count >= 8 else { continue }

            let stooqSymbol = cols[0]
            let open = Double(cols[3]) ?? 0
            let high = Double(cols[4]) ?? open
            let low = Double(cols[5]) ?? open
            let close = Double(cols[6]) ?? open
            let volume = Double(cols[7]) ?? 0
            let appSymbol = Self.appSymbol(fromStooq: stooqSymbol) ?? requested.first {
                Self.stooqSymbol(for: $0).caseInsensitiveCompare(stooqSymbol) == .orderedSame
            }

            guard let appSymbol else { continue }
            let quote = Quote(
                symbol: appSymbol.uppercased(),
                price: close,
                previousClose: open,
                timestamp: Date()
            )
            quotes.append(quote)

            lock.lock()
            latestQuotes[quote.symbol] = quote
            latestStats[quote.symbol] = SymbolStats(
                open: open,
                high: high,
                low: low,
                previousClose: open,
                volume: volume
            )
            var history = histories[quote.symbol] ?? []
            history.append(PricePoint(timestamp: quote.timestamp, price: quote.price))
            if history.count > 78 {
                history.removeFirst(history.count - 78)
            }
            histories[quote.symbol] = history
            lock.unlock()
        }

        guard !quotes.isEmpty else { throw LiveMarketDataError.emptyPayload }
        return quotes
    }

    static func stooqSymbol(for ticker: String) -> String {
        switch ticker.uppercased() {
        case "BTC":
            return "btcusd"
        case "ETH":
            return "ethusd"
        case "BRK.B":
            return "brk-b.us"
        default:
            return "\(ticker.lowercased()).us"
        }
    }

    static func appSymbol(fromStooq symbol: String) -> String? {
        let lower = symbol.lowercased()
        if lower == "btcusd" || lower == "btc.v" { return "BTC" }
        if lower == "ethusd" || lower == "eth.v" { return "ETH" }
        if lower.hasSuffix(".us") {
            let trimmed = String(lower.dropLast(3)).replacingOccurrences(of: "-", with: ".").uppercased()
            return trimmed
        }
        return symbol.uppercased()
    }
}

enum LiveMarketDataError: LocalizedError {
    case invalidURL
    case badResponse
    case emptyPayload
    case unavailable

    var errorDescription: String? {
        switch self {
        case .invalidURL: return "Invalid Stooq URL."
        case .badResponse: return "Stooq returned an unexpected response."
        case .emptyPayload: return "Stooq returned no quote rows."
        case .unavailable: return "Live market data is unavailable."
        }
    }
}

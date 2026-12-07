# Tickr

Tickr is an iOS **stock watchlist** and **paper-portfolio** tracker. Follow symbols, review live or mock quotes, search a bundled directory, inspect detail charts, and practice buys/sells against a $100,000 paper cash balance — no real brokerage required.

## Features

- **Watchlist** — seeded with AAPL + NVDA; swipe to delete; pull to refresh; in-place price ticks (green/red day change)
- **Search** — RxSwift-debounced `UISearchController` over ~100 bundled symbols (S&P subset + BTC/ETH)
- **Detail** — live quote, Core Graphics intraday chart, session stats, Add/Remove watchlist, Buy/Sell trade sheet
- **Portfolio** — paper cash, Core Data positions, reactive market value + P&L as quotes tick
- **Settings** — toggle **Mock** vs **Live (Stooq)** market data (persisted in `UserDefaults`, default Mock)
- **Paper trading** — weighted-average cost on buys; positions removed at zero shares; cash updated transactionally

## Stack

- **Swift** + **UIKit** (programmatic Auto Layout — no storyboards, no SwiftUI)
- **RxSwift / RxCocoa / RxRelay** (Swift Package Manager)
- **Core Data** (`WatchedSymbol`, `Position`, `PriceSnapshot`, `PaperAccount`)
- **XcodeGen** (`project.yml`) for the `.xcodeproj`
- **XCTest** interactor unit tests (RxSwift linked only into the app target)

## Architecture (VIPER)

```
┌────────────┐  user events   ┌────────────┐  requests   ┌──────────────┐
│    View    │ ─────────────► │ Presenter  │ ──────────► │ Interactor   │
│ (UIKit VC) │ ◄───────────── │ (Drivers)  │ ◄────────── │ (use cases)  │
└────────────┘   view models  └────────────┘   results   └──────┬───────┘
       ▲                         │                              │
       │                         ▼                              ▼
       │                   ┌────────────┐              ┌────────────────┐
       └──── push/modal ── │   Router   │              │ Entities / I/O │
                           └────────────┘              │ Models, Core   │
                                                       │ Data, Market   │
                                                       │ DataService    │
                                                       └────────────────┘
```

| Layer | Responsibility |
| --- | --- |
| **View** | UIKit view controllers; binds Rx `Driver`s; forwards actions |
| **Interactor** | Business rules, repositories, market-data subscription |
| **Presenter** | Maps domain → row/detail view-models; exposes `Driver`s |
| **Entity** | `Tickr/Models` + Core Data entities |
| **Router** | Module assembly + navigation (push Search/Detail, present Trade sheet) |

Tabs: **Watchlist** | **Portfolio** | **Settings**. Search and Detail remain pushes from the Watchlist navigation stack.

`MarketDataService` is implemented by `MockMarketDataService` (random walk) and `LiveMarketDataService` (Stooq CSV). Settings picks the implementation via `MarketDataSettings`.

## Project layout

```
Tickr/
  App/                 # AppDelegate, SceneDelegate, MainTabBarController
  Core/
    Networking/        # MarketDataService, Mock/Live, SymbolDirectory
    Persistence/       # PersistenceController, repositories, .xcdatamodeld
  Modules/
    Watchlist/
    Search/
    Detail/
    Portfolio/
    Settings/
  Models/
  Resources/           # Assets + SymbolDirectory.json
TickrTests/            # Interactor unit tests (host app supplies RxSwift)
```

## Setup

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen): `brew install xcodegen`
2. From the repo root:

```bash
xcodegen generate
open Tickr.xcodeproj
```

3. Build / test from the CLI:

```bash
xcodebuild -scheme Tickr -destination 'platform=iOS Simulator,name=iPhone 16' build
xcodebuild -scheme Tickr -destination 'platform=iOS Simulator,name=iPhone 16' test
```

Live mode uses `https://stooq.com/q/l/?s=aapl.us&f=sd2t2ohlcv&h&e=csv` (symbols mapped to Stooq tickers such as `aapl.us`, `btcusd`). Network access and Stooq availability are required for Live quotes.

## Screenshots

| Watchlist | Search | Detail |
| --- | --- | --- |
| ![Watchlist](docs/screenshots/watchlist.png) | ![Search](docs/screenshots/search.png) | ![Detail](docs/screenshots/detail.png) |

| Portfolio | Trade sheet | Settings |
| --- | --- | --- |
| ![Portfolio](docs/screenshots/portfolio.png) | ![Trade](docs/screenshots/trade.png) | ![Settings](docs/screenshots/settings.png) |

> Placeholders — drop PNGs into `docs/screenshots/` with the filenames above.

## License

Private / personal project unless otherwise noted.

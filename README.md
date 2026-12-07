# Tickr

Tickr is an iOS stock **watchlist** and **paper-portfolio** tracker. Follow symbols, review quotes, and practice portfolio management without real trades.

## Stack

- Swift + UIKit (programmatic UI, no storyboards / no SwiftUI)
- VIPER module architecture
- RxSwift / RxCocoa (Swift Package Manager)
- Core Data for local persistence
- XcodeGen (`project.yml`) for the `.xcodeproj`

## Architecture (VIPER)

Each feature lives under `Tickr/Modules/<Feature>/` and follows VIPER:

| Layer | Responsibility |
| --- | --- |
| **View** | UIKit view controllers; forwards user actions to the Presenter |
| **Interactor** | Business logic and data access (networking / persistence) |
| **Presenter** | Formats Interactor output for the View; owns presentation flow |
| **Entity** | Shared models under `Tickr/Models/` plus Core Data entities |
| **Router** | Builds the module and handles navigation |

Phase 0 ships empty VIPER placeholders for Watchlist, Search, Detail, Portfolio, and Settings. The app launches into the Watchlist module via `SceneDelegate`.

## Project layout

```
Tickr/
  App/                 # AppDelegate, SceneDelegate, Info.plist
  Core/
    Networking/        # Network client stub
    Persistence/       # PersistenceController + Core Data model
  Modules/
    Watchlist/
    Search/
    Detail/
    Portfolio/
    Settings/
  Models/
  Resources/           # Asset catalog
```

### Core Data entities

- `WatchedSymbol` — `symbol`, `companyName`, `addedAt`
- `Position` — `symbol`, `shares`, `avgCost`, `openedAt`
- `PriceSnapshot` — `symbol`, `price`, `timestamp`

## Setup

1. Install [XcodeGen](https://github.com/yonaskolb/XcodeGen) (`brew install xcodegen`).
2. From the repo root: `xcodegen generate`
3. Open `Tickr.xcodeproj` in Xcode, or build from the CLI:

```bash
xcodebuild -scheme Tickr -destination 'platform=iOS Simulator,name=iPhone 16' build
```

## License

Private / personal project unless otherwise noted.

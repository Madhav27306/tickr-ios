import Foundation
import RxSwift

/// Placeholder networking surface for Phase 0. Feature modules will extend this later.
protocol NetworkClientProtocol {
    func get(path: String) -> Single<Data>
}

final class NetworkClient: NetworkClientProtocol {
    func get(path: String) -> Single<Data> {
        Single.error(NetworkClientError.notImplemented)
    }
}

enum NetworkClientError: Error {
    case notImplemented
}

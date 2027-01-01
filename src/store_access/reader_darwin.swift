import Foundation
import StoreKit

// Keep these values in sync with store_access.Status and Operation.
enum StoreAccessStatus: Int32, Sendable {
    case unavailable = 0, notEntitled, unverified, wrongApp, entitled
    case cancelled, pending, changed, stopped
}

private enum Operation: Int32 {
    case read, purchase, restore, watch
}

struct StoreAccessConfig: Sendable {
    let bundleID: String
    let appID: UInt64
    let productID: String

    func matchesApp(bundleID: String, appID: UInt64?, production: Bool) -> Bool {
        production && bundleID == self.bundleID && appID == self.appID
    }

    func matchesPurchase(bundleID: String, productID: String, production: Bool,
                         nonConsumable: Bool, revoked: Bool) -> Bool {
        production && nonConsumable && !revoked &&
            bundleID == self.bundleID && productID == self.productID
    }
}

@available(macOS 13.0, *)
private extension StoreAccessConfig {
    func matches(_ purchase: Transaction) -> Bool {
        matchesPurchase(bundleID: purchase.appBundleID, productID: purchase.productID,
                        production: purchase.environment == .production,
                        nonConsumable: purchase.productType == .nonConsumable,
                        revoked: purchase.revocationDate != nil)
    }

    func appFailure() async throws -> StoreAccessStatus? {
        guard case .verified(let app) = try await AppTransaction.shared else { return .unverified }
        guard matchesApp(bundleID: app.bundleID, appID: app.appID,
                         production: app.environment == .production) else { return .wrongApp }
        return nil
    }

    // Only the current snapshot can grant access. A stale update cannot finish a different purchase.
    func snapshot(finishing transaction: Transaction? = nil) async throws -> StoreAccessStatus {
        if let failure = try await appFailure() { return failure }
        var status = StoreAccessStatus.notEntitled
        for await result in Transaction.currentEntitlements {
            switch result {
            case .verified(let current):
                guard matches(current) else { continue }
                if let transaction, transaction.id == current.id, matches(transaction) {
                    await transaction.finish()
                }
                return .entitled
            case .unverified(let purchase, _):
                if purchase.productID == productID { status = .unverified }
            }
        }
        return status
    }

    func request(_ operation: Operation) async -> StoreAccessStatus {
        guard Bundle.main.bundleIdentifier == bundleID else { return .wrongApp }
        do {
            switch operation {
            case .read:
                return try await snapshot()
            case .restore:
                try await AppStore.sync()
                return try await snapshot()
            case .purchase:
                if let failure = try await appFailure() { return failure }
                let products = try await Product.products(for: [productID])
                guard let product = products.first(where: { $0.id == productID && $0.type == .nonConsumable })
                else { return .unavailable }
                switch try await product.purchase() {
                case .success(.verified(let transaction)):
                    guard matches(transaction) else { return .notEntitled }
                    return try await snapshot(finishing: transaction)
                case .success(.unverified):
                    return .unverified
                case .userCancelled:
                    return .cancelled
                case .pending:
                    return .pending
                @unknown default:
                    return .unavailable
                }
            case .watch:
                return .unavailable
            }
        } catch StoreKitError.userCancelled {
            return .cancelled
        } catch {
            return .unavailable
        }
    }

    func observe(_ send: @Sendable (StoreAccessStatus) -> Void) async {
        guard Bundle.main.bundleIdentifier == bundleID, !Task.isCancelled else { return }
        for await result in Transaction.updates {
            if Task.isCancelled { break }
            // Refunds and failed verification also invalidate the previous snapshot.
            guard result.unsafePayloadValue.productID == productID else { continue }
            if case .verified(let transaction) = result, matches(transaction) {
                _ = try? await snapshot(finishing: transaction)
            }
            if !Task.isCancelled { send(.changed) }
        }
    }
}

// Registration and removal share one lock. Only the listener calls back, even on cancellation.
final class StoreListeners: @unchecked Sendable {
    static let shared = StoreListeners()
    private let lock = NSLock()
    private var lastID: UInt64 = 0
    private var tasks: [UInt64: Task<Void, Never>] = [:]

    func start(observe: @escaping @Sendable () async -> Void,
               stopped: @escaping @Sendable () -> Void) -> UInt64 {
        lock.lock()
        defer { lock.unlock() }
        guard lastID < UInt64.max else { return 0 }
        lastID += 1
        let id = lastID
        tasks[id] = Task.detached {
            if !Task.isCancelled { await observe() }
            self.remove(id)
            stopped()
        }
        return id
    }

    @discardableResult
    private func remove(_ id: UInt64) -> Task<Void, Never>? {
        lock.lock()
        defer { lock.unlock() }
        return tasks.removeValue(forKey: id)
    }

    func stop(_ id: UInt64) {
        // Cancellation can synchronously run StoreKit cancellation handlers.
        Task.detached { self.remove(id)?.cancel() }
    }
}

@_cdecl("trame_store_access_stop")
public func trameStoreAccessStop(_ id: UInt64) {
    StoreListeners.shared.stop(id)
}

@_cdecl("trame_store_access_start")
public func trameStoreAccessStart(
    _ code: Int32, _ bundle: UnsafePointer<UInt8>?, _ bundleLength: Int, _ appID: UInt64,
    _ product: UnsafePointer<UInt8>?, _ productLength: Int,
    _ reply: (@convention(c) @Sendable (UnsafeMutableRawPointer?, Int32) -> Void)?,
    _ data: UnsafeMutableRawPointer?
) -> UInt64 {
    guard #available(macOS 13.0, *), let operation = Operation(rawValue: code),
          let reply, let bundle, let product, bundleLength > 0, productLength > 0, appID != 0,
          let bundleID = String(bytes: UnsafeBufferPointer(start: bundle, count: bundleLength), encoding: .utf8),
          let productID = String(bytes: UnsafeBufferPointer(start: product, count: productLength), encoding: .utf8)
    else { return 0 }

    let config = StoreAccessConfig(bundleID: bundleID, appID: appID, productID: productID)
    // The caller owns this address until the last reply. Swift never dereferences it.
    let address = UInt(bitPattern: data)
    let send: @Sendable (StoreAccessStatus) -> Void = { status in
        reply(UnsafeMutableRawPointer(bitPattern: address), status.rawValue)
    }
    if operation == .watch {
        return StoreListeners.shared.start(observe: { await config.observe(send) },
                                           stopped: { send(.stopped) })
    }
    Task.detached { send(await config.request(operation)) }
    return 1
}

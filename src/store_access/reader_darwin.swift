import Foundation
import StoreKit

// Keep these values in sync with store_access.Status.
enum StoreAccessStatus: Int32 {
    case unavailable = 0
    case notEntitled = 1
    case unverified = 2
    case wrongApp = 3
    case entitled = 4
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
private func readStoreAccess(_ config: StoreAccessConfig) async -> StoreAccessStatus {
    guard Bundle.main.bundleIdentifier == config.bundleID else { return .wrongApp }
    do {
        guard case .verified(let app) = try await AppTransaction.shared else { return .unverified }
        guard config.matchesApp(bundleID: app.bundleID, appID: app.appID,
                                production: app.environment == .production) else { return .wrongApp }
    } catch {
        return .unavailable
    }

    var status = StoreAccessStatus.notEntitled
    for await result in Transaction.currentEntitlements {
        switch result {
        case .verified(let purchase):
            if config.matchesPurchase(bundleID: purchase.appBundleID, productID: purchase.productID,
                                      production: purchase.environment == .production,
                                      nonConsumable: purchase.productType == .nonConsumable,
                                      revoked: purchase.revocationDate != nil) {
                return .entitled
            }
        case .unverified(let purchase, _):
            // An unverified product ID can only change the denial reason.
            if purchase.productID == config.productID { status = .unverified }
        }
    }
    return status
}

@_cdecl("trame_store_access_read")
public func trameStoreAccessRead(
    _ bundle: UnsafePointer<UInt8>?, _ bundleLength: Int, _ appID: UInt64,
    _ product: UnsafePointer<UInt8>?, _ productLength: Int,
    _ reply: (@convention(c) @Sendable (UnsafeMutableRawPointer?, Int32) -> Void)?,
    _ data: UnsafeMutableRawPointer?
) -> Int32 {
    guard #available(macOS 13.0, *), let reply, let bundle, let product,
          bundleLength > 0, productLength > 0, appID != 0,
          let bundleID = String(bytes: UnsafeBufferPointer(start: bundle, count: bundleLength), encoding: .utf8),
          let productID = String(bytes: UnsafeBufferPointer(start: product, count: productLength), encoding: .utf8)
    else { return 0 }

    let config = StoreAccessConfig(bundleID: bundleID, appID: appID, productID: productID)
    // The caller owns this address until reply. Swift does not dereference it.
    let address = UInt(bitPattern: data)
    Task.detached {
        let status = await readStoreAccess(config)
        reply(UnsafeMutableRawPointer(bitPattern: address), status.rawValue)
    }
    return 1
}

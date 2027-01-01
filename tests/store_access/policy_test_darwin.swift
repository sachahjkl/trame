import Foundation

@main
struct StoreAccessPolicyTest {
    static func main() {
        let statuses: [StoreAccessStatus] = [.unavailable, .notEntitled, .unverified, .wrongApp,
                                             .entitled, .cancelled, .pending, .changed, .stopped]
        precondition(statuses.map(\.rawValue) == Array(Int32(0)...8))

        // An open stream forces stop to cancel a live listener without contacting Apple.
        let listeners = StoreListeners()
        let ready = DispatchSemaphore(value: 0)
        let stopped = DispatchSemaphore(value: 0)
        let id = listeners.start(observe: {
            let updates = AsyncStream<Int> { continuation in
                continuation.yield(1)
            }
            for await _ in updates { ready.signal() }
            precondition(Task.isCancelled)
        }, stopped: { stopped.signal() })
        precondition(id != 0)
        precondition(ready.wait(timeout: .now() + 5) == .success)
        DispatchQueue.concurrentPerform(iterations: 8) { _ in listeners.stop(id) }
        precondition(stopped.wait(timeout: .now() + 5) == .success)

        let config = StoreAccessConfig(bundleID: "bundle", appID: 1, productID: "product")
        precondition(config.matchesApp(bundleID: "bundle", appID: 1, production: true))
        precondition(!config.matchesApp(bundleID: "other", appID: 1, production: true))
        precondition(!config.matchesApp(bundleID: "bundle", appID: 2, production: true))
        precondition(!config.matchesApp(bundleID: "bundle", appID: nil, production: true))
        precondition(!config.matchesApp(bundleID: "bundle", appID: 1, production: false))

        precondition(config.matchesPurchase(bundleID: "bundle", productID: "product",
                                            production: true, nonConsumable: true, revoked: false))
        precondition(!config.matchesPurchase(bundleID: "other", productID: "product",
                                             production: true, nonConsumable: true, revoked: false))
        precondition(!config.matchesPurchase(bundleID: "bundle", productID: "other",
                                             production: true, nonConsumable: true, revoked: false))
        precondition(!config.matchesPurchase(bundleID: "bundle", productID: "product",
                                             production: false, nonConsumable: true, revoked: false))
        precondition(!config.matchesPurchase(bundleID: "bundle", productID: "product",
                                             production: true, nonConsumable: false, revoked: false))
        precondition(!config.matchesPurchase(bundleID: "bundle", productID: "product",
                                             production: true, nonConsumable: true, revoked: true))
    }
}

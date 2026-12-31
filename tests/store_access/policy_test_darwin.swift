@main
struct StoreAccessPolicyTest {
    static func main() {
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

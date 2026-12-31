# Store access

A Mac App Store build can read one non-consumable entitlement. The direct licence path has its own proofs and policy.
The app supplies its bundle ID, numeric App Store Apple ID and product ID as build constants.

StoreKit verifies the signed app transaction and the signed purchase. The worker matches both to the expected app.
It also checks the purchase product, type, environment and revocation date. Only production proofs grant access.
The local bundle ID can reject a misconfigured bundle. It cannot grant access.

The reader takes one snapshot. It never writes a local grant or installs a transaction listener.
StoreKit omits refunded and revoked purchases from current entitlements. A fresh read can remove a previous grant.
The app owns refresh timing and reply delivery. It serializes reads and applies each completed status, including failures.

The bridge is opt-in. Swift owns the copied identifiers and runs StoreKit on a detached task.
The task sends only a status across the C ABI. The reader never runs StoreKit in a frame or waits for a read to finish.

The Apple Silicon tests check the policy in Swift and the enabled C ABI from a Formula CLI.
The CLI has no bundle ID. Its test identity forces the local bundle check to reject the read before StoreKit.
The CLI checks refusal without a reply, then waits for one `Wrong_App` reply with the original data pointer.

See [integration](../../../docs/store-access.md).

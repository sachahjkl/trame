# Store access

The build selects one store. Each store checks one durable purchase for the installed app.
Direct licences and local trials have separate records. A store failure cannot start a trial or mint a licence.
The Microsoft Store checks the package family, the app licence and the active durable add-on for the configured product.
An inactive app licence cannot confirm the absence of an add-on. It cannot start a trial.
Its purchase dialog belongs to the requesting window. A restore reads the current licence for the signed-in user.
The app supplies its bundle ID, numeric App Store Apple ID and product ID as build constants.

StoreKit verifies the signed app transaction and the signed purchase. The worker matches both to the expected app.
It also checks the purchase product, type, environment and revocation date. Only production proofs grant access.
The local bundle ID can reject a misconfigured bundle. It cannot grant access.

Only an explicit action can open a purchase dialog or request account synchronization.
After purchase or restoration, read current rights again. A successful dialog cannot grant access.
Cancellation and pending approval describe the request. They do not replace an entitlement snapshot.
Start the listener before the initial read. A change requests another read, including during an outstanding request.
Coalesce such requests and read again after the outstanding request completes.
Cancel the listener on shutdown. Keep callback data alive until the final stop notification.
StoreKit omits refunded and revoked purchases from current entitlements. A fresh read can remove a previous grant.
The app calls `store_session.refresh` on activation. `store_session` owns reply delivery so the ABI stays independent of `ui`.
One session admits one request at a time. A change marks the snapshot dirty until the next read starts.
Only a completed entitlement check can grant access. A refusal or a failed check clears a previous grant.
Cancellation and pending approval update the request result alone.

Each start creates a separate callback target. Stop detaches it before cancelling the listener.
Workers, outstanding replies and the listener retain that target independently. A late reply cannot reach a new session.
On Windows the window thread owns the WinRT apartment and starts the purchase. Registration and licence reads run on workers.
Test builds can replace the store with a manually driven double. They still deliver replies through the window queue.

The bridge is opt-in. Swift owns the copied identifiers and runs StoreKit on a detached task.
The task sends only a status across the C ABI. The reader never runs StoreKit in a frame or waits for a read to finish.

The Apple Silicon tests check the policy in Swift and the enabled C ABI from a Formula CLI.
The CLI has no bundle ID. Its test identity forces the local bundle check to reject the read before StoreKit.
The CLI checks refusal without a reply, then waits for one `Wrong_App` reply with the original data pointer.

See [integration](../../../docs/store-access.md).

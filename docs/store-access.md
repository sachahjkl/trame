# Mac App Store access

`trame:store_access` reads a snapshot of one non-consumable entitlement on macOS 13 or later.
For Windows, see [Microsoft Store access](store-access-windows.md).
Use the adapter for the distribution channel. Keep [direct licences](licence.md) and [local trials](trial.md) separate.

## Read and deliver a result

Set `store_access.Config.bundle_id`, `.app_id` and `.product_id` from the app's App Store Connect record.
Use compile-time constants. `app_id` is the numeric Apple ID of the app.

Call these functions from a worker. Each takes `(config, reply, data)`.

- `store_access.read` checks current entitlements without requesting account synchronization.
- When the user chooses Buy, call `store_access.purchase`. StoreKit presents its own confirmation sheet.
- When the user chooses Restore Purchases, call `store_access.restore`. Apple can ask the user to sign in.

`Reply` is a `proc "c" (data: rawptr, status: Status)`.
Each call copies the identifiers and returns without waiting for StoreKit. False means no callback will run.
True means the detached task calls `reply` once. The callback can run before the call returns.
Keep `data` alive until the callback. Use a [reserved UI reply](tasks.md#uitask-the-work-there-the-result-here) to post the status.
If the callback calls Formula procedures that use `context`, set a worker context before those calls.

Grant access only for `.Entitled`. `.Not_Entitled` means the current snapshot did not contain a matching grant.
`.Unverified` means a relevant proof did not pass verification. `.Wrong_App` means the app identity or app transaction environment did not match.
`.Unavailable` means StoreKit could not complete the request or the configured non-consumable was unavailable.
`.Cancelled` and `.Pending` describe the request. Keep the previous entitlement until the next read.

After purchase or synchronization, the adapter checks the current entitlement again.
It finishes a verified purchase or update only when its transaction ID matches the verified current entitlement.

## Monitor transactions

Before the initial read, call `id := store_access.watch(config, reply, data)` on a worker.
Zero means no callback will run. Each accepted listener has a unique nonzero ID.
On `.Changed`, request a new read. StoreKit omits refunded and revoked purchases from current entitlements.
Read again when the app becomes active. Serialize requests and apply each read result, including failures.
If changes arrive during a request, schedule one more read after it completes.

On shutdown, call `store_access.stop(id)`. Repeated calls are safe. The call returns without waiting for the listener.
Keep `data` alive until `.Stopped`, the single final callback. A listener can end before `watch` returns.
If the local bundle ID differs, the listener sends `.Stopped` without contacting StoreKit.

## Build and validate

Enable `--define TRAME_STORE_ACCESS=true` only when building a Mac App Store variant.
Compile `src/store_access/reader_darwin.swift` with Xcode's Swift compiler and link it into that variant.
Use the same architecture and deployment target for Formula and Swift. For example, on Apple Silicon:

```sh
xcrun swiftc -target arm64-apple-macos13.0 -parse-as-library -emit-object \
  src/store_access/reader_darwin.swift -o build/store_access.o
```

Use the Swift linker driver for the final link, with the Formula and Swift objects, StoreKit and the app's other libraries.
Without the define, macOS requests return false and `watch` returns zero. The default build has no StoreKit dependency.

On an isolated `macos-26` runner, `trame desktop_tests appkit` runs the Swift policy test and the Formula CLI ABI test.
The CLI enables `TRAME_STORE_ACCESS` and links the real Swift reader. It checks refusal without a reply for an invalid identity.
The CLI checks `.Wrong_App` for all three requests and `.Stopped` for two distinct listeners.
The Swift test cancels a simulated stream from concurrent callers. The CLI's bundle differs from the test identity.
Neither test makes StoreKit requests or needs an account.

To run the Swift policy test separately on a Mac, use these commands:

```sh
xcrun swiftc -target arm64-apple-macos13.0 \
  src/store_access/reader_darwin.swift tests/store_access/policy_test_darwin.swift \
  -framework StoreKit -o build/store-access-policy-test
./build/store-access-policy-test
```

The reader accepts only verified production app and purchase transactions. Xcode and sandbox proofs cannot grant access.
Check the production grant with a properly signed Mac App Store build, a configured non-consumable, and a production entitlement.
On the next read after StoreKit processes a refund or revocation, confirm that access is removed.

Apple references: [app transaction](https://developer.apple.com/documentation/storekit/apptransaction/shared),
[App Store Apple ID](https://developer.apple.com/documentation/storekit/apptransaction/appid),
[current entitlements](https://developer.apple.com/documentation/storekit/transaction/currententitlements),
[purchase](https://developer.apple.com/documentation/storekit/product/purchase(options:)),
[restore](https://developer.apple.com/documentation/storekit/appstore/sync()),
[finish](https://developer.apple.com/documentation/storekit/transaction/finish()),
and [transaction updates](https://developer.apple.com/documentation/storekit/transaction/updates).

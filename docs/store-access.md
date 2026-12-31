# Read Mac App Store access

`trame:store_access` reads a snapshot of one non-consumable entitlement on macOS 13 or later.
It is a separate API from [direct licences](licence.md).

## Read and deliver a result

Set `store_access.Config.bundle_id`, `.app_id` and `.product_id` from the app's App Store Connect record.
Use compile-time constants. `app_id` is the numeric Apple ID of the app.

Call `store_access.read(config, reply, data)` from a worker. `Reply` is a `proc "c" (data: rawptr, status: Status)`.
The call copies the identifiers and returns without waiting for StoreKit. False means no callback will run.
True means the detached task calls `reply` once when the read finishes. The callback can run before `read` returns.
Keep `data` alive until the callback. Use a [reserved UI reply](tasks.md#uitask-the-work-there-the-result-here) to post the status.
If the callback calls Formula procedures that use `context`, set a worker context before those calls.

Grant access only for `.Entitled`. `.Not_Entitled` means the current snapshot did not contain a matching grant.
`.Unverified` means a relevant proof did not pass verification. `.Wrong_App` means the app identity or app transaction environment did not match.
`.Unavailable` means StoreKit did not supply the app transaction.

Read at launch and again when the app becomes active. Serialize reads and replace the old status with each result.
StoreKit omits refunded and revoked transactions from its current entitlements. This reader does not monitor changes between reads.
An app that needs in-session updates can request a fresh read when StoreKit emits a transaction update.
The reader does not force a refresh with Apple. A snapshot reflects the information available to StoreKit at that time.

## Build and validate

Enable `--define TRAME_STORE_ACCESS=true` only when building a Mac App Store variant.
Compile `src/store_access/reader_darwin.swift` with Xcode's Swift compiler and link it into that variant.
Use the same architecture and deployment target for Formula and Swift. For example, on Apple Silicon:

```sh
xcrun swiftc -target arm64-apple-macos13.0 -parse-as-library -emit-object \
  src/store_access/reader_darwin.swift -o build/store_access.o
```

Use the Swift linker driver for the final link, with the Formula and Swift objects, StoreKit and the app's other libraries.
Without the define, and on other platforms, `read` returns false. The default build has no StoreKit dependency.

On an isolated `macos-26` runner, `trame desktop_tests appkit` runs the Swift policy test and the Formula CLI ABI test.
The CLI enables `TRAME_STORE_ACCESS` and links the real Swift reader. It checks refusal without a reply for an invalid identity.
It then checks one `.Wrong_App` reply with the original data pointer. The test identity does not match the CLI's bundle.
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
and [transaction updates](https://developer.apple.com/documentation/storekit/transaction/updates).

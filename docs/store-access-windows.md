# Microsoft Store access

Use `trame:store_access` in a packaged, non-elevated desktop app associated with the Microsoft Store.
Set these `Config` fields from build constants:

- `package_family`: the full package family name, including the publisher ID.
- `product_id`: the 12-character Store ID of the durable add-on. Omit the SKU suffix and the availability ID.

Only `purchase` needs `window`. Pass the requesting window's `HWND` as a `rawptr`.

## Calls and replies

Call `watch`, `read` and `restore` on a worker. `watch` waits for event registration on its own thread.
Start it before the initial `read`. If registration fails, `watch` returns zero without a callback.
Otherwise it returns a unique nonzero ID. On `.Changed`, schedule a fresh read.
If a read is in progress, schedule one more read after it finishes.
Also read on activation, even if registration failed.

Call `stop(id)` at shutdown. It signals the listener and returns without waiting for the callback.
Repeated calls and unknown IDs have no effect. Keep `data` alive until the single final `.Stopped`.
An outstanding `.Changed` can finish before `.Stopped`.

For `read`, `restore` and `purchase`, false means no callback. True means one reply.
Keep `data` alive until the reply. A reply can arrive before the call returns.
Post replies to the app through a [reserved UI reply](tasks.md#uitask-the-work-there-the-result-here).
Set a worker context before calling Formula procedures that require one.

Only after an explicit purchase action, call `purchase` on the thread that owns the `HWND`.
Initialize that thread as a WinRT single-threaded apartment at startup. Keep its message loop running.
The bridge checks the package and thread, binds `IInitializeWithWindow`, then starts `RequestPurchaseAsync`.
It processes the result on a worker. Success and prior ownership both require a fresh licence check.
`.Cancelled` reports cancellation or `NotPurchased` without an extended error. It gives no licence information.
The Store API has no separate pending approval result.

On an explicit restore action, call `restore`. It reads the current user's licence through `GetAppLicenseAsync`.
It does not force a sign-in or an online refresh. Offline, Windows can return cached rights.

Grant access only for `.Entitled`. Replace each previous snapshot, including after a refund.
The bridge checks the package family and the active app licence. It checks the Store's current durable `AddOnLicenses` map.
The key must match `product_id` followed by `/` and four alphanumeric SKU characters.
The active licence must report the same SKU. Windows removes invalid and expired licences from this map.
With an active app licence, a missing or inactive add-on gives `.Not_Entitled`.
An inactive app licence or conflicting SKU gives `.Unverified`.
An unpackaged or mismatched app gives `.Wrong_App` on reads. A failed Store query gives `.Unavailable`.

## Build and CI

Without `TRAME_STORE_ACCESS=true`, omit the C++ object and Store libraries.
For a Store build, enable the Formula define. Compile `reader_windows.cpp` with MSVC and a recent Windows SDK.
Link the object with the app, the C++ runtime, `windowsapp.lib`, `ole32.lib` and `user32.lib`.

Use an x64 Visual Studio developer prompt with Formula and `lld-link` on `PATH`.
From the repository root, run the same debug checks as the Windows CI build job:

```powershell
./build/trame.exe desktop_tests store
```

The command builds and runs three separate executables:

1. MSVC compiles the C++20 policy test with its own `main`.
2. The standard Formula link tests the default build without the reader or Store libraries.
3. MSVC links the enabled Formula object with `reader_windows.cpp` and the Windows SDK libraries.
   `/MT` selects the static runtime. `/ENTRY:mainCRTStartup` initializes it before calling the only `main`, supplied by Formula.
   Formula 0.23.0 supplies a weak startup alias for builds without the CRT.

The policy test uses synthetic licences and events. It tests removal, registration failure, distinct IDs and reentrant stop.
The ABI test runs unpackaged. The invalid package family prevents Store requests. The purchase call has no window.
Neither test needs an account, a transaction or an interactive desktop.

## Microsoft references

- [Store IDs and SKUs](https://learn.microsoft.com/windows/uwp/monetize/in-app-purchases-and-trials)
- [Window ownership](https://learn.microsoft.com/windows/apps/develop/ui-input/display-ui-objects) and [purchase thread](https://learn.microsoft.com/uwp/api/windows.services.store.storecontext.requestpurchaseasync)
- [Current licence and offline cache](https://learn.microsoft.com/uwp/api/windows.services.store.storecontext.getapplicenseasync)
- [Durable licences](https://learn.microsoft.com/uwp/api/windows.services.store.storeapplicense.addonlicenses) and [licence changes](https://learn.microsoft.com/uwp/api/windows.services.store.storecontext.offlinelicenseschanged)

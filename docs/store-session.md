# Store session

`trame:store_session` delivers store results on the interface thread. Use one `Session` per window.
For store identifiers and build flags, see [Mac App Store](store-access.md) and [Microsoft Store](store-access-windows.md).

## Window lifetime

Keep the zero-initialized session at a stable address. Use build constants for the strings in `store_access.Config`.
Workers can still use those strings after shutdown.

Call all session functions on the window thread.

- After `ui.init`, call `store_session.start(&s, state, config)`. It registers a listener before the initial read.
  If registration fails, the read still runs. If `start` returns false, check initialization before trying again.
- On activation, call `store_session.refresh(&s)`. A store change also requests a read.
  During a request, all changes and refreshes schedule one more read.
- When the user chooses Buy, call `store_session.purchase(&s)`.
- When the user chooses Restore Purchases, call `store_session.restore(&s)`.
- Before destroying the window or `ui.State`, call `store_session.stop(&s)`. This clears the session immediately.
  Outstanding replies cannot change a stopped or restarted session.

`start`, `refresh`, `purchase` and `restore` return true when the session accepts the request.
While `s.busy` is true, disable Buy and Restore. The session refuses these actions while busy.
The normal UI build delivers replies. The interface never waits for store results.

Use this condition for access:

```formula
allowed := s.ready && s.status == .Entitled
```

Both `status` and `result` use `store_access.Status`. `result` reports the last completed request, including reads.
`status` holds the last entitlement check. A failed check replaces any previous grant.
`ready` means a check has completed. `.Cancelled` and `.Pending` change only the request result.
After a successful purchase, the bridge checks the entitlement before replying.

## Windows

For a Store build, link `runtimeobject.lib` with the bridge libraries. Supply the window's `HWND` in `config.window` for purchases.
With `TRAME_STORE_ACCESS=true`, `start` checks the supplied window's owner and calls `RoInitialize(RO_INIT_SINGLETHREADED)`.
An incompatible apartment makes `start` fail. Each successful initialization, including `S_FALSE`, requires one `RoUninitialize`.
If startup fails after initialization, `start` releases it. Otherwise `stop` releases it on the same thread.
Keep the message loop running. Only purchase starts on the window thread. Workers handle registration, reads and restores.

## Consumer tests

Build with `--define TRAME_STORE_SESSION_TEST=true`. Combining this flag with `TRAME_STORE_ACCESS=true` fails at compile time.
Use `start_test` to inject a `Double`. The normal `start` still uses the platform bridge.
Drive the double on the interface thread. This example uses an initialized `state: ^ui.State`.

```formula
s: store_session.Session
d: store_session.Double
assert(store_session.start_test(&s, state, {}, &d))
assert(store_session.complete(&d, .Entitled))
ui.drain_posts(state)
assert(s.ready && s.status == .Entitled)

assert(store_session.purchase(&s))
assert(store_session.complete(&d, .Cancelled))
ui.drain_posts(state)
assert(s.result == .Cancelled && s.status == .Entitled)

store_session.change(&d)
ui.drain_posts(state)
assert(store_session.complete(&d, .Not_Entitled))
ui.drain_posts(state)
assert(s.status == .Not_Entitled)

store_session.stop(&s)
assert(d.stop_requested)
store_session.stopped(&d)
```

`reads`, `purchases` and `restores` count requests. `complete` returns false without an outstanding request or for a listener event.
`change` simulates a licence notification. `stopped` sends the final listener callback.
Keep the double alive until you call `stopped` and complete any outstanding request, even after `stop`.
To test late delivery, restart the session with another double before completing the old request.

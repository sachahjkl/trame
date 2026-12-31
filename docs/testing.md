# Testing

`./build/run_tests` runs every test package of this system, side by side, each its own process (`-list` names them; the first lines of
`tools/run_tests/main.fm` give the flags). On Windows it runs itself on a desktop of its own: what a test opens can take nobody's focus, mouse or keyboard.
`./build/run_tests <name>` runs one package with what its line gives it: its defines, one test at a time when it
builds an interface, the failure hooks, and on Linux the native text library. A bare `formula build --test tests/<name>
--collection trame=src --collection vendor=vendor` (the tests import the toolkit as `trame:`) has none of these, so a test that draws text or drives the ui package's state fails there for no fault of its own: use `run_tests`.
A new package is a line of the list in
`tools/run_tests/main.fm`.

Run `./build/run_tests buttons_optimized` to check rounded button layout with Formula optimizations.
This step builds only `tests/scenarios/rounded_ends_test.fm` and runs it offscreen on Linux and Windows.
The debug `scenarios` step also runs this file as part of the full package.

On Windows, if `./build/run_tests host` hangs on WARP, read the last `host: <test>: <operation>` line in the test log.
`open_main` writes the test name to stderr before it opens a headless window.
The four real-window tests also log their start, key operations and end. Each capture loop logs once.

On Windows, `./build/run_tests platform_pkg` checks theme changes with a substitute registry reader and native wake
events. The theme tests need no windows or registry changes. They cover overlapping requests, failed work item
creation, and a window that closes during a read. They also check that the first attachment and cache priming leave
the wake event clear.

## Check AppKit and Metal (Apple Silicon)

On an isolated `macos-26` GitHub runner, run `./build/trame desktop_tests appkit`.
The command checks AppKit, Metal pixels, package metadata and HTTP over loopback.
The WSS tests use a local server. Only the test connection trusts the temporary authority.
Check the negotiated subprotocol and received frame. Check that the client rejects an untrusted chain and a mismatched host before sending HTTP.
The clipboard test uses a private pasteboard. It changes the generation before and after queue admission.
The folder tests use temporary directories. They check activation, content edits, renames, replacement,
changes to the watched set, grouped writes and shutdown. The UI tests also check ownership of queued reports.
The `rebind_install_` tests transfer Setup to another window while results are pending.
The `stop_split_` tests destroy the interface before a worker finishes stopping DevTools.
The `start_async_` tests check startup refusal and shutdown during admission.
The `the_local_source_lists_` tests select a real file and check folder links and literal POSIX names.
Other UI tests check task replies with a full queue, file picker writes after window destruction and selection across prepared table updates.
The process tests start isolated children without a terminal. They check independent sessions and group signals after the leader exits.
The RPC tests check both framing formats, deadlines and cancellation when another process holds a pipe open.
`offscreen_annotation_tiles` reads three tiles in reverse order. It checks the source image, annotation, alpha and a shadow crossing a tile edge.
The archive tests check that the caller can synchronize and close a borrowed file after `zip_end` succeeds or fails.
Headless Host and Testkit sessions use the Mac's Metal device without opening a window. Metal has no software adapter.
The `metal_drawable_`, `host_drawable_` and `darwin_drawable_revision_` tests do not need a visible window.
They inject completions to check the first paint, independent wakes for two surfaces, stale requests, hiding, retries and pending captures.
The renderer tests use real Metal layers without attaching them to a window. The Host test advances a synthetic UI clock to check timer delivery while the drawable waits.
The AppKit runs of Hello also exercise a real drawable and verify that the first picture reaches the window.
The instance tests check message delivery between processes. The Host test forwards a launch to the window thread and then sends a quit request.
The native panel tests run on the isolated desktop. The clipboard history tests use a private pasteboard.
`darwin_file_drop_destination_selectors` sends drag messages to the native view with a private pasteboard.
It checks that a copy-only destination accepts Copy or Move as a copy and rejects Move alone.
This test needs no gestures or Accessibility permission. Separate processes drive ordinary and prepared file drags between two windows.
Each process waits for the source view to receive the press before it posts the drag through WindowServer.
It runs Hello with a Metal blit and again with the Bento shaders.
Each run must display a frame with interface content within ten seconds.
If Metal gives no presentation time, Hello compares the submitted frame with its own window in WindowServer.
After the GPU finishes, a worker reads the reference pixels from the submitted Metal texture.
It checks foreground detail separately so a solid background cannot pass. It never saves the image.
The [installation test](macos-package.md) repeats this check after ejecting the disk image.

The CoreText tests compare the PostScript names of both Helvetica faces with the names from the native library.
They also check the regular and bold strokes of the system UI font and the colour of emoji glyphs.
The `font-slots` tests interrupt font loading during allocation and check that readers cannot see a partial face.

On the same runner, run `./build/trame desktop_tests finder` to check document delivery through Launch Services.
Hello starts its DevTools listener through the worker pool. The test needs the same connection for both documents.
The command builds a separate Hello bundle with DevTools and opens a text file while Hello is stopped.
The first check deliberately fails. The next launch verifies that the test closed the previous instance.
It opens a second text file while Hello is running and checks that the same process received both paths in order.
The test waits up to ten seconds at each stage for Hello to report its paths through the DevTools protocol.
After each document, the test decodes a full PNG and a crop from `Page.captureScreenshot`.
It checks the marker in both images. The first document sets it to red. The second sets it to blue.

For windowless Finder checks, use `FORMULA_TEST_FILTER=darwin_finder_` with the platform test binary.
In the Host test binary, use `FORMULA_TEST_FILTER=darwin_finder_one_batch_per_minimized_frame`.
Build the Host test binary with `-D TRAME_DARWIN_DESKTOP_TEST=true` to enable offscreen injection.

After building the native text library, run `./build/trame desktop_tests vt` on the same runner.
It builds the arm64 Ghostty archive and runs the terminal emulation tests against it.

Use `trame:testkit/update_fixture` to test a product's release commands without mounting a disk image.
`disk_image()` returns a fresh synthetic UDIF container in temporary memory. Use the public test seeds only for fixtures.
The container has no mountable filesystem.

After packaging Hello, run `./build/trame desktop_tests update` on the same runner.
The test reopens the private installation with `setup.launch` after each refused update and after the signed update.
The reopened copy reports its executable path, bundle identifier, version, received argument and LaunchServices parent.
A direct launch with the same arguments fails this check.
Before the signed update starts, the previous Hello matches its submitted Metal frame against its WindowServer window.
The replacement matches its own window, then the previous Hello answers a new AppKit wake request.
Both windows stay open until the test releases them. The test requires two distinct process IDs and two normal exits.
The test also opens the installed bundle explicitly and checks the visible window and normal exit.

The \`macos_hello_overlap_\` tests in \`tools/trame\` check the profile gates without opening a window.
They cover a refused launch that produced a report, a release with a different challenge, and cancellation before exit.

## Find copied procedures

Run `./build/trame hygiene` before committing a change to the toolkit or its tools.
The check compares tracked Formula files in `src/` and `tools/` together.
It reports the file and line of both declarations. The same check runs in CI.

The detector compares tokens, so a change in indentation or comments does not hide a copy.
It skips bodies with fewer than 32 tokens. For a single return, it also compares the signatures without the procedure names.
Before sharing code, compare parameter types, ownership and platform requirements.
For example, the window owns the list of tray icons. Both systems can share the removal loop.
Each system still releases its own native resources.

## Resource contracts

Run `formula test tests/resource_contracts --mode both --collection trame=src --collection vendor=vendor` from the repository root.
`trame ci` runs the same command. Formula checks each invalid caller against the error and declaration note.
The valid caller transfers a QR payload, borrows it and checks one free on each of three exits.
It also stores a cloned key in a catalogue entry.

For second windows, run `./build/run_tests lifecycle` on a virtual desktop.
`surface_acquisition_paths` checks a failed Vulkan acquisition, reuse of the slot and cleanup in a deferred block.
The resource contract tests check four invalid surface operations. Each diagnostic must identify the caller and the contract on `render.Surface`.

Run `./build/trame desktop_tests wayland` to check resize after a skipped Vulkan present.
The test checks the first image presented after growth and shrink, with and without an explicit `wait_for_frame`.

## Build callback contracts

Run `./build/trame effects` in the development shell. The local test phase of `./build/trame ci` also runs it.
Both debug and release builds must reject the direct calls in `tools/trame/fixtures/effects/invalid.fm`.
The check matches each caller location and contract note.

The headless frame fixture runs a valid callback, a low-level state transition and a Host build.
The invalid fixture must reject a plain label outside a frame.
It checks deferred cleanup on two early returns and a normal return.
It then runs separate processes for a blocking callback and a callback after the build.
Each failure must name the selected procedure. A crash alone fails the test.

## Run blocking fixture work

Use `testkit.run_worker(t, work, data)` from `trame:testkit` for fixture setup or cleanup that calls the system.
Call it outside a frame, including after a frame has marked the test thread as an interface thread.
The blocking check stays active on that thread.

The helper starts a fresh worker and joins it before returning.
Pass stack data if it lives until the helper returns. Keep that data private to the worker until then.
Write results to the fixture data and check them on the test thread after a successful return.

To inspect a saved file between frames, call `bytes := testkit.read_fixture(t, path)`.
The helper reports read failures at the call site. Release the bytes with `defer memory.free(bytes, os.heap_allocator())`.
If a job is still writing the file, use `bytes, ok := testkit.try_read_fixture(t, path, allocator)`.
Pass an allocator that the worker can use. A missing file returns `false` without failing the test.
Keep `t` on the test thread and use worker temporary allocations only inside the callback.
Do not make the worker wait for the test thread.
If the worker cannot start or exits before its callback returns, the helper records a test failure and returns `false`.

Run `./build/run_tests testkit -define:TOOLKIT_BLOCKING_CHECK=true` to check the fixture and the thread-local counters.

Call `session.out_path`, `session.save_png`, `session.load_png` and `session.expect_like` outside a frame.
The session reads renderer pixels on the test thread and joins a worker for file access and PNG processing.
The worker also writes failure artifacts. Loaded pixels stay valid in the test's temporary memory.
Run `./build/run_tests session -define:TOOLKIT_BLOCKING_CHECK=true` to check the PNG round trip and the test thread's blocking counter.

## Windows clipboard contention

Build `tests/clipboard_station` with `--test -D TRAME_CLIPBOARD_CONTENTION=true`.
Run the executable with `FORMULA_TEST_FILTER=rich_copy_while_the_clipboard_is_busy`.
The test uses a hidden window on a private window station. A worker holds the clipboard open until the window
has polled. The queued HTML and plain text must reach the clipboard after the worker releases it.

## Replay a session failure

Use [the session tests](../tests/session/replay_test.fm) as a template. Run `./build/run_tests session` offscreen.

1. Start with an empty `session.Replay_Trace`. Call `session.record_event(&trace, s, kind, owner, id)` before each operation.
   Use fixed numeric IDs from the test. Map resize dimensions, focus targets, actions and presentation settings in the test.
   Never use personal data, labels, paths or hashes of them as IDs. Record unavailable input as `.Omitted`.
2. Record `.Request` and `.Complete` separately. Give each request a unique ID within its owner.
   Supply one `session.Replay_Reply` per request. Keep synthetic data alive until replay returns.
3. Restore the initial state. Call `result := session.replay(s, &trace, replies, step)` outside a build.
   The session advances from the first event in frame increments. The recorded sequence orders events within a frame.
   In `step`, check the owner and exact target before acting. Return false on mismatch or a failed `.Check`.
   Replace real requests with simulated ones. On `.Complete`, return true to run the matching delivery callback immediately.
4. If `result.error != .None`, inspect `result.event.sequence` (starts at 1), kind, owner and ID.
   Replay stops at the first divergence. Keep the prefix through that event. Pending requests can remain at the end.
   After 128 events the trace overwrites its oldest entries. Replay reports `.Truncated` at the oldest retained event before any action.

The trace stores no reply bodies or text. An omitted event keeps only its kind, sequence and time and stops replay.
Review screenshots and failure trees separately before sharing them.

## Toolbar geometry and behavior

Run `./build/run_tests geometry_matrix` in the development shell. The test uses an offscreen renderer.
It checks each pair of settings in 27 rows (`pair-0` through `pair-26`):

- Client size in pixels: 1280×800, 640×480 or 800×600.
- Display scale and font scale, independently: 1, 1.5 or 2.
- Density: normal, compact or touch.
- Labels: English, long French or doubled English.
- Palette: light, dark or high contrast.
- Action: Statistics or Files. Motion: enabled or reduced.

Three extra rows pin the wide toolbar (`stats`), French overflow (`stats-long`) and high-contrast touch controls (`file-actions`).
The toolbar takes 80% of the width. The test activates the action by keyboard and then by pointer.
It checks the current count, accessible name, checked state and bounds before and after each activation.

To replay one row, set its ID and initial counter (seed from 0 to 9999, default 97):

```sh
TRAME_MATRIX_CASE=stats-long TRAME_MATRIX_SEED=97 ./build/run_tests geometry_matrix
```

Capture paths use the enclosing test name, even when an anonymous callback calls `session.attach`.

If a toolbar check fails, open `build/session/toolbar_matrix/case.txt`.
It gives the replay command, diagnostic ID, focus path, inputs and label.
Compare `failure_tree.txt` (box coordinates) with `failure.png` (the failed frame).

## Check the Formula window template (Linux)

Use a Formula compiler with `init --template trame --source` and package collection support.
The source must be a committed Trame checkout. Start in an empty directory outside both repositories.
Set `TRAME` to the absolute checkout path. Run these commands on a virtual display:

```sh
formula init mon_app --template trame --source "$TRAME"
cd mon_app
formula vendor check
cmp "$PWD/src/main.fm" "$PWD/vendor/trame/templates/formula/main.fm"
timeout 20 formula run src main -- --smoke
```

Run the last command under Xvfb and headless Sway. Both runs must exit with status 0.
Unset `DISPLAY` and `WAYLAND_DISPLAY` for a third run. The program must report the missing display and exit with status 1.
Do not pass collection flags. They hide errors in the package's `collections.lex`.

## Test project creation offline (Linux)

Seed the [project inputs](getting-started.md#generate-a-local-application-on-linux) first.
From Trame's development shell, run:

```sh
mkdir -p build
formula build -D THREADS_PTHREAD=true --test tools/trame --collection trame=src --collection vendor=vendor -o build/starter-tests
unshare --user --map-root-user --net ./build/starter-tests
```

The test creates a project in a path with spaces. It builds the debug program and runs the release checks.
The generated session drives the menu, palette, title field and language switch without a display or renderer.
It checks the update command against a local version and reopens the saved settings.
The test also checks missing templates, invalid names, a manual edit and a concurrent directory creation.

## AT-SPI discovery (Linux)

`./build/run_tests platform_pkg` drives the mailbox without starting a thread. It checks overflow, recovery from
a full snapshot, shutdown with a full queue and the number of wake-ups for a pending action.

In `nix develop`, run `./build/trame desktop_tests atspi` explicitly. The default desktop suite skips this test.
The development shell sets `TRAME_TEST_ATSPI` to the at-spi2-core prefix.
The test starts Xvfb, a private D-Bus session and the AT-SPI launcher with accessibility enabled.
The accessibility bus starts its own registry. One process builds a Trame line editor in an Xvfb window.
It processes window events without drawing frames, so graphics initialization cannot delay accessibility actions.
The client uses `xdotool` to give the window keyboard focus, take it away and restore it.
It checks the order of activation, focus and shutdown events, cache updates, `GetItems` and `GetState`.
It uses libatspi to find the editor from the registry desktop, read text and select a combining sequence and an emoji.
It rejects an insertion inside the combining sequence. A valid insertion adds a grafted document.
The client finds its link with Collection. Activating that link must restore the original editor text.
The client reads the selection back after the editor publishes it. Selecting text adds a password field.
Clearing the selection removes it. A separate connection checks the cache signals and sends four concurrent
`Cache.GetItems` calls at each step. The removed path must reject a role query.
The same process closes and reopens the window. The client waits for the registry to replace the application,
then reads the new cache. The client has a 20-second limit.

### Orca speech on Linux

Put Orca 50.2 and util-linux `script` on PATH in `nix develop`. Run `./build/trame desktop_tests orca` separately.
Orca refuses to start if another instance runs under the same user. The test never replaces that instance.

The test uses the private AT-SPI desktop, isolated settings and a separate editor with public text.
Run `TRAME_ORCA_LARGE=1 ./build/trame desktop_tests orca` to repeat the route at the same window size.
This profile uses 150% text and row height, white on black, yellow focus and no animations.
It reads English `SPEECH OUTPUT` lines from Orca's debug log. A private terminal flushes each line.
F6 moves focus to the editor in the Document panel. Expect `entry.`.
Shift+Home selects the line. Expect `Café 東京` and `selected`.
After Delete, Ctrl+Z restores the selection. Expect `undo` and `Selection restored.`.

F6 moves focus to Export in the Actions panel. Orca says `Export` and `button.`.
Enter reports success twice for one task.
Shift+F6 returns focus to the editor in the Document panel. Orca says `entry selected.`.
F6 returns to Actions. Enter reports failure twice for a second task.
Ctrl+W closes Actions. Orca must announce the selected editor again.
The test requires one AT-SPI announcement and one speech line each for `Export complete` and `Export failed`.
Orca can suppress repeated announcements before speech.
Each log check has a six-second limit. The test disables physical audio output.
It does not check pronunciation or replace a test with a screen reader user.

## A test never reaches the person (Linux)

Every test process isolates its own environment before its main, whatever started it (`base.isolated_env`): `DISPLAY`
and `WAYLAND_DISPLAY` go, the session bus is one where nothing answers, Vulkan's drivers are lavapipe's alone with the
implicit layers off, EGL's vendor is Mesa's, VA-API finds no driver. A test that needs a display starts its own server
and names it in `TRAME_TEST_DISPLAY` (X11's `DISPLAY`, or the Wayland socket's path): `trame desktop_tests` and
`toolbox.sway_start` do. One that needs a bus starts a `dbus-daemon` and sets `DBUS_SESSION_BUS_ADDRESS` itself, or names
it in `TRAME_TEST_BUS` for its children. A test of a machine without a driver keeps what it names (files that do not exist).
The programs that the tools start (program sessions, `tk` screenshots, the timeline test) get the same environment. Why:
[src/md/infrastructure/test-isolation.md](../src/md/infrastructure/test-isolation.md).

On Linux, `./build/run_tests platform_pkg` uses a private Wayland server to check drops.
It sends the chosen action before or after `enter`, revokes it, or sends it only for the previous offer.
It checks the application events and the order of `receive`, `finish` and `destroy`.

## A test of an interface

A test is an `@(test)` procedure on Formula's test runner, and it calls the toolkit directly (`src/testkit/session`, `trame:testkit/session` from an application):

```formula
App :: struct { clicks: int, name: ui.Line_Edit }

@(test)
the_button_counts :: proc(t: ^testing.T) {
	app: App
	defer ui.line_edit_destroy(&app.name)
	s := session.start(t, {user = &app, build = proc(s: ^session.Session) {
		app := (^App)(s.user)
		if ui.button("add", "Add").clicked { app.clicks += 1 }
		ui.line_edit("###name", &app.name)
	}})
	session.click(s, "add")                                  // by the name after ### in its id
	testing.expect_value(t, app.clicks, 1)
	session.click(s, "name")
	session.type_text(s, "hello")
	session.key(s, .A, {.Ctrl})
	session.key(s, .C, {.Ctrl})
	testing.expect_value(t, session.clipboard(s), "hello")   // the process's clipboard, never the machine's
	img := session.capture(s)                                // the last frame of the real renderer, offscreen
	testing.expect(t, session.pixel(img, 10, 10).a == 255)
}
```

The rules:

- **No window of the system, no real input.** The window is offscreen (`platform.open_window_offscreen`), the renderer the offscreen one (WARP on Windows, a software Vulkan on Linux), input
  goes through `platform.inject_event` and `poll_events` as a device's does. Its machine is virtual: `platform.virtual_screen_set` (size, rate), `session.set_dpi`, `session.activate`, `session.clipboard`,
  `session.cursor`. Several `session.start` in a test are several windows.
- **The views' windows**: `ui.views_set_windows(&app.views, session.view_windows(s, o))` is the test backend of the
  External presentation. Each window a view asks for is an offscreen window with its own State, a session of its own
  (`find`, `click`, `key` on it); its frames are the application's. `session.view_window(s, vs, id)` gives it (nil:
  none), `session.window_shown(w)` whether it is on the screen, `session.system_close(w)` is the system's close,
  `session.hide(s)` and `session.show(s)` the application hiding its window and showing it again (its views' windows
  follow).
  `o.refuse` refuses every window; `o.no_positions` is Wayland's rule (no drop outside, no drag of a window onto the
  owner's targets). An attached application on `trame:host` keeps its own backend (`host.view_windows`): with its window
  offscreen, its views' windows are offscreen too and its frames frame them; `session.view_window(s, vs, id)` gives
  each as a session (`find`, `click`, `key`, `advance`: the application's clock), with no pixels (`capture` is the
  main window's). A program's test needs no backend of its own. An action that fails ends the test with its message (Linux: `testing.fail_now`; Windows: a time
  limit of 0 after the message, the runner's signal handling allows no more; in a body that `unwatched.run` runs, the
  body ends at once, its cleanups done on its thread, and `run` returns).
- **A crash names its place.** On Linux, `session.start`, `unwatched.run` and `testkit.temp_folder` arm `trame:testkit/crashsite` (`crashsite.arm()`): a `SIGSEGV`, `SIGILL`, `SIGFPE` or `SIGBUS` writes `crash site: <signal> at <module>+<offset> (<symbol>+<offset>)` to the log, then the test runner's handler runs. A fault on a thread the runner does not stop ends the run at once. A test that uses none of the three calls `crashsite.arm()` itself.
- **Wait for a condition.** Use `session.wait_until(s, ready, "what")`, `wait_box`, `wait_text` or `wait_gone` to drive frames until the expected result arrives.
  Before comparing positions, call `session.wait_idle(s)`. It includes the window's font jobs because new text widths can move controls.
  The time limit (`bound`, 60 s by default) ends a failing run.
- **Clipboard actions.** Use `session.clipboard(s)` and `session.set_clipboard(s, text)` between actions.
  On Windows the test driver calls `platform.clipboard_worker_wait` before reading or replacing the offscreen text.
  After a paste, wait for the destination field to change. The field receives its text in a later frame.
- **A click as a hand makes it.** `click_at` (and `click`, `click_text`) moves the pointer to its place first and builds frames, even where the pointer already was: the hover and the box in front (`ui.context_take`) come from the build before the press, so a right click needs no `move` before it.
- **Time is the session's.** `session.advance(s, ms)` moves the clock (`ui.set_clock`) frame by frame: a tooltip's delay, a caret's blink, a held scroll bar arrow's repeat, a scroll bar that hides happen with no wait. Elsewhere: a clock passed in (`Build_Params.time_ms`, `platform.cadence_*` take theirs), a semaphore or a barrier for another thread.
- **An action that fails ends the test there**, with where it was called from; what it left is in `build/session/<test>/` (`failure.png`, `failure_tree.txt`, its `save_png`s). A test checks no return; checks are `testing.expect*`.
- **A whole application**: `session.attach(t, {win = app.win, state = &app.ui_state, renderer = &app.r, frame = ..., user = app})` drives one that makes its own window (offscreen) and frames (`tests/examples`). Something the application does not let a test see: add it to the application, not to the test.
- **The devtools protocol without a port**: `devtools.start_local` and `devtools.Local_Client` (`tests/examples/whatsnew_test.fm`).
- **Pictures**: `session.expect_like(s, path)` against a reference image, `TOOLKIT_TEST_UPDATE=1` writes them: review them like code. Prefer a colour at a point (`pixel`, `count_color`): it says what is wrong.
- **The frame of a translucent window**: `Options.half_float` stores the session's frame in half floats, as a translucent
  window's in linear light (`render.init_offscreen(..., half_float = true)`). An 8-bit frame clamps what is drawn to
  [0, 1]; a half-float one keeps it, as the window gets it. `session.capture` gives it as an 8-bit frame would hold it;
  `session.capture_float` gives its values as they are stored (`render.read_pixels_float`), and
  `session.out_of_range(img, least_alpha, margin)` finds a value that is not finite or out of [0, 1], or an alpha under
  `least_alpha` (`1 - margin` for a scene that must be opaque). `tests/partial_redraw` runs its scenes in both formats.
- **What blocks the window**: with `TOOLKIT_BLOCKING_CHECK` (a program's tests have it: `toolbox.formula_command`), a session
  counts the calls that wait on the system in its frames (`Session.blocking`) and the test fails at its end for any;
  `session.allow_blocking(s)` for a test of a step meant to wait ([tasks.md](tasks.md), "Finding what blocks").
- **Partial redraw**: `session.damage_verify(s)` turns partial redraw on and draws each partial frame whole on the side;
  `session.damage_settle(s, frames)` runs frames until 12 in a row redraw nothing (the largest region on the way),
  `session.damage_px(s)` gives the last frame's region; `session.damage_expect_exact(t, s, what)` fails when a partial
  frame differed from the whole one or the last frame is not opaque (`session.expect_opaque`). On a software device the
  verify draws each frame twice: keep a package of such scenes small (`tests/partial_redraw`,
  `tests/partial_redraw_layers`, each a process of its own under the CI's 420 s; when one grows past it, its scenes
  split into two steps of `tools/run_tests` by `TRAME_TEST_NAMES`, as `partial_redraw_buttons`).
- **The globals**: `tests/globals` reads the packages' sources (next to it, not from the working directory) and checks every package-level variable against `tools/globals_allowed.txt` (getting-started.md, "Where state lives").
- **The case of names**: `tests/unicode_case` reads the sources the same way and fails on a call of `strings.to_lower` / `to_upper` / `equal_fold` or `unicode.to_lower` / `to_upper` that `tools/unicode_case_allowed.txt` does not list with why: they fold by Unicode (the Kelvin sign U+212A is `k` to them), names and protocols take `ascii.lower`, `ascii.equal_fold`...
  Each entry must match consecutive source tokens on a line with a call. Spaces and tabs between tokens can change.
  The check also fails when an entry no longer matches a line in its file.
- **What needs a real window** stays in `tests/window`, `tests/cursors`, `tests/tray`: hidden windows, fed the system's messages, on the runner's desktop. **What needs a real server** on Linux: `trame desktop_tests`. Each server and the test program run in a process group of their own, stopped whole when they end, on a failure, a time limit or a signal to `tk`; their output goes to files, the test program's printed when it ends.

Numbers in a test are named at the top of its file.

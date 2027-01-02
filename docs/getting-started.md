# Getting started with Trame

This guide walks through adding Trame to a Formula project, opening a window with `host.Host`, selecting compile-time backend options, running headless tests, and avoiding common immediate-mode pitfalls.

## 1. Prerequisites

| Requirement | Version | Purpose |
|---|---|---|
| Windows 10/11 x64 or Linux x64 | Current drivers | Windows uses Win32 and Direct3D 12 (Shader Model 6.9) by default. Linux uses X11 or Wayland with Vulkan 1.3. |
| [macOS on Apple Silicon](macos-build.md) | macOS 13 or later | AppKit owns the window. [Metal](metal.md) presents the frame. |
| [Formula](https://github.com/sachahjkl/formula) | 0.21.0, pinned in `flake.nix` | Provides `std:render` for CPU frames. Use `nix develop` on Linux or `.github/actions/setup-formula` on Windows CI. |
| MSVC + `lld-link` (Windows) or `cc`/`clang` (Linux) | System default | Links object files emitted by `formula build --emit obj`. Formula embeds Windows icons, version info, and manifests directly via `pe.Program_Identity`. |
| Rust toolchain ([rustup](https://rustup.rs)) | Stable | Required only when building optional native libraries locally (native text shaping on Linux, accessibility, Mermaid, PDF, or WebP). |

The default Windows build (Direct3D 12, DirectWrite, no AccessKit) uses only Formula's standard library, vendored bindings, and OS libraries. Fallback fonts (Roboto, Rysana Mono, and widget icons) are embedded directly in the executable unless disabled.

In CI, `setup-formula` and `setup-formula-linux` read the first available lock file:
the project's `flake.lock`, then `ext/trame/flake.lock`, then the action repository's `flake.lock`.

## 2. Create a project

### Open a window without Nix

The [Formula starter](../templates/formula/main.fm) uses only the standard library and
`trame:platform`. It presents pixels without a GPU renderer, a font engine or a Rust build.
On Linux, install a system C linker driver (`cc`) and use a running Wayland or X11 display.
With Formula 0.21.0, run:

```sh
formula init mon_app --template trame
cd mon_app
formula run src
```

Edit `main.fm` in the `src` directory to change the window. Formula records the Trame revision in
`pins.lex`. The package supplies its own import paths through `collections.lex`.
To use a local checkout, append `--source /absolute/path/to/trame` to the first command.
Formula copies the committed revision.

To build the window starter directly from a Trame checkout on Linux, run:

```sh
formula build --emit obj --collection trame=src --collection vendor=vendor templates/formula -o window.o
cc -no-pie window.o -lm -ldl -lpthread -o window
./window
```

Run `./window --smoke` to exit after the first successful presentation.
If the window cannot open or present the image, the command returns a nonzero status.

### Generate a local application on Linux

Run these commands from a Trame Git checkout. First populate the Nix cache for the development shell and native libraries:

```sh
nix build --no-link .#native
nix develop
mkdir -p build
formula build --collection trame=src --collection vendor=vendor tools/trame -o build/trame
./build/trame new notes -out:..
```

The command creates `../notes`. Open its README for the build and test commands.
For an offline run, use `nix develop --offline` in Trame and `nix develop --offline path:.` in the generated project.

- Give the project a name of 1–48 lowercase ASCII letters, digits or underscores. Start with a letter.
  Trame reserves `trame` and device names such as `con` and `com1`.
- `-out:parent` selects an existing directory. The default is the current directory. Quote the whole flag if the path contains spaces.
- `-toolkit:checkout` selects a local Trame Git checkout. The default is the current toolkit.
  Generation exports its committed HEAD. Commit toolkit changes before testing them as a candidate.
- `-template:dir` selects a local copy of `templates/app`. Keep the same relative paths and `.in` suffixes.
  The generator substitutes `@name@` and the full Trame commit `@revision@`.

The generator checks the compiler, cached native input and template before staging beside the target.
Formula records the exported tree in `lexicon.lex` and `pins.lex`. Nix reads `vendor/trame` at that revision
and uses the compiler from its lock. Keep the complete vendor tree, including executable modes, in version control.
A final rename publishes the project. If the name already exists, generation fails without replacing it.

Select **File → New document** or use **Commands**. Type a title. Switch to French and reopen the application.
The language persists. The title belongs to the current session.
The update command compares the local release feed with the application version.
The generated tool checks the site, pins, changelog, roadmap and headless interactions before packing a release.

### Add Trame as a submodule

```sh
mkdir myapp && cd myapp
git init
git submodule add https://github.com/sachahjkl/trame ext/trame
git -C ext/trame tag -l                # list published versions
git -C ext/trame checkout vX.Y.Z       # pin to a release tag
mkdir -p app build                           # create the output directory before compiling
```

`examples/hello/main.fm` is the smallest complete application: a label, a text field, and a button that counts clicks. Copy it into `app/main.fm`, change `#module hello` to `#module myapp`, and compile it using the `trame` and `vendor` collections:

```sh
formula build --emit obj --collection trame=ext/trame/src --collection vendor=ext/trame/vendor app -o build/myapp.o
cc -no-pie build/myapp.o -lm -ldl -lpthread -o build/myapp
./build/myapp                  # open the window
./build/myapp --frames=3       # render three hidden frames, print box count, and exit 0
```

Every module in `src/` is imported through the `trame:` collection (`#import "trame:ui"`, `"trame:host"`, `"trame:draw"`, `"trame:render"`, `"trame:font"`, `"trame:platform"`, `"trame:flate"`, `"trame:base"`). Each module's `#module` name matches its directory name. Omit `--release` while iterating for faster compiles, and pass `--release` for shipping builds. On Windows, link with `lld-link` and pass `/SUBSYSTEM:WINDOWS` to suppress the console window in release builds.

### Open a window with `host.Host`

`host.Host` (`#import "trame:host"`) manages window creation, device setup, font loading, frame pacing, and idle sleep above `trame:ui` and `trame:render`:

```formula
App :: struct { shared: host.Shared, main: host.Host }

if !host.host_open(&app.main, &app.shared, {title = "My app", size = {640, 400}}, build, app) {
	os.exit(1)   // host_open already logged the cause; also available via host.open_error(&app.main)
}
platform.show_window(app.main.win)
for !platform.is_closed(app.main.win) {
	host.hosts_wait({&app.main})   // 0% CPU at rest
	host.host_frame(&app.main)
}
host.host_close(&app.main)
```

### Handling startup failures

When a window or graphics device fails to initialize, `host.host_open` returns `false` and reports the cause once to `std:log`, standard error (`<program>: <reason>`), and a Win32 message box when no console is attached. For example, on a Linux machine without a Vulkan driver:

```
myapp: no graphics device this program can draw with (Vulkan): vulkan drivers/libraries could not be loaded. Install your system's Vulkan driver (the package mesa-vulkan-drivers on Debian and Ubuntu).
```

If crash reporting is enabled, call `crash.end_session` before exiting via `os.exit` (or return from the procedure so `defer` runs cleanly), otherwise the next launch treats the exit as a crash ([crash.md](crash.md)). Call `host.open_error(&app.main, allocator)` to read the error string programmatically, or inspect `Host.failure` (`Open_Failure`: `No_Window`, `No_Renderer`, `No_Font`, `Refused`). See [rendering.md](rendering.md) for renderer initialization details.

### Frame lifecycle and hooks

Your `build :: proc(h: ^host.Host, size: host.Vec2)` procedure builds the widget tree each frame (`h.user` holds the pointer passed to `host_open`). `host.Host` runs three coordinated stages:

1. **`host_open`**: preloads the graphics device on a worker thread (`render.preload_device`), initializes `font.init`, opens the window (`platform.open_window(..., transparent = true)`), creates the renderer surface (`render.init_window`), sets a fixed composition surface (`render.set_fixed_surface`) so live resizes clip instead of stretching, loads the UI font (`font.load_system_or_embedded(..., platform.system_font_path("segoeui.ttf"), font.FALLBACK_UI_DATA)`), initializes `draw.init` and `ui.init`, and wires `win.on_frame` so frames continue painting during Win32 modal resize and menu loops.
2. **`host_frame`**: runs `render.pace_frame`, `platform.poll_events`, `render.resize`, `ui.begin_build`, your `build` callback, `ui.end_build`, `draw.begin_frame`, `render.frame_begin`, `ui.draw_tree`, `draw.end_frame`, `render.frame_end`, `render.paced_present`, and `free_all(context.temp_allocator)` ([pacing.md](pacing.md)).
3. **`hosts_wait`**: checks `hosts_due` and waits for input, a timer, or the renderer when no frame is ready.

If your loop calls `platform.wait_event` directly, call `host.hosts_due(hosts)` before the wait.
Call `host.hosts_waited(hosts)` after the wait so each window keeps the correct elapsed frame time.

Each `Host` records recent frame timings in `Host.frames` (`host.FRAME_RING`) with zero per-frame allocation. Call `host.frame_stats(&h.frames)` on demand (for example once per second in a diagnostics view) to compute median and 95th-percentile times and partial-redraw pixel ratios. Applications with a custom loop can maintain their own `host.Frame_Ring` and call `host.frame_add(&ring, sample)`.

You can customize frame behavior through hooks on `Host` (`src/host/host.fm`): `params`, `input`, `builds` (using `host.host_build`), `hold`, `after_build`, `before_input`, `dragging`, `rest_frame`, and `close_asked`. Hide and restore windows with `host.host_hide` and `host.host_show`; when all windows in a `Shared` remain hidden for `Shared.rest_after` (30 seconds by default; negative disables), Trame releases the graphics device until the next `host_show`, or immediately via `host.rest(&shared)` ([rendering.md](rendering.md)).

To support multiple windows, call `host_open` again with the same `Shared`. Drive all windows with `hosts_wait` and `hosts_frame`.
For detachable views, register `ui.views_set_windows(&app.views, host.view_windows(&app.shared))` once.
Follow the [views teardown](views.md#where-the-views-live) before closing the final Host.

Use `host.host_set_title(&app.main, title)` to change the native title from a build or between frames.
The host copies the title and sends the latest request after the build, before `after_frame`. Use `ui.view_title` for a detachable view.

Read `h.picture_submitted` only inside `after_frame`. For a window, it reports an accepted presentation of the main picture,
including the first successful CPU `show_pixels`. For an offscreen host, it reports a final GPU submission.
Held or skipped pictures and layout-only hosts report `false`. A popup submission does not count.
When a nested callback returns, the outer callback sees its own result again.
This flag guarantees neither GPU completion nor display.

After input arrives, a window renders `Host.after_input` settling frames (`host.AFTER_INPUT` defaults to 3). When state changes without user input (such as a completed background task or file read), call `host.host_settle(&app.main)` to request the same settling frames.

### Shutdown

If all windows share a shutdown worker, save their positions before withdrawal.
After shutdown admission, call `host.hosts_withdraw(&shared)` between frames on the interface thread.
It closes every post queue and detaches every frame callback before dismissing native panels and removing windows from the screen.
This operation is final. `host_show` cannot bring these windows back.
Until the last window is destroyed, `host_open` returns `false` on this Shared and device rest is disabled.
Do not adopt a new window during this interval.
The list, windows, views and States stay alive while you stop their producers.
Then retire each Host. Finish the main Host last.

To retire a Host while other windows continue:

1. Between frames, call `host.host_close_begin(h)` on the interface thread. It withdraws the window and starts retirement.
2. Stop direct producers that post to the Host's State or window. Join them off the interface thread if they can block.
3. Between frames, call `host.host_close_ready(h)`. If it returns false, keep serving the other windows and check again later.
4. When it returns true, call `host.host_close_finish(h)` on the interface thread.

Keep the Host, its Shared, and callback data alive until finish returns. A child view can still hold a font borrow
after it disappears. Readiness does not mean detached writes have reached disk if the chores own them.
Do not stop the chores when only one window closes.

Use `host.host_close(h, bound)` after the frame loop and after direct producers stop.
If retirement must wait, the main thread uses the shutdown pump even when another Host remains.
A positive bound starts a shutdown scope before retirement and covers native destruction. After admission, expiry exits with code 124.
Inside an application shutdown scope, use zero to inherit its deadline. Otherwise zero waits without a deadline.
Offscreen tests on a worker can use zero to wait there.
If the bound is negative, admission fails or another Host prevents release, close returns false.
Keep the Host, its Shared, and callback data for a retry.

At program shutdown, first end frames and begin closing on the interface thread. On macOS, close outstanding native panels
as shown in the [desktop shutdown guide](shutdown-darwin.md). On the shutdown worker, stop direct producers and call
`host.host_close_wait(h)` if waiting is still required. Give that worker exclusive access to the Shared's retirement list.
After it returns, check readiness and finish on the interface thread.
Give the same worker any [detached storage](store.md#close-ui-storage-without-waiting) and drain the chores before exit.

Use `platform.run_shutdown(work, data, bound)` on the process's main thread on Linux, Windows and macOS.
It runs `work` on a worker and pumps native completions without dispatching frames.
If it returns false, the worker did not run. Keep the data for a retry.
A true result publishes the worker's results. Keep application success or failure in the callback data.

A positive `bound` covers startup, worker execution and the native pump. If an admitted shutdown exceeds it, the process exits with code 124.
A negative bound refuses admission. A zero bound inherits the application deadline, if one exists.
For several phases, start one shutdown scope before closing panels or windows. End it after the last native call and worker.
Use `ui.chores_stop(bound = 0)` in the worker to drain the pool under the same deadline.

For example, call this on the main thread after the last frame. Pass the same absolute deadline on each retry.
It assumes one Host, no open panels and no application post producers.

```formula
close_last_host :: proc(h: ^host.Host, deadline: time.Monotonic_Instant) -> bool {
	if !platform.shutdown_begin(deadline) do return false
	defer platform.shutdown_end()
	host.host_close_begin(h)
	finish_work :: proc(data: rawptr) {
		host.host_close_wait((^host.Host)(data))
		_ = ui.chores_stop(bound = 0)
	}
	if !platform.run_shutdown(finish_work, h) do return false
	host.host_close_finish(h)
	return true
}
```

### Startup logging and crash recovery

Use `host.program_start` and `host.program_end` at the top of `main` (before spawning threads or opening windows) to wire structured logging ([log.md](log.md)) and crash recovery ([crash.md](crash.md)) in one step:

```formula
p := host.program_start({name = APP_NAME, folder = APP_FOLDER, version = APP_VERSION})
context.logger = p.logger
defer host.program_end(&p)                       // marks a clean exit for the next launch
crash_bar.init(&app.crash_bar, p.last_crash)     // holds the previous crash report, or ""
```

| `Program_Start_Options` field | Purpose |
|---|---|
| `name` | Technical program name used for `<name>.log` and the crash report's `program` field. |
| `folder` | Subfolder under the vendor data directory for `tlog.default_dir(folder)` and `crash.default_report_dir(folder)`. |
| `version` | Application version recorded in each crash report. |
| `dir` | Explicit base directory (`<dir>/logs` and `<dir>/crashes`) for portable profiles or tests; leave empty for default paths. |
| `quiet` | Suppresses echoing log lines to standard error. |
| `settings` | Optional `crash.Source` recording non-default user settings in crash reports. |
| `no_session` | Disables session markers and crash checks for auxiliary helper processes. |
| `launch` | Custom relaunch hook called by `program_end` (`nil` defaults to `setup.launch`). |

Each `program_start` opens its own log. The first call owns crash state until process exit, even with `no_session`.
On macOS, the system keeps its native crash handler.
If the owner enables sessions, it joins a worker that creates the marker and reads the previous report.
Later calls leave the owner's marker, log and reports alone.
The report path is ready in `Program_Start.last_crash` when `program_start` returns.
If the worker cannot complete, the program prints a diagnostic to standard error and exits with status 1.
`program_end` frees `last_crash` and closes the log. Only the owner ends the session.

To restart after an update, call `host.restart_after_exit(&p, args)` (passing `nil` or flags such as `{"--hidden"}`) and exit normally. `program_end` relaunches `Program_Start.executable` after releasing single-instance locks and `prefs_page.install_launch`.

### Headless rendering, pre-warmed windows, worker fonts, and partial redraw

- **Headless windows**: set `Open_Options.headless` to render into an offscreen image for tests, screenshots, or recordings. Headless mode defaults to the software renderer for deterministic pixels; set `headless_gpu` to use the GPU when available.
- **Pre-warmed windows**: for latency-sensitive windows (such as a screenshot editor triggered by a hotkey), call `host.ahead_due(&app.ahead, &app.shared, wake, app)` to preload the graphics device asynchronously (`render.preload_device`) and create the hidden window ahead of time.
- **Worker-thread text**: a `font.State` belongs to a single thread. Background workers that rasterize text must keep a `host.Worker_Fonts`, call `host.worker_fonts(&f)` on the worker thread (following `host.load_ui_font`), and call `host.worker_fonts_destroy` before exiting.
- **Partial redraw**: set `h.partial_redraw = true` to redraw only boxes whose draw output changed since the previous frame (see [draw.md](draw.md), "Automatic damage"). Manual loops can call `ui.set_partial_redraw(&state, true)` before `ui.draw_tree` and inspect `ui.damage_stats(&state)`. Standard settings enable `rendering.partial_redraw` by default via `prefs_page.standard_watch`.
- **Clip-on-resize swap chains**: when building a manual loop instead of `host.Host`, pass `transparent = true` to both `platform.open_window` and `render.init_window`, then call `render.set_fixed_surface(&r, platform.monitor_size(win))` so Windows composition buffers match the monitor size and clip cleanly during live resizing. Opaque frames (`alpha == 1` in `render.frame_begin`) stay opaque, while translucent themes (`alpha < 1`) switch automatically. `tools/resize_probe` verifies resize stability externally.

```formula
win := platform.open_window("My app", {640, 400}, transparent = true)
render.init_window(&r, win, win.size, transparent = true)
render.set_fixed_surface(&r, platform.monitor_size(win))
```

### Showcase and common widget patterns

Build and run `examples/showcase` (`./build/trame build showcase`) to inspect deterministic scenes of every major component, theme, and finish, for example `build/showcase --scene=graph --theme=Nord --light`. See `examples/fidget` for an interactive gallery of widgets and `examples/showcase/main.fm` for all scene flags.

![Showcase scene displaying button intents and theme color ramps](screenshots/showcase_intents.webp)

- **Password fields**: pass `{kind = .Secret}` to `ui.line_edit` to mask characters and block copy/cut, and call `ui.line_edit_wipe(&field)` to zero the buffer after use ([widgets.md](widgets.md)). Pass `{kind = .Secret, reveal = &shown}` to add a visibility toggle that preserves keyboard focus.
- **Composite input frames**: wrap an icon, a `"bare"` text field, and trailing controls inside `ui.input_frame` so they share one border, background, and `.Focus_Within` focus ring:

```formula
ui.next({width = ui.fill(), height = ui.px(em * 2), radius = em * 0.45})
if ui.input_frame("###search") {
	glyph(ICO_SEARCH)
	ui.next({width = ui.fill(), height = ui.pct(1)})
	if ui.tags("bare") { ui.line_edit("###field", &field, {placeholder = "Search"}) }
}
```

- **Per-corner radii and surface rims**: set `square_corners` (`ui.Corners`: `.Top_Left`, `.Bottom_Left`, `.Top_Right`, `.Bottom_Right`) to square selected corners (`ui.box_radii`, `ui.radii_grown`, `ui.paint_rect_corners`). Boxes with explicit side borders (`.Draw_Side_Top`, `.Draw_Side_Bottom`, `.Draw_Side_Left`, `.Draw_Side_Right`) or bars flush with container edges automatically omit raised bevel rims (`ui.box_rimmed`, `ui.lit_face`; see [themes.md](themes.md)).

### Build callbacks and active state

If you run your own event loop, call `ui.build_frame(state, params, data, build)` after polling events.
See [Cursors](../examples/cursors/main.fm) for a complete loop. Host and standalone test sessions use the same call.
It calls `begin_build`, passes `data` to `build` once if present, then calls `end_build`.
Formula gives the callback an active, nonblocking scope. Trame opens a second scope for overlays before layout.

If two windows use the same fonts, pass the live source state as `share_faces_from` to `ui.init`.
The new window can use its prepared icons immediately. Otherwise the window prepares its own faces.

For a change that must run on the window thread after both callbacks, use `ui.frame_effect(owner, data, apply)`.
Trame applies these changes in order before layout. Outside a build the call runs immediately.
If `ui.frame_effects_deferred()` is true, copy temporary inputs with `ui.frame_effect_allocator()`.
Before releasing the owner, call `ui.frame_effects_cancel(owner)`. Use a worker for file and network operations.

```formula
status :: proc(s: ^ui.State) {
    assert(ui.current_state() == s)
    ui.morph_label("Ready###status")
}

// With an initialized state and the frame parameters:
ui.build_frame(state, params, state, status)
```

Every widget that creates a box requires active state. A helper inherits that requirement.
Keep the same state selected throughout the callback.
The low-level `ui.begin_build` call selects the state, but its Formula scope ends when it returns.

Move blocking work such as `os.stat` to a worker. Formula checks declared effects across direct calls.
For an indirect call, it checks the selected callback at runtime. An unmarked system call can escape
this check. Keep the [session checks](testing.md) enabled.

For Finder requests, set `Host.open_batch` or `Host.open_documents` on the window that handles documents.
Host reads the callbacks before it polls or waits, even if you set them after creating the window.
Pass an owned batch to a worker, or copy paths from the borrowed `open_documents` callback.
See [AppKit windows](macos-appkit.md) for batch ownership.

## 3. Building toolkit examples with `trame build`

Run `./build/trame build <example>` (or `./build.sh` or `build.bat`) to compile an example into `build/<example>`.
The default build uses `--release` and excludes the debug window and the CDP endpoint.
Use `-debug` for both diagnostics or `-fast` for a faster build with the debug window.
Add `-devtools` to enable CDP for a local inspection build.
On Windows, Trame links `/SUBSYSTEM:WINDOWS` and passes `data/icon.ico` to Formula's `--icon` flag when present.
On Linux, Trame builds the native text library first.

## 4. Compile-time `--define` options

| Define | Values | Requirements |
|---|---|---|
| `TOOLKIT_RENDER` | `auto` (Windows default: Direct3D 12 with Vulkan fallback; embeds the Agility SDK fetched by `trame fetch_d3d12`), `d3d12` (Windows Direct3D 12 only), `vulkan` (Linux default; optional on Windows, see [rendering.md](rendering.md)) | Vulkan 1.3 driver on Linux or Windows Vulkan fallback. |
| `FONT_BACKEND` | `dwrite` (Windows default), `native` (required on Linux) | `native` requires `./build/trame build_native -features:text`, producing `ext/trame/build/native/trame_native.lib` or `libtrame_native.a`. |
| `A11Y_ACCESSKIT` | `false` (default), `true` | `true` requires `./build/trame build_native -features:a11y`. |
| `FONT_TEXT_RENDERER` | `atlas` (Windows default), `slug` (Linux default and optional on Windows) | No external dependency; Slug renders glyph outlines directly on the GPU. |
| `TRAME_DEVTOOLS` | `true` in debug builds and tests, `false` in release builds | Controls the CDP endpoint of `devtools.start_from_env` ([devtools.md](devtools.md)). |
| `TRAME_DEBUG_WINDOW` | `true` in debug builds and tests, `false` in release builds | Controls the debug window and its shortcuts ([debug.md](debug.md)). |
| `LUCIDE_SUBSET` | `""` (full Lucide font) or an absolute path | Restricts the embedded icon font to icons used in your code via `toolbox.lucide_subset` ([lucide.md](lucide.md)). |
| `FONT_EMBED_FALLBACK` | `true` (default), `false` | Set `false` only when your application loads all fonts itself. |

See [builds.md](builds.md) for binary size impact. Each command of `tools/trame` tracks a `STAMP` file in `build/` and skips rebuilding when outputs are current. `fetch_emoji` and `fetch_shokado` are needed only when working on `tests/colr` or editing toolkit shaders.

- **Render backend**: Direct3D 12 is the complete Windows backend. Vulkan passes the same pixel tests on Linux but does not implement the GPU canvas engine or fixed composition surfaces ([rendering.md](rendering.md)).
- **Text backend**: Windows defaults to DirectWrite. Linux uses the Rust `native` backend (Fontations, HarfRust, ICU4X), which is also optional on Windows ([font-backend.md](font-backend.md), [text.md](text.md)).
- **Accessibility**: Linux ships an AT-SPI bridge unconditionally. On Windows, enable `A11Y_ACCESSKIT=true` to expose UI Automation with zero cost until a screen reader connects ([accessibility.md](accessibility.md)). Applications with their own Rust static library can embed `native/a11y` and `native/text` directly and pass `-define:A11Y_NATIVE_LINK=false` or `FONT_NATIVE_LINK=false`.

## 5. Running tests

```sh
./build/run_tests flate                  # run one test package
./build/run_tests keyboard               # run an interface test package
./build/run_tests                        # run all test packages (requires native library on Linux)
```

Pixel tests render offscreen on a software device (`render.init_offscreen(&r, size, software = true)`: WARP on Windows, Mesa lavapipe with Vulkan validation on Linux) so output pixels match across machines without opening desktop windows. Timing assertions run only when `GUI_PERF=1` is set (`base.perf_skip`). Write interface tests for your own application using `src/testkit/session` ([testing.md](testing.md)), which provides deterministic input injection, bounded state barriers, offscreen pixel capture, and a virtual clock.

## 6. Versioning and changelog workflow

Trame follows semantic versioning with `ui.VERSION` and Git tags `vX.Y.Z`. During `0.x`, minor releases can change APIs as documented in `CHANGELOG.md`. Pin your submodule to a release tag and review `CHANGELOG.md` before upgrading. Contributions follow [CONTRIBUTING.md](../CONTRIBUTING.md): record user-visible changes as fragments in `changelog.d/` and never edit `CHANGELOG.md` or `src/ui/version.fm` by hand.

## 7. Where state lives

All per-window and per-application state belongs in caller-owned structs (`platform.Window`, `render.Renderer`, `ui.State`, and your `App`) so multiple isolated applications can run concurrently in one process. Translate window caption buttons per state with `ui.set_window_button_names`. Every package-level variable in Trame must belong to one of four explicit classes:

| Class | Meaning | Examples |
|---|---|---|
| `const` | Compile-time constant or write-once table initialized via `sync.Once`, then read-only from any thread. | `ui.THEMES`, Wayland protocol tables, sRGB tables |
| `process` | Process-wide resource protected by locks, atomics, or documented thread affinity. | Clipboard store, `render.preload_device`, Win32 window class, loaded system libraries |
| `thread` | `@(thread_local)` storage isolated per thread. | Active `ui.State`, frame gate, Win32 OLE state, Linux display and D-Bus connections |
| `test` | State restricted to test packages. | Test harnesses |

`tools/globals_allowed.txt` records every permitted package-level variable and its class, and `tests/globals` fails if any global is unlisted, stale, or misclassified. Run `tests/globals` with `--test --define GLOBALS_WRITE=true` to regenerate the list after adding a justified global.

### Keep focus when rows move

Give each row a stable name and a numeric record ID. Keep the edit buffer with the record.
Use the same child IDs in each row. Zero is a valid record ID.

```formula
if ui.parent(ui.build_box({}, "###layer", record_id = u64(node.id))) {
    ui.line_edit("###name", &node.name)
}
```

The row key is `ui.key_from_u64(ui.key_from_string(parent.key, "layer"), u64(node.id))`.
DevTools shows `layer/42` for record 42. A translated label before `###` does not change the key.

## 8. Common pitfalls

- **Missing output directory**: create `build/` before running `formula build --emit obj ... -o build/x.o`, because the compiler does not create parent folders.
- **Reproducing flaky tests**: compile a standalone test binary with `formula build --emit obj --test --collection trame=src --collection vendor=vendor tests/<name> -o build/<name>_test.o`, link it, and run it in a loop.
- **Stack-copying `render.Surface`**: initialize secondary window surfaces in place with `render.surface_init(&r, &app.surface, hwnd, size)` instead of returning a large `render.Surface` by value.
- **Nested UI builds on one thread**: calling `ui.begin_build` inside an active build (for example from a recursive `WM_PAINT`) triggers an assertion. Guard your frame callback with `ui.building()`, and remember that calling public `ui` procedures without an active `ui.State` stops with `ui.NO_STATE_MESSAGE`.
- **Multiple windows**: give each window its own `ui.State` and set `Build_Params.inactive = true` for unfocused windows so text carets stop blinking (`ui.inactive()`).
- **Scoped builders**: use the call as the entire condition of a positive block, for example `if ui.parent(page) { ... }`.
  The block owns the deferred cleanup. Nest the block inside any other condition.
  Formula rejects negation, short-circuit conditions and assignments of the result for procedures marked `@(scoped)`.
- **Widget IDs**: Give siblings distinct IDs. Use `ui.button("save", "Save")` to separate the ID from the translated label.
  For a combined label, use a stable suffix such as `"Count: 3###counter"`. In a list, identify each record by its own ID.
  Each path segment has a type and a length. The paths `ab/c` and `a/bc` keep separate state. Store IDs, not runtime keys.
- **Hit-testing non-button boxes**: use `ui.pointer_on(box)` instead of checking raw rectangle bounds, because `ui.pointer_on` accounts for overlapping siblings and floating panels. For batched per-event positions, use `ui.pointer_on_at(box, p)` and `ui.hit_box_at(p)`.
- **Per-frame temporary allocations**: call `free_all(context.temp_allocator)` at the end of every frame, and call `ui.line_edit_destroy` when discarding owned `Line_Edit` structs.
- **Asserts in Windows tests**: catch expected assertions on a dedicated thread as shown in `tests/ui_robust/nested_build_test.fm`.
- **Stale native libraries**: after updating `ext/trame`, run `./build/trame build_native` so `libtrame_native.a` / `trame_native.lib` matches the updated Formula declarations.
- **Hidden console output on Windows**: redirect standard output to a file or omit `/SUBSYSTEM:WINDOWS` while debugging.

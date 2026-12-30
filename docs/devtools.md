# devtools: drive a window over the Chrome DevTools Protocol

The `devtools` package serves a toolkit window over the Chrome DevTools Protocol (CDP), the protocol tools use to
drive Chrome: clicks, keys, text, the wheel, screenshots, the accessibility tree. A test, a script or an agent drives
the interface without the machine's mouse or keyboard, and the window does not need focus or to be on top: the events
go straight into its queue (`platform.inject_event`), as the system's would.

## In an application

Prepare the server and start `ui.chores()` off the interface thread. Transfer the prepared server to the interface
thread. After creating the window, call `start_from_env_async`. It retains the window's wake target and submits a chore
without allocating or waiting.

```formula
#import "trame:devtools"

// Off the interface thread:
srv, _ := devtools.start_prepare("My app")

// On the interface thread, once the chores and window are ready:
_ = devtools.start_from_env_async(srv, win)

// Each frame, before poll_events and begin_build:
devtools.service(srv, &ui_state, &renderer)
```

`start_prepare` returns nil with `.Disabled` if the build excludes the endpoint. If allocation fails, it returns nil
with `.Refused`. A successful preparation returns a server and `.Pending`. The caller owns that server until shutdown,
even if it never submits the server or admission fails.

`start_from_env_async` returns `.Pending` for an accepted submission or `.Refused` if the queue or wake target is
unavailable. Call it once for a prepared server. A repeated call returns the current phase without submitting work.
`start_status(srv)` reads the current phase without waiting:

| Phase | Meaning |
|---|---|
| `.Pending` | Prepared or starting. |
| `.Disabled` | `TRAME_DEVTOOLS` is unset or empty, or the execution context is restricted. A nil server also reads as disabled. |
| `.Ready` | The transport is listening on loopback. |
| `.Refused` | Admission failed, the queue dropped the chore, or the transport failed to start. |
| `.Stopped` | `stop_begin` detached the server from the interface. |

Call `service` from the first frame. It acts only when the server is ready. While the server is pending, use only
`start_status`, `service` or the shutdown calls after admission.

`start_from_env(win, title)` remains available for synchronous startup. It reads `TRAME_DEVTOOLS` as a port and returns
nil if the endpoint is disabled or startup fails. `start(win, port, title)` listens on the port you choose.
`start_local(win, title)` starts a server for in-process clients without opening a socket. Both return ready servers on success.

The endpoint is in a build when `TRAME_DEVTOOLS` (the define, `#config(TRAME_DEVTOOLS, #config(DEBUG, false) || #config(TEST, false))`) is
true: a `-debug` build and a test have it; a release build does not, unless it is built with
`-define:TRAME_DEVTOOLS=true`. Without it `start_prepare` and `start_from_env` return nil whatever the environment says,
and `service` does nothing. A tool that
drives a release build over CDP builds it with the define: `trame build` does for the examples (`trame cdp`, `trame screenshots`),
a program's tool with `toolbox.Feature.Devtools` in its `Project.features` ([toolbox.md](toolbox.md)). `start` and
`start_local` are not gated: a program that calls them has the server. The debug window ([debug.md](debug.md)) is not
the endpoint's: it has its own define, `TRAME_DEBUG_WINDOW`, true in every build, a release too. A release has the
window and its key without the endpoint. A program that goes on after the server ends says so with `stop(srv, &ui_state)`:
the clients' edits, highlight and accessibility tree end with it. What a client held down goes up when it goes, or at `stop`.

### Shut down on a worker

1. After the last call to `service`, call `stop_begin(srv, &ui_state)` on the interface thread.
2. Transfer `srv` to one worker. Call `stop_finish(srv)` once on that worker.

Run both phases for every non-nil server. Finish before stopping the chores pool, even after a refusal or if you
never submitted the server.

Keep the window and any state you pass alive until `stop_begin` returns. Pass nil for a state that does not need cleanup.
You can destroy the state, renderer and window as soon as `stop_begin` returns. The server queues releases for input
already held and discards deferred presses, commands and callbacks. It abandons any pending renderer capture.
`stop_begin` does no socket I/O and waits for no worker. `stop_finish` cancels queued startup or waits for startup
already in progress. It drains the encoders, closes connections and frees the server with the process allocator.
Do not use the server or its local clients after handing it to the worker.

Use `stop(srv, state)` for synchronous shutdown. It runs both phases on the calling thread.
Both phases accept nil, including when `start_from_env` is disabled.
If the server cannot retain a wake target for the supplied window, `start` and `start_local` return nil.

## Who can reach it

It listens on 127.0.0.1 only, and 127.0.0.1 alone does not keep a browser out: a WebSocket is not bound by the
same-origin policy, so any page open on the machine could connect and drive the window, and a name made to resolve to
127.0.0.1 could read the endpoints. So these are refused:

- a request with an `Origin` header (403): what a browser's page sends and a tool's client does not. One is taken, on the
  WebSocket only: `devtools://devtools`, Chrome's own DevTools, which a page cannot send;
- a `Host` other than `127.0.0.1:<port>`, `localhost:<port>`, `[::1]:<port>` (403);
- a WebSocket on a path without the target's id (404), a random id given by `/json/list`.

What runs on the machine as any user can still connect, as with Chrome's own `--remote-debugging-port`. In an
application that acts on what it is told (an agent), that is running commands: keep it opt-in, and off for what you
ship to people. A client that stops reading is dropped after 5 s (the answers are written on the UI thread), so is a
connection that sends no request within 5 s, and a message over 16 MB ends its connection. A WebSocket needs `Upgrade: websocket`
and `Sec-WebSocket-Version: 13` (else 400), and a frame RFC 6455 does not allow (a continuation of nothing, a message within a
message, an unknown opcode, an extension's bit) ends the connection.

`service` runs on the UI thread: it takes the commands the connection threads received, injects their input for the
frame about to be built, reads the box tree of the last build, and answers. A command wakes the window
(`platform.wake`), so an idle program answers at once.

## Endpoints

- `GET http://127.0.0.1:<port>/json/version` and `/json/list`: the discovery documents Chrome serves, with the
  `webSocketDebuggerUrl` of the window (one "page" target).
- `ws://127.0.0.1:<port>/devtools/page/<id>`: the protocol (JSON messages `{"id", "method", "params"}`).

## Commands

| Method | What |
|---|---|
| `Input.dispatchMouseEvent` | `mouseMoved`, `mousePressed`, `mouseReleased` (`button`: left, right, middle), `mouseWheel` (`deltaY` in CSS pixels, 100 a notch, positive scrolls the content down). `x`, `y` in CSS pixels (the window's pixels / its DPI scale). |
| `Input.dispatchKeyEvent` | `keyDown` / `rawKeyDown` / `keyUp` with the DOM's `key` ("Enter", "ArrowDown", "a", "F3") or `code`; `keyDown` with `text` also types it; `modifiers`: Alt 1, Ctrl 2, Shift 8. |
| `Input.insertText` | text, as typed. |
| `Page.captureScreenshot` | PNG of the window's pixels (`clip` in CSS pixels), from the renderer's capture: the frame as presented. A worker encodes the image with `png.encode`'s `.Fast` mode. If the worker cannot start, the next capture retries the pending requests. |
| `Page.getLayoutMetrics` | the window's size in CSS pixels, its DPI scale as the visual viewport's zoom. |
| `Accessibility.getFullAXTree` | the tree a screen reader gets (`ui.a11y_tree`, built while the server runs): role in Chrome's vocabulary (button, textbox, StaticText, checkbox...), name, value, properties (focused, disabled, expanded, selected, checked...), children; and, beyond the protocol, `bounds` in CSS pixels and `actions`. |
| `Accessibility.queryAXTree` | the nodes with a `role` and an `accessibleName` (contained, case ignored; `exact` for all of it). |
| `Browser.getVersion`, `Target.*`, `Page.getFrameTree` | discovery, and attaching in sessions (`Target.attachToTarget`, `setAutoAttach`, the browser's endpoint): what Puppeteer and Playwright use. |
| `Browser.close` | closes the window, as its close button. |
| `Page.startScreencast` `{minIntervalMs?}`, `Page.screencastFrameAck`, `Page.stopScreencast` | the window's frames as `Page.screencastFrame` events, PNG only (`format`, `quality`, `maxWidth` are ignored). One at a time (the next waits for the ack, with the frame's `sessionId`), no faster than `minIntervalMs` (200), none while nothing changes. Each is read back and compared on the UI thread and encoded on a thread of its own, which takes a core while it runs. One client at a time: another's start is refused, its stop and acks do nothing. |
| `*.enable`, `*.disable`, `*.set*` | accepted, nothing to do (what clients send on attaching). |
| `DOM.set*`, `CSS.set*` (but the edits below, `DOM.setInspectedNode`, `DOM.setNodeStackTracesEnabled`, `CSS.setLocalFontsEnabled`), `Page.setDocumentContent`, cookies, DOM storage | refused with an error: they cannot be done, and a client would show them as done. |
| `DOM.getDocument` `{depth?}`, `DOM.requestChildNodes` `{nodeId, depth?}` | the tree as deep as it is asked (1 by default, -1 for all). What the client has is not sent again: in Chrome's frontend each node of an answer is a new object, and the one it is unfolding would never get its children. |
| `DOM.setAttributeValue`, `DOM.setAttributesAsText`, `DOM.removeAttribute` | `aria-label` only: the name a reader gets. The others come from the program, and are refused with a message that says so. |
| `DOM.undo`, `DOM.redo`, `DOM.markUndoableState` | back and forth over the edits (styles, texts, boxes removed, `aria-label`), from mark to mark. |
| `Runtime.evaluate` | refused: there is no JavaScript. |

The `Toolkit` domain reads the box tree (rects in CSS pixels):

| Method | What |
|---|---|
| `Toolkit.getTree` `{all?}` | the tree: `key`, `name` (the id's hash part), `text` (rich paragraphs too), `x y w h`, `flags` (Clickable, Focusable, Text_Input, View_Scroll_Y...), `role`, `label`, `focused`, `hot`, `scroll` / `scrollMax`. Without `all`, only boxes named, with text, interactive, or holding such boxes. |
| `Toolkit.find` `{name? text?}` | boxes named `name` exactly, or whose text contains `text` (ignoring case), in tree order. |
| `Toolkit.explainLayout` `{key}` | The current build, the selected widget's findings and the path to the root. Use the hex key from `Toolkit.find`. |
| `Toolkit.freezeLayout` `{key, build?, rule?}` | Capture the selection, its findings and nearby boxes. A rule requires its build. |
| `Toolkit.frozenLayout` `{key, build}` | Return `{index, snapshot}` for a stored key, even after removal. |
| `Toolkit.selectFinding` `{key, build, rule}` | Highlight the widget in the overlay and return the same layout explanation. A stale build or missing rule gives an invalid-parameters error. |
| `Toolkit.click` `{name? text? index? count? button? modifiers?}` | a click on the middle of the match (the nearest clickable box around it): a move and a press now, the release at the next frame; `count` 2 for a double click; `modifiers` as CDP's (Alt 1, Ctrl 2, Shift 8): a Ctrl or Shift click. It is done once the box has kept its place for two frames (a dialog still taking its place would take the click on its scrim), answered then; `timeout` (ms, 5000) for a box that never comes or never rests. |
| `Toolkit.state` | the build counter, the focused and hovered keys, the size and DPI scale. |
| `Toolkit.waitFor` `{name? text? gone? timeout?}` | answers when such a box is there (its nodes), or gone; an error after `timeout` ms (5000). It counts from two builds on, so input sent before it has been seen. |
| `Toolkit.waitIdle` `{timeout?}` | answers when three builds in a row had nothing moving: `{idle: true}`, or `{idle: false}` at the timeout (a page animating for good). Before a screenshot, in place of a sleep. |
| `Toolkit.metrics` `{reset?}` | the last 240 frames: `buildMs`, `layoutMs`, `totalMs`, `frameMs` (p50, p95, max), `boxes`, `lazyBuilt`, `animating`, `axNodes`, `axMs`; `latencyMs` input to screen in a build with `-define:RENDER_PROBE=true` (null otherwise); `damage` with partial redraw on: `partial` frames, `whole` frames by reason (`Reads_Itself`, `Plane`...), `drawnShare` of the window's pixels drawn (null when it is off), all of the served window (`ui.damage_stats` of its state). `frameMs` counts rests: a program at rest draws nothing. |
| `Toolkit.frames` `{after?}` | the same frames one by one, after build `after`: `build`, `t`, `frameMs`, `buildMs`, `layoutMs`, `totalMs`; `now` on the same clock as `t` (`ui.now_ms`). |
| `Toolkit.warnings` | Layout warnings since startup, including both locations for duplicate widget IDs. Enable them with `ui.set_layout_warnings`. Read them here or through `ui.layout_warnings()` instead of stderr. |
| `Toolkit.axAction` `{role? name? exact? index? nodeId? action? value?}` | an action on an accessible node, as a screen reader asks it (`ui.a11y_inject`): `Click` by default, `Focus`, `Set_Value`, `Increment`, `Scroll_Into_View`... (`platform.A11y_Action`). An error if the node does not offer it. |
| `Toolkit.axAudit` | `unnamed`: the enabled controls with no name, no text in them and no placeholder (`ui.a11y_unnamed`). A clickable box without one is not even a node: a reader does not know it exists. |
| `Toolkit.debugPanels`, `Toolkit.debugSet` `{path, value}`, `Toolkit.debugPress` `{path}` | the program's debug panels: their values listed, one set, an act pressed, by the paths of the debug window ([debug.md](debug.md)). |
| `Toolkit.demoStates` | `names`: the program's demo states, in the order it registered them (see "Demo states"). |
| `Toolkit.demoState` `{name}` | enters a demo state: its procedure runs on the interface thread before this frame's build, then `{}`. An unknown name is an error that lists the names. |
| `Toolkit.startRecording` `{injected? syntheticText?}`, `Toolkit.stopRecording` | Record clicks, drags, keys and scrolling for `trame cdp play`. Only the client that starts a recording can read or stop it. Disconnecting discards it. Use `Toolkit.pollRecording` to read new steps and their timestamps. |

## Frozen layout

Call `Toolkit.freezeLayout` with `{"key":"2"}` after layout. To capture a particular finding,
pass its full identity, for example `{"key":"2","build":42,"rule":"id.duplicate"}`.
The server rejects a stale build or missing rule. The reply contains `build`, `findings` and `nodes`.
Every finding belongs to `nodes[0]` in that build.

Follow `parent` indices to the root (`-1`). To list children of node `i`, select nodes with `parent == i`.
Indices also identify anonymous boxes. For a named child with key `3`, call `Toolkit.frozenLayout`
with `{"key":"3","build":42}`. Read `snapshot.nodes[index]`. This lookup never touches the live tree.
Use `Toolkit.explainLayout` for a fresh lookup.

Each node has the live path's geometry, gaps, animated colours in `style`, `hot` and `focused`.
`file` and `line` locate the caller. `pointerCapture` reports an active mouse button on this key.
`animation` gives hot, active, focus and disabled progress. `accessibilityPeer` gives the hex ID
when the current accessibility tree confirms it. The lookup skips trees above 128 peers.
Unknown source, peer, margin and exclusive build or draw times are `null`.

The server keeps one snapshot until replacement or shutdown. It reserves the path first, then adds
children up to 128 nodes. `childrenTruncated` marks an incomplete child list. A failed capture preserves
the previous snapshot. Limits: 256 KiB encoded, 1 KiB per name, theme or exception reason and 4 KiB per source path.

## Findings

After layout, call `ui.findings(&state, key)` for one widget. Read text truncation after drawing.
Use temporary results before the next build. An absent key gives no findings.
Compare `rule`, not message text. Each rule occurs at most once per key in a build's report.
`ui.Finding` gives the build, child-first `key_path`, source, related source, severity, observed value, expected value and evidence.
In `Toolkit.explainLayout`, `build` and `path` apply to all `findings`. The first path entry carries the source when available.
Select an entry with its original build, for example `{"key":"f","build":42,"rule":"id.duplicate"}`.

Call `ui.set_finding_profile(box, profile)` during each build. Set only the contracts that apply to that box.
For example, `ui.set_finding_profile(button, {action = true, minimum_target = 24, command = "save"})`
checks a target with a keyboard equivalent. Measurements use frame pixels except for the logical target size and contrast ratio.

| Rule | Evidence and limits |
|---|---|
| `id.duplicate` | Enable `ui.set_layout_warnings(&state, true)` before building. The original key reports the first two callers as an error. |
| `text.clipped` | The current draw produced an ellipsis. `accessible_ellipsis` permits it when the explicit accessible name equals the full text. |
| `layout.overflow` | `fit` compares the final rectangle to the intersection of ancestor clips. Virtual rows and scrolling containers are exempt. |
| `layout.gap` | `check_gap` compares adjacent edges to the parent gap with one pixel of rounding tolerance. It skips wraps, floating boxes and spacers. |
| `input.occluded` | For `action`, another target wins at the centre and four inset corners. This sample does not prove complete coverage. |
| `input.target` | For `action`, compare the clipped hit rectangle including `hit_outset` to `minimum_target` after DPI scaling and zoom. |
| `keyboard.unreachable` | For `action`, check the active Tab order. Supply `command` for an equivalent keyboard action. |
| `a11y.name` | Check enabled controls for a name, placeholder, label association or subtree text. Hidden and ignored controls are exempt. |
| `colour.contrast` | Set `minimum_contrast`, `theme` and the final composited linear `foreground` and `background`. Leave unknown colours transparent. Severity `unmeasured` means no ratio is available. |

Other failures are warnings. For a local exception, set `except_rule` to one rule ID and give a nonblank `reason`.
The exception expires at the next build.

## Demo states

Some screens exist only after an account action: a vault unlocked, a PIN asked, a licence active, a sync signed in. A
tool cannot reach them with clicks, so the program names them, and a tool enters one before its picture. No code
changes for the time of a capture.

```formula
srv := devtools.start_from_env(win, "My app")
devtools.demo_state(srv, "vault.unlocked", proc(user: rawptr) {
	app := (^App)(user)
	app.vault = demo_vault()   // entries made up for the picture, in memory
	app.locked = false
}, app)
devtools.demo_state(srv, "pin.asked", proc(user: rawptr) { (^App)(user).asking_pin = true }, app)
```

- Register once, on the interface thread, after `start_from_env`. A nil server and a build without the endpoint register
  nothing, so the calls stay in the code of a release build.
- A name is stable: the scripts hold it. Use `area.state` in lower case. A name registered again replaces the first.
- The procedure runs on the interface thread, before `poll_events` and `begin_build`: the build of the same frame shows
  the state.
- **The procedure sets the program's state in memory only.** It never writes the person's files (a vault, preferences,
  a licence) and never calls a server. The toolkit cannot check this: the program's author keeps it so.
- A test that serves the program in its own process (`start_local`) registers the states on that server too
  (`examples/whatsnew`'s `serve`).

Then a capture:

```
./build/trame cdp demos                                   # the names
./build/trame cdp demo vault.unlocked , wait-for --name vault_list , idle , shot vault.png
```

In a tool of your own: `cdp.demo_state(&c, "vault.unlocked")`, then `cdp.wait_name` or `cdp.wait_idle`, then the
picture ([cdp.md](cdp.md)). In a script or a timeline the step is `demo vault.unlocked`.

## trame cdp

The client for the command line is a command of the toolkit's tool, on the client of `src/cdp` ([cdp.md](cdp.md)):

```
$env:TRAME_DEVTOOLS=9222; build\whatsnew.exe   # PowerShell; in bash: TRAME_DEVTOOLS=9222 build/whatsnew
./build/trame cdp tree
./build/trame cdp layout --name nav3
./build/trame cdp click "Lazy column" , idle , wheel 700 400 30 , idle , shot out.png
./build/trame cdp key ctrl+f , type trame , key Enter , wait-for "matches"
./build/trame cdp press "Send" --role button
./build/trame cdp audit
./build/trame cdp metrics --reset , click "Lazy column" , idle , metrics
./build/trame cdp record steps.txt      # until Enter; then: trame cdp play steps.txt
./build/trame cdp cast frames/          # the window's frames as PNGs, until Enter
```

`--port <n>` comes first when the port is not 9222. The head of `tools/trame/cdp.fm` lists every command. For a tool of your own,
the same client is the `cdp` package (`src/cdp`, [cdp.md](cdp.md)); `tools/trame/timeline_check.fm` is an example of one. In the
program's own process, with no socket: `devtools.start_local` and `devtools.Local_Client` (`tests/examples/whatsnew_test.fm`).

The `layout` command requires exactly one match. Read `path` from the widget to the window.
Compare `requested` before the parent distributes space with `resolved` after layout.
If the widget lost space, `constrainedBy` identifies the parent on that axis. Check that parent's request next.
Lengths use CSS pixels. For `percent`, `value` is a ratio. The rectangle reflects final pixel rounding.
Each step includes the style, flow, gaps, minimum sizes and strictness. Check `ellipsized` for text cut during drawing.
If layout warnings are active, named widgets also report their source file and line.

## Timelines

A timeline is a run kept whole: each action with when it happened, a picture of the window after it, the time of every
frame in between.

```
./build/trame cdp record --timeline run1                                  # what a person does, until Enter
./build/trame cdp play run1/timeline.json --timeline run2                 # again; each picture compared with run1's
./build/trame cdp play run1/timeline.json --timeline run2 --realtime      # with the recorded pauses
./build/trame cdp play steps.txt --timeline run3 --against run1           # a script against a run
```

A folder per run:

- `index.html`: one file, the pictures in it. The steps, a strip of the frames' times (slow ones in red), the picture of
  each step (arrow keys, Play), what differs from the reference.
- `timeline.json`: the steps and frames, what `play` reads.
- `trace.json`: Chrome's trace format, for `chrome://tracing` or https://ui.perfetto.dev: a slice per build and layout, a
  mark per step, a counter of the frame time.
- `steps.txt`, `step-NNN.png`, `step-NNN.diff.png`.

`play` fails (exit code 1) if a step differs: over 0.4 % of its pixels by more than 32 of 255 (`--max-diff` for the share),
which lets numbers shown live pass. Each step waits for the window to rest (1.5 s at most; the page says when it was
still moving), and a picture is taken per action, not per frame. The window's encoder is built for rate, on a thread of its own, so the window
does not freeze for it; pictures stay in memory during the run, and are compressed, compared and written when it ends.
`cdp.record_timeline` and `cdp.play_timeline` are the same for a tool of your own; `trame timeline_test` tests them against
`examples/whatsnew` over a real socket.

The recorder replaces each burst of typed text with `input-omitted`. Before replay, replace each marker with a
test step such as `type "sample"`. Screenshots, control labels and names can still contain private information.
For automated tests, `injected: true` includes protocol events and accessibility actions.
With that option, `syntheticText: true` also records text and accessibility strings sent by the protocol.
It never includes physical typing.

## Chrome's DevTools

`trame cdp inspect` prints the address to paste in Chrome or Edge. The box tree stands for the DOM:

- **Elements**: the boxes worth showing, followed as the window changes. The tag says what a box does (`button`, `input`,
  `scroll`, `text`, `box`), its name is its `id`, its flags its `class`, `role` and `aria-label` what a reader gets. Search
  (Ctrl+F) by name, text or tag. Hovering a node lights its box in the window; the picker works in DevTools' picture of the window.
- **Styles, Computed, Layout**: the box's rect and what it is drawn with, colours in sRGB, as on the screen. In Styles the inline
  style can be edited, live: `background-color`, `border-color`, `color`, `opacity`, `width`, `height`, `font-size`, `padding`,
  `border-radius`, with the colour picker and the tick boxes; what comes from the layout is read only, under it. A box that paints
  itself (`custom`) does not follow its colours.
- **Editing**: double-click a text to change it, Delete removes a box. An edit lasts as long as DevTools is attached: closing it
  gives back the window as its program builds it. Ctrl+Z and Ctrl+Y go back and forth over the edits. One client at a time: the last to ask for the document or to
  edit gets the tree's events, and the edits of the one before it are undone.
- **Accessibility** tab: what a screen reader gets for the box.
- DevTools' picture of the window takes clicks and the wheel.

There is no JavaScript and no network: Console and Network stay empty. Of the attributes only `aria-label` can be edited (what a reader gets); for the others DevTools shows the error.

`chrome://inspect` finds the window too: Configure, add `localhost:<port>`, then `inspect fallback` or `inspect`: its picture of the window, with the picker, comes with it (`remoteFrontend=true` in the address does the same).

## Puppeteer and Playwright

Both attach (run on examples/whatsnew with puppeteer-core 25.16 and playwright-core 1.64: `puppeteer.connect({browserURL})`,
`chromium.connectOverCDP(url)`). What goes through the commands above works, what needs a DOM or JavaScript does not:

| | Puppeteer | Playwright |
|---|---|---|
| `page.mouse`, `page.keyboard` | yes | yes |
| a CDP session (`Toolkit.*`, `Page.captureScreenshot`...) | `page.createCDPSession()` | `context.newCDPSession(page)` |
| `page.screenshot()` | yes | no: it evaluates JavaScript first and times out. `Page.captureScreenshot` in a CDP session instead. |
| `page.evaluate`, locators, selectors | no | no |

## Limits

- One window per server (a program with several windows starts one server each, on different ports).
- A timeline's frames come from a ring of 240: a busy program pulled every 250 ms keeps them all; a step that takes longer
  loses the oldest.
- Input arrives as events, not as system input: what reads the system's cursor or key state directly does not see it
  (`Event.injected` says which events these are).
- A screenshot is the next presented frame: a window that is not drawing is woken for it.
- `Toolkit.click` clicks where the box is: a box scrolled out of its view is clicked outside it. `Toolkit.axAction` does
  not depend on where it is.
- While the server runs the accessibility tree is built each frame (`axMs` in the metrics says what that costs).

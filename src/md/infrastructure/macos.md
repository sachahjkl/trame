# Trame on Apple Silicon

## Temporary Ardoise verification

The first probe showed that Rex received the full command, but the shell had a different home directory.
The previous window failure was intermittent. Exercise the installed application and the shell together
on independent Apple runners. Use the same verified helper, release build and assertions as the application.
Check the source tree after applying the proposed change. Keep the application and its toolkit free of
tracing so that instrumentation cannot change the timing of the first frame.

Check the shell's home directory at creation, after transfer and when starting in a requested folder.
Both Macs confirmed the transferred shell and stopped at the previous-pane shortcut. Test the actual
Command-Option-Return binding through the window queue. Control-Option-Return belongs to the terminal.
Select the window's UI state before invoking its input filter. The filter reads the palette state
outside a build. A zero-initialized app stops before either shortcut reaches its destination.
Keep both orders of the model update and the command reply, and require the shell witness for each.
Let the host adopt the probe model through the same path as a server snapshot. On macOS, the next frame
discards a model whose control generation the host has never seen. Check the terminal write before the
first focus request expires. Then require the last tab choice and reject any intermediate choice.
Never print a terminal buffer or environment value. Keep the original time limit and cleanup checks.
Only the application's own workflow can qualify the disk image for publication.

## Shared application services

Strip a LaunchServices process serial number only at the start of the arguments after the executable.
For document applications, the first `--` ends option parsing on Mac. Keep every following word literal.
This keeps a file named `--setup` from changing the application mode.
Require the exact decimal pair. Leave later arguments and malformed values for the application's own parser.

Keep the instance protocol independent of AppKit. A per-user owner receives the existing launch messages on its service thread.
Validate the peer and the optional application identity before delivery. Bound all waits, including shutdown with a partial message.

Use AppKit completion handlers for native file panels. Only the main event loop presents a panel.
Deliver the result through the existing `ui.file_dialog` callback.
Applications request panels inside a nonblocking build. Keep the interface queue independent of worker locks and the chore pool.
Even an immediate failure must reach the next callback drain, within its budget.
Resolve the starting folder on a worker before presentation. Closing the owner during lookup must suppress presentation and release any waiting caller.
A close request invalidates the panel registration before the host decides whether to close the window.
Cancel active requests without waiting for AppKit. A late AppKit completion only releases the native request.
Exercise this boundary with both kinds of native sheet. Drain once while the close decision is pending,
then cancel the close and check that the next drain delivers exactly one cancellation.
If the host cancels closure, register the same window lifetime again with a new panel registration.
Deliver one cancellation for each undelivered result from the old registration, including results that arrived before closure.
Keep the result in the State until the close decision. A destroyed State, a destroyed window, or a new window at the same address cannot receive it.

For clipboard history, inspect declared types before requesting content. A confidential, transient or generated item excludes the whole change.
An application can reject additional types before any provider runs. Even the source identifier can be promised data.
Keep type inspection separate from source inspection. Require the inspected generation when reading the selected format.
Check the pasteboard generation again before returning content. Mark restored items so a history tool can ignore its own writes.
The host can also mark copies from shared text controls. Resolve the window's default source before queuing
the write. A subsequent change of source cannot change the identity of an earlier copy.

Copy application resources into the staged bundle before signing. Keep the application icon and other generated files intact.
Reject ambiguous paths and links that can point outside the bundle.
The action selects the application checkout explicitly. A direct invocation has no implicit source of licence files.
Keep the bytes of `LICENSE` and `THIRD-PARTY-NOTICES` from that root for the whole run.
A resource with the same name must already contain those bytes. Never replace it.
Compare each signed bundle and the detached installation with the same bytes. This also detects a missing file
when a signature is valid but the packager omitted the file before signing.

## Installed update test

Run the previous release as the main executable of a private Hello bundle on the isolated runner.
The updater checks the mapped executable and the account's Applications directory. A temporary HOME or a
tool that passes another executable's path cannot exercise this boundary. Reserve the name without replacing
an existing installation. Keep a separate signed reference with an obsolete resource.

Serve the exact Hello disk image from the installation test on loopback. Sign its manifest with the public
test fixture seed. Reject changes to either file and a different bundle identifier. Compare the entire
installation with the signed reference after each rejection. Require Installed before comparing with the
published bundle, verifying its signature and launching its display check from the same path.

After each refusal and the accepted exchange, reopen the installed path through `setup.launch`.
Give each launch its own private profile and challenge. The reopened process reports its mapped executable,
bundle identifier, version, parent and received challenge.
Keep the launcher alive during verification so a direct child cannot masquerade as a LaunchServices start.
An explicit open of the installed copy also needs its visible-window marker and a normal exit.

For the accepted exchange, open the previous Hello as an AppKit application. Require a Metal submission
whose client pixels match its own WindowServer window. The controller checks that the original installation
is still in place before it lets the update worker start. Use the existing chores to start the updater.
Keep automatic updates off and request a manual check immediately. Require the offer to answer that request.
Keep AppKit pumping during the update.
After Installed, verify the exchange and signature with a deadline before launching the replacement at the same path.

The replacement reports after its own WindowServer match and keeps its window open.
Check both reports against the exact path and challenge, each compiled version and the two distinct PIDs.
Watch the replacement's exit before releasing it. After its first render, wake the previous process through
the native pump and require a reply after that pump processes another turn. A covered window can reply.
Keep both windows open until the controller grants release. Require normal exits after window cleanup.
The replacement removes its report when it accepts the release. Exit from a reused PID alone cannot pass.

Keep the profile gates and updater on workers. Wait for directory changes with deadlines, and keep the interface
on its native event pump. If the controller fails, including when Launch Services refuses the request, cancel the gates.
Only the direct child can be killed. A replacement that started despite a refusal can exit through cancellation or its deadline.

Run the placement checks separately. They exercise a replaced destination, a link and a changed signature
without changing the real installation. Check the mapped executable and the sibling lock in native processes.
Run the manifest tests on the release host too. Signing and verifying an image must work without mounting it.

## Native menus

Finder launches need no shell locale. Read the first preferred language from Foundation and copy the tag before draining the pool.
Use the application's selected language for standard menu labels. Rebuild the menu when the catalogue changes.

AppKit owns one menu bar for the process. The key window supplies the current command set.
Keep standard editing, services, hiding, window management and quitting on AppKit's responder chain.
An application supplies localized labels, command identifiers, shortcuts and state when its commands change.
Menu actions queue the identifier on the originating window and wake its event loop. Never run application code inside menu tracking.
Record each command's position after the events already queued on its window. Freeze the command boundary at the end of each poll.
Consumers can merge commands with key events without changing the existing event slice or the command FIFO.
Two commands can share a position. A command left over from an earlier poll precedes the next slice.
Desktop tests inject copied menu tokens by position in the next event slice. This keeps queue storage and retired event counts private.
Use the same queue as AppKit so tests exercise command ordering without installing a menu.
An application can stop routing commands when the queue accepts a close request, before AppKit processes it.
Discarding pending commands must preserve the menu model and the event slice already handed to the caller.
Switch menus on focus changes. Closing the window must invalidate the targets and release undelivered commands.
Show Command, Option and Shift symbols in shortcut labels. Keep the portable spelling in saved bindings.

## Selected display capture

Opening a capture session must never prompt for permission. Check existing access on a worker.
When an enumeration returns no items, the caller can recheck permission without selecting another source.
List active displays using CoreGraphics metadata only. Never start a stream or enumerate window contents on startup.
Only a caller acting on an explicit selection can ask for displays by ID. Recheck access before using ScreenCaptureKit.
Refuse a missing display. Never substitute the main display or the desktop.
For a composition, require the full list of selected display IDs. Do not infer the list from the desktop layout.
Read selected display identities and geometry before capture. Check them again as the captures finish and before returning the composition.
Discard every frame if access is revoked or a selected display changes. Reject overlapping display rectangles to avoid losing pixels from either display.
Compose at the highest selected scale and leave uncovered pixels transparent. Clip a crop at both endpoints before deriving its size.
Copy the result into the caller's allocator on the worker. A late completion cannot refer to a closed session or the caller's stack.
Keep the macOS 13 deployment target. Share the exact display filter between the screenshot API and the one-frame stream on macOS 13.
See [Selected window capture on macOS](../features/capture-windows-darwin.md) for shared selection and geometry.
Automated checks use synthetic images and callbacks. They never request permission or capture a display.

## Rendering and packaging

AppKit tests share one runner with a fixed time budget. Within a run, build each package once for each
ordered set of compiler definitions. A different set can change the test list or the renderer.
Keep a separate process, log and deadline for every filter. AppKit state must not leak between tests.
Within each executable, select each test once. Repeat a test only when the compiler definitions change.
Never reuse an executable from a previous run or a failed build.

Run session recovery on the native runner. A stopped child, a second live instance and a reused process
identifier must lead to different decisions. macOS owns the crash handler. These checks exercise the
marker files without generating a native crash. Check the log and preference snapshots independently.
Exercise the picker, queued system replies and AppKit replies with revoked preference selections.
Only the AppKit tests that need a native window enable the desktop fixture.
Allow fifteen minutes for the growing suite in the thirty-minute job. The previous suite took more than
eight minutes before these extra builds. Keep the one-minute deadline on each test process.

The runner can use UTC. Check local time in child processes with fixed positive and negative offsets.
Set the zone before the child starts so neither the process cache nor a concurrent test can supply a previous offset.

The terminal test must exercise the same handoff as the editor. Send input through the terminal widget,
check the child's reply in the emulated grid and wait for its workers to release the terminal.
Use a local command with fixed input and an offscreen session. This tests the PTY and Ghostty together.

Large decoded images must not cause another full image pass when a window first draws them.
Prepare straight RGBA on the decoding worker in the chosen blend space. Keep the original pixels available for edits.
Share the prepared storage with the Metal rasterizer and export snapshots. Each owner holds a reference.
Binding a kept texture only installs the storage and metadata. No renderer or window pointer crosses to the decoding worker.
Use copy-on-write for subsequent updates. Reject a different blend space rather than drawing incorrect colors.

Test a document-free start on the installed, signed copy after detaching the image.
Only after that window exits normally can an application test a document with the same installed copy.
Pass the private installation root to the application tool. It owns a fresh fixture below that root.
Keep the copy until the tool exits. A failed document check must stop packaging.
LaunchServices starts a fresh instance with a private log and a one-use marker. No debugger or document is necessary.
An installed application must see the test's private home, configuration and fixture services.
Pass only the requested fixture variables to `open` as separate `--env` arguments before `--args`.
Reject duplicate names and keep the window marker, screenshot path and readiness flag under the harness's control.
Enable capture only with the launch marker or an explicit display check in Hello.
Compare samples from a submitted frame with its visible client area in WindowServer.
Keep the submitted BGRA texture until the comparison worker samples it after GPU completion.
The host rasterizer has no copy of a frame drawn directly on Metal.
An installed editor can show its tabs and caret while every cached line is missing. Count runs of rows with repeated
contrast changes in the document area. The shared check uses any RGB channel so that colored syntax counts.
Each application selects the crop and minimum number of bands. This check cannot identify the words.
For a functional check, the application marks its own window ready only after the requested data is visible.
Ignore other surfaces and earlier frames. A distinct marker binds this condition to the launch nonce and PID.
An ordinary startup check or an older executable cannot satisfy a functional check.
Keep capture and logging on a worker. A uniform surface or a completion without visible content proves nothing.
Only an explicit screenshot request saves a PNG. Capture the verified window by number, including its native frame.
Never include the desktop or other windows. Transfer the private image before requesting shutdown.
Identify the running application by its bundle identifier and resolved private path. Refuse an existing instance.
Request normal termination only after the marker arrives. A crash, timeout or forced cleanup fails the test.
Keep the launcher's run loop active while checking the kernel exit event. A termination request can arrive
inside AppKit's event wait without producing an input event. Wake that wait so the host can process the close request.

The first boundary test is the same `examples/hello` that runs on Linux and Windows.
It exercises a real host, glyphs, editable text and a button. An offscreen quad alone cannot test
AppKit ownership, presentation or text input.

Formula emits a Darwin arm64 Mach-O object. Apple Clang links the object against the SDK and the
Rust text archive. This uses the SDK's framework stubs and the system C runtime.
Link CoreServices for FSEvents in the toolkit and application link plans. The folder tests use real
temporary directories. Separate the initial report from each later edit so the start notification
cannot hide a missing event for an existing file.
Link the SDK's iconv library after the native archives. The libgit2 archive needs its encoding conversion symbols.
Cargo names the arm64 target explicitly. Its output and stamp live under `build/native/darwin-arm64`.
A Linux source stamp cannot qualify an archive for this cache.

Headless tests need no window. They still need a Metal device because Metal has no software adapter.
Select the same device for preload and initialization. Keep explicit software requests on the renderer API strict.

Metal redraws the whole target. Resolve the requested damage region for diagnostics before submission.
Keep the region inactive so a caller can distinguish a full redraw from a skipped frame with zero pixels.

Replay diagnostics need elapsed CPU time for Metal recording and the costs that can vary between otherwise identical frames.
Keep one sample in frame statistics. Take clocks only when the build enables `TRAME_FRAME_TIMINGS`.
Measure command buffer acquisition, frame attachment allocation, stream upload and texture refresh within recording.
Count completed allocations and refreshes, and count calls to the CPU rasterizer.
Leave texture cache hits unmeasured. Record drawable acquisition, intermediate texture allocation, final encoding
and command submission separately from recording. Publish these four times only after commit, so a failed submission
cannot leave a partial sample. Exclude export, pipeline creation and GPU execution.
Sample the preceding offscreen command's status once at recording entry. The surface already owns that command.
Keep that ownership through recording when `frame_end` records a clear without a prior submission.
This sample needs no wait, callback or readback. The command can finish immediately after the sample.
Measure replay heap uploads, immediate buffer allocation and the CPU copy separately. Count new and reused
buffers and report the retained capacity. These times are parts of stream upload, so do not sum them twice.

Hello can draw bundled fonts even if CoreText cannot resolve a system font file.
For emoji presentation, ask CoreText for Apple Color Emoji before trying the ordinary character cascade.
The caller checks coverage and retries the cascade if the emoji face lacks the character.
CoreText can select a face whose color glyphs use Apple bitmap strikes (`sbix`). Read the PNG strikes alongside CBDT.
Share the scaling and atlas path. The vertical origin in `sbix` refers to the bottom of the bitmap.
Test both a bundled strike and a system emoji. A direct draw and a replay can agree when both omit the same glyph.
Check the file and face selected by CoreText separately. A named face such as Helvetica must have
the same PostScript name in both libraries, including when several faces share a collection.
For the [system UI font](../features/system-ui-font.md), CoreText can name an instance of a variable face.
Check the glyph and stem width in both load orders. A correct file and member alone cannot prove the weight.
Run the slot publication tests separately. An allocation failure must leave the face invisible to readers.

AppKit owns the application event queue. A window owns its view and its CAMetalLayer.
Detaching a tab must leave focus in the source until the application commits the move. Order the new window in front
without changing its ability to become key later. For drop targets, use AppKit's front-to-back order of visible normal windows.
Include detached consoles. Exclude panels, hidden and minimized windows. The caller can count windows before providing storage.
An integrated caption handles the system double-click preference. Read the current setting on each double-click.
Minimize, zoom, fill the visible screen or do nothing. Never substitute full screen for filling the desktop.

A capture overlay belongs above the current Space, including another application's full-screen Space.
Activating the application can switch to its document Space. Use a nonactivating NSPanel that can become
key for keyboard selection. Allow it to join every Space as a full-screen auxiliary window. Keep this
policy separate from document windows and sheets.

`Display_Info.serial` identifies a window's cached display information. A move or a display configuration
notification invalidates the cache even when both screens run at the same rate. Inspecteur also needs the
pixel dimensions. A renderer can refresh the cache first, so applications compare serials instead of reading
a transient dirty flag. On Wayland, output membership changes replace global position notifications.
On Linux, cache the dimensions of the same output that supplies the refresh rate. Reuse the RandR reply
or the compositor's output geometry. A separate query can disagree with the mode used for pacing.
Opening a window prepares its layer without ordering it on screen. Applications can initialize
the renderer before showing the window. A hidden startup must never take focus.
The renderer borrows the layer through `Surface_Handles.surface` with backend `.Metal`.
Destroy the rendering surface before the window. Convert points to backing pixels at the view boundary.
Record the global pointer location in desktop points when AppKit delivers each mouse press, move and release.
A tab drag can move the source window before the application consumes the event. Reconstructing the point later loses that location.
Injected events and lost capture have no native location.
Update the drawable size when the window changes screens, even if its size in points stays constant.

The main thread owns NSApplication, the native windows and their event queues.
Each platform poll drains AppKit events for all windows, then returns only the caller's events.
Trame drives the event loop itself. Flush implicit Core Animation transactions before waiting
so the compositor receives layer changes even when the application has no more input.
A worker posts one application-defined wake event per pending window wake.

Acquire a drawable only when a visible surface owes a picture. The layer can block when the drawable pool is full.
Use a dispatch worker with a retained layer, independent request storage and a retained wake target.
Keep one request or one ready drawable per surface. Publish the outcome before waking the loop.
The interface thread owns layer configuration, recording and presentation. It never waits for acquisition or teardown.
Identify a drawable by the layer, backing size and a native revision. Advance the revision on a backing scale,
pixel size, display identity or visibility change. An ordinary move on the same display changes no drawable revision.
Discard an outdated drawable. Keep its slot occupied until the old acquisition finishes, even across a hide and show.
A stale completion releases the slot and can wake the original live loop. A destroyed target cannot wake a reused window.
AppKit's live resize waits in event tracking mode. A drawable completion must wake that mode as well as the normal pump.
Use one tracking-mode run loop source for the application. Coalesce completions on the retained wake target during each resize.
AppKit tracks a single border drag. Only the main thread holds the current window and calls its frame callback.
Forget that window when tracking ends or before destruction. A late wake cannot select the next window without a new completion.
Use the same frame guard as a resize notification.
Keep the normal wake pending when a nested frame, a close or the end of resizing prevents modal delivery.
After a stale completion, the modal frame can request the current drawable without another size change.
A nil drawable can mean the layer still cannot supply a valid image. Retry after about two refreshes at 60 Hz
to avoid immediate repeated requests. Offscreen targets do not acquire drawables.
Measure drawable acquisition on the worker. Measure request to recording entry separately, and publish both only after commit.

Closing a native window and quitting from the application menu request closure from the host.
On a Dock reopen, unhide the application first. If no window is visible, restore one minimized document.
An explicit hide removes a minimized window from the Dock candidates until the host shows it again.
Resident applications can name one hidden owner. If no document can reopen, the owner decides what to show.
With no key window the owner supplies menu commands. A native panel keeps control while it is key.
Quit wakes the owner and leaves every editor intact until the application confirms and saves its work.
Coalesce repeated requests until the owner reads them. Never run application logic inside an AppKit delegate.
Never reveal an overlay, a window the application ordered out or a window awaiting closure.
An explicit raise, such as launch forwarding from a second instance, restores its target before bringing it to the front.
AppKit keeps each window open until the host decides to destroy it.

Keep application shortcuts separate from committed text. AppKit interprets key events for the input method.
Command invokes the shared Ctrl bindings. The native Edit menu uses the same bindings.
Keep Command and physical Control separate on both key edges for web content. Use each event's current flags.
The user can release a modifier before releasing the key.
The view implements NSTextInputClient and converts marked-text offsets from UTF-16 to UTF-8.
The app draws the preedit. AppKit uses the caret rectangle to place its candidate window.
Copy paths from file URLs before the autorelease pool drains. Finder can open a document before the
first document owner registers. Queue the request until a document owner can receive it. A drop retains its destination.
Keep the path spelling that Foundation supplies. Its Unicode encoding can differ from the input.
Rewriting a path to a fixed normalization can change its meaning on a mounted volume.

Keep Finder document requests separate from drag events and the native command menu.
Applications parse their own command line. Register `NSTreatUnknownArgumentsAsOpen` as false before
AppKit starts so a path after `--` does not generate a second request. Path equality cannot identify
the sender: a user can explicitly open the same document again. Preserve every Finder batch in order.
Prefer the key window if it is a document owner. Otherwise use the resident document owner, then any live document owner.
Document owners opt in on their own window. Minimize and loss of focus do not remove eligibility.
Revoke eligibility as soon as the window asks to close. If the application cancels that close, the Host
registers again only if it still has a document handler. Keep an unassigned batch until a live owner opts in.
Native panels and overlays cannot register. A detached view without its own handler does not register.
Only the cold launch can select an isolated profile. Send the second document to the running instance
without arguments so the test cannot start a second profile to handle it.
Keep the Finder image separate from the installed window. Only the private test bundle has the
DevTools connection that identifies the document. Save its client pixels after the warm check.
If the second document opens another editor, its validator must capture that target before disconnecting.
Publish the staged image only after the validator and the test process both succeed.
Only Darwin program tests opt into the offscreen Finder injection hook. Keep the definition out of project
defaults so ordinary builds, tool tests and disk images never acquire it through the test runner.
Keep one process FIFO. Only its head has an assigned owner. The head follows that owner when minimized.
If the owner unregisters or closes, assign the same head again. Requests keep their arrival order without moving between queues.
Select the next owner after the head is taken.
Keep eligibility with the live window so a reused address cannot inherit it. A cancelled close requires a new registration.
Host reads both callbacks before polling or waiting, including callbacks installed after window creation.
A frame consumes at most one batch before the occlusion check. Wake the next frame only when a handler and another batch remain.
Give the owning handler priority. The borrowed handler uses the same storage until it returns.
A transferred batch remains valid after its owner unregisters or closes. Its recipient releases it.
Test Launch Services with two documents and one CDP connection. A fresh connection can hide a restart.
Use Hello to exercise the asynchronous endpoint on the real event loop. Prepare before UI startup, submit
once the window exists and keep pumping Finder events until the worker publishes the listener.
Use `std:sys/darwin` for the process event ABI. Keep the Launch Services exit-status check separate from
the RPC child watch: the installed window and update tests both require the status carried by the event.
Share the observer between those tests. Keep the caller's run loop active until the original exit deadline.
Each test identifies its own process and decides which exit status counts as success.
Use a private copy of the signed bundle. Refuse an existing instance with the same bundle identifier.
Keep the running application object for that exact copy, even if its DevTools server never answers.
Only that object can receive a termination request. A port, a name or a reused PID cannot identify the owner.
Compare the CDP frame identifier with the endpoint printed by the launched application before passing control to a test.
The application owns the fixture contents and the assertions. Its tool borrows a canonical directory for both
documents so the paths from Foundation and the paths in the assertions use the same parent.
AppKit asks for a drag effect before the next frame, so give it the last answer from the destination.
A local drop can ask its destination directly while the source waits.
Exercise the registered view selectors with a private pasteboard as well as a real drag.
Changing only the source mask isolates negotiation from mouse timing and Accessibility permissions.

Use file URLs for both the drag pasteboard and the general pasteboard. This preserves order and
leaves URL escaping to Foundation. Keep clipboard requests in the window command queue so a build
does not enter AppKit. Compare pasteboard change counts because AppKit sends no clipboard notification.
Deferred reads and writes share a serial dispatch queue. The pasteboard owner can stall in a native call.
Bound outstanding work and race completion against an independent deadline. A timeout means no confirmation.
It cannot retract a write that AppKit already started. Skip expired work that has not started yet.
Only the poll transfers replies to a live window. Workers retain a wake target and own their input, never a window pointer.
Dispatch threads have no Formula scratch allocator. Give each operation a temporary arena for PNG filtering and compression.
Keep reply data on the heap so the poll can take it after the arena is gone.
Use a request ID for confirmed writes. Admission does not prove publication.
Reserve a terminal reply before accepting a write. Retain the result if the window cannot grow its event buffer.
Only retire events that the caller actually received. Refusal leaves the prepared payload with the worker that created it.
An explicit empty text representation differs from clearing the pasteboard. Keep its presence separate from its length.
Prepare the PNG on the caller's worker. Transfer its allocation into the offscreen store when the poll reaches that write.
Identify a temporary copy by its publication, never by its contents. A second copy of identical data invalidates the first.
Reserve the high bit for offscreen publications. Compare the native change count on the serial worker immediately before clearing.
AppKit cannot combine that comparison and the clear. Another process can publish between the calls.

Known folders, file opening, Finder reveal and Trash are worker operations. Foundation supplies
the current user's folders without creating them. NSWorkspace selects the item itself in Finder
and returns the result of that request. These calls do not depend on a Trame window or the AppKit pump.

Let Foundation choose the Trash and resolve name collisions. Use its returned URL for undo.
Copy the path before releasing the autorelease pool. A failed Trash operation never falls back
to deletion. Undo must leave an occupied destination intact.

Use Metal directly. A Vulkan translation layer adds a second runtime and another surface lifetime.

Video targets stay on the GPU. Upload the decoder's planes with their row strides and run the Shokado
variants of `video.bento`. Share the crop, rotation, range, matrix and HDR parameters with the other backends.
Generate mipmaps before sampling. The render queue orders conversion and drawing without a CPU wait.
Keep the previous target intact if validation or encoding fails. A video image must reach composition
through its Metal texture because its pixels never enter the CPU rasterizer.
Statistics panels can read presentation feedback inside a nonblocking callback. Read both counters without consuming them.
Keep the registration flags with the active Metal target. On a surface drop, fold both counters into the window's totals
before releasing the handler. Late callbacks can still reach the detached block, but they no longer count for the window.
Leave presentation feedback in counters so the interface does not write a trace.

The virtual display can leave `presentedTime` at zero. Hello can also confirm the image by
comparing the submitted pixels with the visible window's client area from WindowServer.
Capture only Hello's own window. A blank image or GPU completion alone cannot pass.
Keep Bento as the shader source. Check actual output pixels as well as command completion.

An offscreen export needs straight RGBA with alpha, independent of the visible window and its opaque screenshot.
Keep each tile separate until `readback_poll` consumes it. Reject incomplete tiles to prevent missing annotations in an export.
An offscreen read identifies the most recent `frame_end` on that surface. Retire the previous command before
validation so a skipped submission cannot expose stale pixels. A capture already encoded retains its own command
and buffer. A partial CPU frame still has useful pixels when the Metal submission succeeds.

Reserve targets for readback separately. Visible layers use Metal composition.
Visible planes use the same target pool. Invert their homography at screen pixel centers and apply cuts in source texels.
For a minified plane, copy the completed source into a filterable half-float mip chain before projection.
Generating mipmaps directly from a full-float texture requires hardware filtering that some Metal devices lack.

Draw ordinary rectangles and text with the frame shaders on Metal. Retina doubles each dimension.
Rasterizing on the host makes even a hover pay for four times as many pixels, plus a full upload.
Keep the frame in the command buffer through layer composition, capture and presentation.
Preserve batch order and the target blend space. Use the reference rasterizer for unsupported runs.
A replay batch indexes the recorded heaps, even inside a filtered layer.
Keep the recorded tables separate from the frame tables. Compose the replay transform with each slot at draw time.
Keep a small set of shared buffers for immediate instances and tables on each renderer. Tower's cold replay
spent up to 1.82 seconds in stream upload for 280 KB on Apple's virtual GPU. Avoid a new allocation per frame.
The CPU can write a buffer again only when its last command completed, failed or was abandoned before commit.
Separate submissions can share a command. They still need distinct buffers until that command ends.
Use three slots for normal drawable rotation. Grow a free slot to the next power of two.
Keep at most 4 MiB per slot, eight times the rounded size of the Tower stream. A large document cannot
raise the retained capacity above 12 MiB. If all slots are busy or a submission exceeds the limit, allocate
a temporary buffer of the requested size. Never wait for a slot or overwrite pending data.
The command retains each encoded buffer. Renderer destruction can release its own references immediately.
Read back two different solid colors drawn with the same buffer after completion. This checks both reuse and visibility.
Apply picture clips in slot coordinates and outer clips in screen coordinates. A cached line can have a baseline of zero
until replay positions it in the document. Culling it before translation removes the text after the first frame.
Rasterize each uninterrupted run of ordinary draws into premultiplied pixels. Composite each run in recorded order.
A batch can contain a layer image and ordinary foreground rectangles. The boundary is the instance, not the batch.
Keep intermediate textures in the layer's blend space. Convert straight colors for the LUT and matrices.
Upload a fresh texture for each CPU write. A prior command can still read the previous texture under the same pool handle.
Encode filters, the last color conversion, capture and presentation in one command buffer. No CPU readback joins those steps.
Reuse the filter constants and Gaussian taps from the other backends. Dispatch spatial filters over the output dimensions.
The reduced blur pyramid changes resolution at each step. Only the composite expands the final image to screen pixels.
Each composite invocation owns one destination pixel. It can read that pixel for CSS blending without a separate snapshot.
Cache the filtered source in this case. A cached blend result also depends on the background.
Backdrop filters need a snapshot before the foreground changes the destination. Blit only the requested rectangle.
The snapshot stays in screen coordinates. Transform the clip around it, then repeat edge texels during filtering and enlargement.
The first mask has no previous coverage. Bind its own layer to both inputs, and read only the second input.
Combine subsequent masks in sRGB. Apply their coverage in the content's original blend space before filtering.

An annotation can cast a shadow. Rasterize the group once, blur its alpha, then place the tinted shadow behind the original group.
Keep this work on the export worker. Include pixels beyond tile edges when they contribute to the visible shadow.
Never silently flatten a filter that the worker cannot apply.

Capture the final Metal texture in the same command buffer as the draw. A screenshot must include
the Bento pass and must never wait for the GPU on the interface thread. An abandoned ticket can
outlive a surface switch. Keep its GPU resources alive independently of the caller.
Test a different foreground colour after each Finder event. A cached image cannot pass both checks.
The WindowServer test remains independent: the renderer can capture a frame without displaying it.

Package one signed application. Test a copy from the mounted disk image after detaching it.
Keep the [Finder layout](finder-layout.md) in the packaging tool. Applications supply their own artwork.
The bundle identifier establishes identity. It must never select a design.
After signature verification, compare the installed Info.plist and main executable with the signed staging bundle.
Use the executable name from the packaging inputs. Require regular files and reject links along the bundle paths.
This binds the installed bundle identifier, version and executable to the signed application without starting it.
Record the verified identity in the installation test log before any installed launch.
Give the installed window check its own fresh profile, including when an argument selects Atelier's workspace.
Set `HOME` and `CFFIXED_USER_HOME` to the same private directory so both POSIX and Foundation use the profile.
Keep temporary files and each XDG folder under that profile. Keep it separate from the direct executable check's profile.
Pass the environment to Launch Services for this copy only. Direct toolbox callers keep control of their fixture environment.
Keep the profile until the window check finishes its process cleanup.
Keep the Finder debug bundle in its own temporary directory. Give that path only to the fixture command.
Give every cold Finder launch a private home, even when it has no application arguments.
The browser profile selected by `{profile}` stays separate from the system home. Put both in the test directory.
Keep all environment entries before the first document and all application arguments after it.
Send the second document to the same process without changing its environment or profile.
Require a new release executable before staging the disk image. The default development build can include DevTools.
Compare the release version to the package metadata. A program can print its display name or its executable name.
Match the complete version before optional parenthesized build details. Later lines cannot replace the first line.
Compare the Mach-O deployment target with the plist so testing on a newer runner cannot hide a mismatch.
Use the same check for packaged binaries and standalone test executables. Reject additional architectures,
non-system dependencies and signatures other than valid ad hoc signatures. The SDK version can differ from the minimum.
This catches dependencies on the build directory and on the installer volume.
Read loader commands and imports with `std:binary/macho`. A formatted `otool` line cannot delimit an untrusted install name.
An autonomous executable uses `/usr/lib/dyld` and absolute system libraries. A weak library still needs a system path.
Reject run paths and loader environment commands even if the current imports use absolute paths.
Keep the macOS 13 policy here in Trame. A hard import of a newer API can prevent launch before a version check runs.
Weak imports permit a runtime availability check. Objective-C selectors and class names resolved at runtime are data.
Check the known address synchronization functions and ScreenCaptureKit classes, without claiming full SDK availability coverage.
Only isolated macOS runners can opt into the desktop test.

Prepare the release download from the disk image that passed the installed application test.
Rebuilding on the release runner loses the link between the test and the download.
The release workflow verifies the signed source and supplies its exact commit.
Use the latest push run for the release branch and commit. Require its current attempt to pass.
Most programs use `master`. Ivoire uses `main`. Tower tests `release/<version>` before advancing `master`.
GitHub lists artifacts by run, so reject artifacts from before the current attempt.
Check the run again after downloading in case a new attempt started during the transfer.
Verify the archive against the GitHub metadata before streaming its only member to a regular file.
Keep the ZIP outside the upload directory. Publish the disk image and checksum with the signed update manifest.

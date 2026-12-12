# Roadmap

## Now

- **Suite updates and downstream checks.** Compare the applications' actual inputs, then test a candidate before tagging it.
  Use Formula vendor for declared inputs. [Suite dependencies](src/md/infrastructure/consolidation.md#suite-dependencies).

- **Wren drops its last copies.** Each program is a thin layer over the toolkit: what it does again
  that the toolkit has goes. Tower's copies are gone; Wren's remaining copies are its WHATWG `Headers` parsing,
  sub-second DevTools duration words, `remote_methods` JSON writer, session-restore crash banner/marker, and
  `wrentool` changelog/release tools.

- **The programs' trees on `ui.tree`.** classeur's folders, Wren's and Tower's outlines move onto
  `ui.tree` / `ui.file_tree` (as plume's side tree already does). A person sees one explorer in every program. Intent:
  [src/md/features/tree-view.md](src/md/features/tree-view.md).

## Next

- **Stable widget identity and safe API contracts.** Check identity, lifetimes and scope errors before a user loses state.
  [Commands and state](src/md/infrastructure/consolidation.md#commands-and-state).
- **Inspect layout and reproduce failures.** Explain constraints and replay input against the same examples across languages and scales.
  [Development tools](src/md/infrastructure/consolidation.md#development-tools).
- **Panel layouts and keyboard access.** Adopt named workspaces in Tower. Switch layouts and recover windows without a pointer.
  [Interaction](src/md/infrastructure/consolidation.md#interaction).
- **Shared operations and diagnostics.** Share one read across interested views. Keep operations visible after a view closes.
  Show progress and errors consistently. Detect blocked frames.
  [Runtime](src/md/infrastructure/consolidation.md#runtime).

- **Realign `froment.software`, `sacha.house`, downstream repos, and GitHub repository rename.** Rename the legacy
  repository to `sachahjkl/trame` (with a classic English tombstone notice at the old name), update
  `froment.software` and `sacha.house` descriptions to reference Trame, and realign all 12 downstream programs onto
  `trame:` and `https://trame.froment.software/`.
- **Suite-wide naming and documentation pass.** Uniformise program name casing across every program, README, site and
  Atelier's catalogue, and add the newest programs (Plume, Galerie, Ardoise) everywhere the suite is listed.
- **The file tree's operations under way, shown.** A long copy or move of a file tree shows its progress in its row
  and in the window's taskbar button, and can be stopped.
- **A picture's upload off the interface's thread.** A large picture's premultiplication and copy run on the decode's
  worker: Direct3D 11 makes the texture with its pixels there (a free-threaded device), Vulkan copies them from a
  buffer that worker fills; the interface's thread only registers it. The staged upload's 2 ms a frame goes too. Intent:
  [src/md/features/staged-upload.md](src/md/features/staged-upload.md).
- **The update of an install for everyone.** The updater downloads and checks as now; "Restart to update" then starts
  the installed program elevated (`--system update <file>`), which checks the signature again with its own key and
  places the file, in one prompt per update. Until then such an install says that an administrator updates it. Intent:
  [src/md/features/install-scope.md](src/md/features/install-scope.md).
- **The programs offer the install for everyone.** Each program takes the new Trame: most change nothing
  (`Setup_Options.scopes` is every scope by default); a task manager calls `task_manager_start(args)` and drops its
  hand-off; a program that must stay per person gives `scopes = {.User}`. `--install --everyone` on the command line
  comes with it. Intent: [src/md/features/install-scope.md](src/md/features/install-scope.md).
- **A de-elevated start for an elevated program.** An administrator's elevated classeur (or a task manager that
  Ctrl+Shift+Esc started elevated) keeps Open, Open with and the terminal: on Windows the toolkit asks Explorer's shell, which runs
  at medium integrity, to start them (`IShellDispatch2::ShellExecute` through the desktop's `IShellView`), so the
  handler runs with the person's own token and never with the administrator's. On Linux there is no such way for
  root: no process of the user's session takes requests from root by design, and `sudo -u` would trust the user's
  environment and files from root, so a root program keeps refusing. Intent:
  [src/md/features/elevated-process.md](src/md/features/elevated-process.md).
- **cliche and Tower draw with `ui.Mark_Editor`.** cliche drops its editor's model, painter and canvas for
  the toolkit's and keeps its window, its words and its outputs; Tower opens the editor on a picture of its
  viewer or of its composer, and the result replaces the attachment. Intent:
  [src/md/features/mark-editor.md](src/md/features/mark-editor.md).
- **The rest of cliche's marks in `trame:marks`.** Speech balloons, step numbers, the magnifier, stickers, shadows and the
  picture's own operations (turn, mirror, resize, margins, cut out a band), each with its figures and its tests, when a
  program needs it. Intent: [src/md/features/mark-editor.md](src/md/features/mark-editor.md).
- **trame-file-picker as a Nix package.** The flake builds the compiler and the test fonts, no program of the
  repository: a package of trame-file-picker needs the native library's crates vendored (`importCargoLock`) and the
  portal's files installed with its store path in their `Exec=`. Then NixOS's portal configuration names it with no
  hand edit. Intent: [src/md/features/file-picker.md](src/md/features/file-picker.md).
- **The file picker's window a child of the asking program's.** The portal gives the caller's window (`x11:<id>`,
  `wayland:<handle>`); the picker's window then stays over it and moves with it. It needs `xdg-foreign` on Wayland
  and `WM_TRANSIENT_FOR` on X11 in the platform layer, and a `--parent` option of trame-file-picker. Intent:
  [src/md/features/file-picker.md](src/md/features/file-picker.md).
- **Measure `trame:filesearch` on a Windows home folder.** classeur's search and palette use `trame:filesearch` and
  `ui.Palette_Files` already. Left: the time and the memory of an index of a whole Windows home, before a whole home
  is the default there. Intent: [src/md/features/file-search.md](src/md/features/file-search.md).
- **X11's vblank timing seen on a real screen.** The Present extension's answers are read, but the virtual desktop's
  software renderer draws with PutImage and never answers: run the desktop test on an X11 session with a GPU to see
  frames start just in time there too. Intent: [src/md/infrastructure/vblank.md](src/md/infrastructure/vblank.md).
- **Every program on the spacing scale.** Tower and Wren stop keeping values or scales of their own, as papier,
  classeur, inspecteur, atelier and cliche already do. Intent: [src/md/features/spacing.md](src/md/features/spacing.md).
- **The last settings that Wren copies.** Wren drops its `browser.frame.*` for the toolkit's `rendering.frame_rate`
  (`Standard_Targets.pacer`, since 0.269), and its own text backend, emoji and renderer settings. (The
  desktop's and the motion's are the standard `Session` and `Appearance` sets; the window's place and the rows' look are
  the toolkit's since 0.265; an FPS display is Tower's alone, so it stays its own.)
- **Wren's devtools fold by the toolkit's rule.** Wren's Network split becomes a `ui.Side_Panel`: it folds to a rail
  when the content would get less than its least, as papier's list, the settings and the views do. Intent:
  [src/md/features/side-panels.md](src/md/features/side-panels.md).
- **Platforms that plug in and out, toward macOS.** The toolkit's packages compile for macOS in its CI (`tk ci`,
  `-check:darwin_arm64`), and every portable file names the system's facts, not the system (`SYSTEM_DIRECT3D`,
  `font.SYSTEM_RASTERIZER`); papier, classeur, inspecteur and cliche check theirs for macOS. What is left: opencode
  native and Wren check theirs. (The native library's links stay beside their `foreign` blocks, in
  `font/backend_native.fm` and `mermaid.fm`: a `foreign import` is its file's.) A window there draws with the
  Vulkan backend over MoltenVK, once it has a Metal surface (`VK_EXT_metal_surface`); until then macOS compiles and
  draws nothing.
- **No test that crashes by chance on Linux.** Two CI runs stopped on an illegal instruction (an assertion or a bounds
  check) that no local run made again: once in `plugins`, twice in `process` (`each_signal_is_its_own`, each time
  while another test of the package started a child). Every start of the toolkit now goes through `process.start`'s
  one lock ([src/md/features/child-processes.md](src/md/features/child-processes.md)). A crash now names its place on Linux too
  (`trame:testkit/crashsite`); left: the next such run's report read and its cause fixed.

- **The programs on the shared start, restart, order and status pieces.** Each program replaces its own copy:
  `process.run` and `process.start` for its children (socle, atelier, inspecteur, classeur), `host.restart_after_exit`
  for remaining `launch_after` copies, `ui.Status_Line` for remaining `say` copies, and `ascii.compare_natural` for classeur's
  `name_compare`. Intent: [src/md/features/child-processes.md](src/md/features/child-processes.md),
  [src/md/features/program-start.md](src/md/features/program-start.md).
- **The programs on the shared second start, files, Mermaid, "Open with" and watcher.** Remaining programs drop their
  own copy: `instance.Launch` and `host.instance_serve` for second start, `prefs_page.program_files` and `prefs_open`,
  `trame:markdown`'s Mermaid (Tower), `ui.Open_With` (classeur) and `fsx.Watch` (classeur). Intent:
  [src/md/features/second-start.md](src/md/features/second-start.md),
  [src/md/features/program-files.md](src/md/features/program-files.md).
- **A trackpad swipe reader.** A two-finger swipe goes back and forward in any program, as it does in Tower.
- **Recordings on the card for AMD and Intel.** The same path through VA-API: its RGB surface exported to the compositor
  (`vaExportSurfaceHandle`), VAProcPipeline for the NV12, the kernel's fences for the wait. Intent:
  [src/md/features/gpu-recording.md](src/md/features/gpu-recording.md).
- **Recordings on the card on Windows.** Windows.Graphics.Capture's texture to a D3D11 video processor (NV12, BT.709), then
  NVENC or Media Foundation on that device: a recording no longer reads each frame back through a staging texture.
  Intent: [src/md/features/gpu-recording.md](src/md/features/gpu-recording.md).
- **ShojiWM's capture without a readback.** Four changes of the compositor: dmabufs in ext_image_copy_capture's
  constraints (windows can then be recorded on the card), the capture mirror kept between frames, a shared memory copy
  that waits for its fence off the render thread, and damage for outputs. Every recorder then stops slowing the desktop.
- **cliche records on the card.** It opens its MP4 streams with `encode` and passes `f.gpu`; it keeps the file when the
  encoder fails in the middle. A recording then leaves the desktop's pace alone.

## Later

- **Migrate applications after the APIs settle.** Use `trame migrate` for repeated changes that are safer or faster to automate.
  Start with commands. Preview the changes, flag ambiguous calls and test each application in isolation.
  [Components and adoption](src/md/infrastructure/consolidation.md#components-and-adoption).
- **Shared components and project creation.** Extract components from real programs, exercise them in the catalogue and use them in new projects.
  [Components and adoption](src/md/infrastructure/consolidation.md#components-and-adoption).

- **An eyedropper for the colour picker.** A person picks a colour anywhere on the screen: `platform` grabs the
  pointer outside the window, shows a magnifier and gives the pixel under the click (Windows' screen DC, X11's
  root window, Wayland's portal `PickColor`); the picker then shows its button. Intent:
  [src/md/features/color-picker.md](src/md/features/color-picker.md).
- **The first frame on the CPU, checked on Windows hardware.** The Direct3D 12 stage is measured on WARP (a picture 70 ms
  sooner): run hello and fidget on a machine with a GPU, read the start marks, and record the screen across the switch
  (no blank frame).
  Intent: [src/md/infrastructure/cpu-first-frames.md](src/md/infrastructure/cpu-first-frames.md).
- **CPU frames until the device is ready.** The renderer stays in its CPU stage until the device and the pipelines are
  made, without a wait: input is answered during the 100 to 200 ms the GPU still takes on lavapipe. It needs a wake from
  the device's thread. Intent: [src/md/infrastructure/cpu-first-frames.md](src/md/infrastructure/cpu-first-frames.md).
- **The cost of an idle device on Windows.** A hidden program rests on Direct3D 12 as on Linux; measure what an idle
  Direct3D 12 device costs a hidden tray program, to choose `Shared.rest_after` there. Intent: [src/md/infrastructure/device-rest.md](src/md/infrastructure/device-rest.md).
- **A wake that shows at once.** The first frame after a rest waits for the device and its first pipelines (about the
  time of a start's first frame: 0.4 to 0.7 s on a loaded lavapipe). A CPU frame on the window being shown, or the
  pipelines of before the rest made on the wake's thread, would hide it. Intent:
  [src/md/infrastructure/device-rest.md](src/md/infrastructure/device-rest.md).

- **An install for everyone under an earlier name.** The setup offers to replace it, in the one prompt of an install
  for everyone: the new machine half, then the earlier one goes. Until then the adoption says that an administrator
  replaces it. Intent: [src/md/features/identity-change.md](src/md/features/identity-change.md).
- **A frame scrubber in the debug window.** The last seconds of a program's panel values kept per frame, and a timeline
  to step back and forth through them: a glitch is seen again frame by frame. Intent:
  [src/md/features/debug-panel.md](src/md/features/debug-panel.md).
- **A log console in the debug window.** The program's log (`trame:log`) as a tab: filtered by level and words, the last
  lines kept in a ring, a line's source opened. Intent: [src/md/features/debug-panel.md](src/md/features/debug-panel.md).
- **A value recorder in the debug window.** Any number of a panel plotted over time on demand, with no
  `ui.Value_History` written by the program: the surface samples the values it is asked to follow each frame.
  Intent: [src/md/features/debug-panel.md](src/md/features/debug-panel.md).
- **Debug panels of a program on another machine.** The debug window of one program drives the panels of the same
  program on another machine through the devtools' `Toolkit.debug*` over `trame:remote`. Intent:
  [src/md/features/debug-panel.md](src/md/features/debug-panel.md).

- **A launcher, a program of the suite.** One key, anywhere, opens a palette: a program, a file (`trame:filesearch`), a
  sum, a command of the suite's programs, papier's history; the first result in a few milliseconds and the keyboard
  never lost. It is worth doing only very well, so its design comes first, and a system each: the global key and the
  list of programs come from the Start menu on Windows, from `.desktop` files and the compositor on Linux (Wayland and
  X11 differ), from `/Applications` on macOS. Its intent comes after `trame:filesearch`.
- **An image viewer, a program of the suite.** A picture opens at once and the folder's others follow with the arrows;
  crop, turn and mark it. `trame:image`'s decoders, the thumbnails and the picture cache are there; it sits between cliche
  (capturing) and classeur (filing). After the launcher.
- **An archive as a file source.** A zip or a tar opens as a folder in every program's file dialog, and its files are
  copied out. classeur already browses zip, tar and tar.gz read-only over `trame:archive` (`fs/archive.fm`); the
  toolkit side is a `ui.File_Source` wrapper over another source, its reads off the interface's thread. Intent to
  write: the formats, read only or written, the index of a large archive.
- **Tab tear-off and a tab dropped on another window.** A tab dragged out of its row opens in a new window; dropped on
  another window's row, it moves there. `ui/reorder.fm` says when a drag leaves the row and where it lands; where
  positions are not known (Wayland), a system drag carries the tab. classeur and Wren drop their own.
- **A dock's tab dragged out of the window, and back.** A dock stack's tab dragged past the window's edge becomes a
  window of its own that follows the pointer, and dropped on a stack's strip of any window it docks there again, its
  content's state kept. Borrowed from Wren's tab drag (`browser/tab_drag.fm`: the captured pointer, the window held
  where the tab was, xdg-toplevel-drag on Wayland or a system drag where positions are not known); today a dock's tab
  only floats inside its window.
- **Places, volumes and network locations in the file picker.** The places column shows the drives with their free
  space and the mounted shares, and the path bar opens `smb://`, `sftp://` and `trash:///`. classeur's volumes,
  locations and mDNS reader move to `trame:platform` and `trame:fsx`.
- **An application catalog.** The programs found from the desktop's menu entries, with their icons, and a process tied
  to its application. inspecteur's reader moves to `trame:desktop` (`apps`, `app_of`); the launcher uses it.
- **A picture view.** A picture or a diagram opens in a view fitted to the window, zoomed, panned, copied or saved.
  A view of `ui` over `ui.preview_image`; Tower, papier, cliche and classeur drop their own wrappers.
- **A log view.** Entries with their time, level and source, a filter by level with counts, follow, search and copy.
  One view of `ui` for inspecteur's journal, Wren's console, socle's apply log and the toolkit's Diagnostics.
- **Name patterns.** A file name made from a pattern ({name}, {ext}, {n:3}, {date}, {time}) the same way in cliche's
  saves, classeur's batch rename, papier's Save as and feuille's page extracts.
- **Wren's crash stacks and poison allocator for every program.** A crash report with a named stack in every program,
  and freed memory caught in the checks. Wren's `crashtrace` and `poison.fm` move to `trame:crash` and `trame:testkit`.
- **papier's thumbnails on `ui.Thumb_Cache`.** papier keys a thumbnail by its content's hash: the cache takes a key
  that is not a path, and papier drops `thumbs.fm`.
- **cliche's history grid on the table's cards.** Its grid and thumbnails become a `ui.Table` card view and
  `ui.Thumb_Cache`.
- **feuille's marks on `trame:marks`.** Once the mark editor is in, feuille's text and shapes on a page use it, in page
  points, and its PDF writer stamps them.
- **Wren on the toolkit's lints, test scheduler and DevTools server.** Wren drops its globals and case lints, its test
  scheduler and its CDP server for `tests/globals`, `tools/run_tests` and `trame:devtools`.
- **classeur's tab reorder on `ui/reorder.fm`.** Its own slot and drag code goes; its drop onto another panel stays,
  with the tear-off above.

- **A node graph's links from the keyboard and in the accessibility tree.** A selected node's links listed for a screen
  reader, and a key that walks them and selects one (Delete removes it), as Alt+wheel does for the pointer. Intent:
  [src/md/features/node-graph.md](src/md/features/node-graph.md).
- **Image nodes for a second program.** cliche's node catalogue of image transformations moves next to `trame:flowgraph`
  when papier or classeur gets workflows of its own; the graph's add palette (`ui.flow_palette`, a right click, a link
  dropped in the void) is the toolkit's already.

- **Personal keys and aliases in Wren.** A person sets a key or an alias for a command the same way in every program:
  papier, classeur, inspecteur, cliche and Tower read the toolkit's keymap; Wren moves to it last (its
  `Command.name` becomes `ui.Command.id`). Intent: [src/md/features/keymap.md](src/md/features/keymap.md), "Migration".
- **Binary delta updates.** Releases ship a signed binary patch alongside the full executable so `trame:update` downloads
  only the changed bytes between versions and reconstructs the verified target binary locally, cutting update download
  size and wait time on slow connections. Intent: [src/md/features/updates.md](src/md/features/updates.md).

## Maybe

- **Native SFTP and SMB sources.** A `File_Source` over an SFTP client and one over SMB, built into the native
  library: `sftp://` on Windows too, and no gvfs on Linux. Today a share is mounted by the system and read as a path
  (`trame:location`). It waits for a need the mounts do not meet; its cost is keys, agents, `known_hosts` and passwords.
  Intent: [src/md/features/locations.md](src/md/features/locations.md).

- **A whole-disk file index on Windows.** What Everything does: NTFS's master file table read once and its change
  journal followed, every file of every disk found in milliseconds. It needs a privileged reader, a service installed
  with the program; it waits for a decision on whether the suite installs a service at all, and for `trame:filesearch` on
  trees to be in use. Intent: [src/md/features/file-search.md](src/md/features/file-search.md), "Windows".
- **A video and audio player inside a program.** A program plays a video or a sound in place, not in the system's
  program. The way open: decode with the system (Media Foundation on Windows, VA-API on Linux) into
  `src/render/video.fm`'s frames. It waits for a very light player, a library or a design, on Windows and Linux, that
  adds almost nothing to a program's size.

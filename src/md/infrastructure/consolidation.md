# Trame across the suite

The numbers refer to the original review, not delivery order. Existing components come first.
Each change starts with a failing case in a real program. Move shared behaviour to Trame and keep application policy local.
Use the existing feature notes for detailed decisions. The [roadmap](../../../ROADMAP.md) tracks outstanding work.

## Suite dependencies

- **21. One source for each input.** Formula owns resolution, updates, copies and hashes. Use `std:vendor` for the
  same local inventory as `formula vendor list`. Never parse its displayed table or implement a second resolver.
  Trame joins that inventory with each application's Nix pins and checkout. Compare full revisions, not displayed prefixes.
  A missing checkout, a modified copy and an unreadable lock must be distinct from a match. A match says nothing about tests.
  Formula shortens commits in its inventory. Read the full revision and tree fingerprint with its pin reader.
  A vendor-only project needs a verified Trame input. Report its version separately from its copy integrity.
  If a checkout also exists, report the two owners even when their commits agree.
  Before replacing a submodule, build a pilot from a clean clone and a Nix source archive. Check native libraries,
  shaders and tools as well as modules. Keep one owner of the source after the switch. Compare the candidate with the
  exact revision tested. Show test results only for that pair. Use the existing release and deployment tools.
- **22. Downstream checks before tags.** Test a Formula candidate against Trame, then Trame against application revisions
  in isolated directories. Start with Tower's tabs and Classeur's sidebar. Expand to every consumer. Run expensive jobs
  with bounded concurrency. A broken API must name the consumer and block publication. Never alter a developer checkout.
  Run one consumer at a time in disposable Git clones. Test committed HEADs, including unpublished local commits.
  Override the Nix input as well as the submodule so native libraries and the compiler follow the candidate.
  Run inside the consumer's shell: Tower's renderer fails in the toolkit shell. Check again after a release merge.
  Keep the check outside the writer. A failed check wrote no release files and must never reset concurrent edits.
  Recheck HEAD and the working tree after testing, before handing control to the writer.
  CI pins published Classeur and Tower commits. Separate jobs keep both results visible when one program fails.
  Snapshot all selected application HEADs before the first clone. Compare each clone with its snapshot and
  recheck all sources after the last test. Otherwise a change to the first application can escape detection.
  Build Designer with the Windows release flags before tagging. A debug build missed a compiler failure
  when the optimizer grew its operand tables while lowering a comparison in `field_init_value_span`.
  Windows demo archives do not depend on Designer. Upload the archives as soon as they are complete.
  A compiler failure on Designer must fail the release job without withholding completed downloads.
  A repair run for those archives uses the original tag and skips unrelated packages. Keep existing binaries intact.
  For a compiler failure, prepare Formula from the workflow revision before checking out the original tag.
  This keeps the released Designer sources exact while using the corrected compiler. Verify the checksum before upload.

## Commands and state

- **1. One action.** The application can use an enum internally. Each command's stable text ID persists across
  versions. Trame owns presentation and routing, never a global list of application verbs. One state supplies visible,
  enabled, disabled reason and checked. Recheck availability at dispatch. Preserve deferred execution for commands
  that free data. Test Tower's Statistics through a toolbar, overflow menu, shortcut and palette, including a stale choice.
- **3. Logical state before geometry.** Use the [views](../features/views.md) toggle regression as the first case.
  Test focus, selection, menu availability and tab activation before and after the body builds. A missing layout is
  not a closed view. Keep previous-frame geometry explicit in APIs that need it.
- **2. Typed widget keys.** Separate labels from stable IDs and scope repeated IDs by record, not row index.
  Rename and reorder translated rows while editing. Keep focus and selection. A duplicate reports both source locations.
- **4. Options by role.** Move presentation-specific settings into groups when a real caller benefits. Start with
  views. Check default placement, rail folding, tab strips and floating sizes across all consumers before removing old fields.
- **5. Formula contracts.** Use compile-fail cases for negated deferred scopes, copies of owned surfaces, escaping
  temporary storage and blocking calls from UI code. Keep runtime checks for dynamic dispatch. Remove a lint only
  when the compiler catches its cases.

## Interaction

- **6. Panel discovery.** Expose all panels under View and in the palette. Recover a detached view after monitor removal.
  Reset a damaged layout, lock movement and explain detachment on first use without taking permanent space.
- **7. Workspaces.** Store named layouts using stable view and instance IDs. Restore tabs, splits, proportions and
  windows after restart. Switch layouts without reopening documents or losing selection.
  Reserve the first slash in a stored view key for the boundary between the kind and its instance.
  A kind has a nonempty ID without slashes. An instance can name a document path, including more slashes.
- **8. Keyboard.** Exercise focus groups, tabs, splitters, trees, menus and drag alternatives without a mouse.
  Escape returns focus to the invoking control, even after its list changes.
- **11. Small interactions.** Cover edge scrolling, temporary folder expansion, paste feedback, shortcuts, disabled
  reasons, undo from notifications and list position after deletion. Test each with keyboard and pointer.
- **20. Accessibility.** Extend the Linux bridge to text ranges and asynchronous announcements. Test high contrast,
  reduced motion and font scaling. Check the same tasks with Orca and NVDA, beyond tree snapshots.

## Development tools

- **12. Layout inspector.** Extend DevTools with the source, key path, requested and final bounds, limiting ancestor,
  colours, input owner, focus, animation, accessibility and build and draw costs. Explain a clipped translated label.
- **13. Replay.** Record input, focus, window changes, actions and task completions. Exclude secrets and private text
  by default. Replay a panel regression in a headless session without real time or network access.
  Drop typed characters before they enter the recorder. Keep one missing-input step per burst so a replay
  cannot silently run a later action on the wrong input. Only explicit, synthetic test events can supply text.
  Pictures and widget labels are separate data and can still show the document.
- **14. Visual diagnostics.** Locate duplicate keys, clipping, overflow, occlusion, bad contrast, missing names,
  unreachable controls, small targets and unintended gaps. Distinguish deliberate clipping from a broken layout.
- **15. Test matrix.** Reuse the same fixtures across themes, densities, window sizes, DPI, languages, long labels,
  large fonts and reduced motion. Assert geometry and behaviour. Save pictures on failure.
- **16. Component catalogue.** Use live examples for the showcase, Designer and documentation. Show states, options,
  copyable Formula, keyboard use and accessibility. Compile each published example.

## Runtime

- **17. Frame costs.** Separate application work, layout, text, drawing, allocations, GPU waits and blocking calls.
  Report the source of a deliberately blocked test frame. Keep timing tests opt-in.
- **18. Large data.** Finish [worker uploads](../features/staged-upload.md), tree virtualisation, text reuse and
  incremental accessibility. Count visits during pointer movement over a million rows. Bound work by visible rows.
- **19. Task ownership.** Bind jobs to view lifetimes, supersede searches, share equal requests and prioritise visible
  data. Deliver two replies out of order after closing one consumer. Only the live consumer gets the latest reply.
- **9. Loading, empty and error states.** Share delayed progress, no results, offline, access denied, details and retry.
  Complete a fast request before the indicator appears. A retry clears the previous failure.
- **10. Operations.** Reuse task ownership for copies, downloads, exports, indexing, encoding, installation and updates.
  Show progress and recent results across views. Offer cancellation and retry only when the operation supports them.

## Components and adoption

- **Shared components.** Inventory existing APIs first. Start with a log view, a diff view and a property grid.
  Then cover images, timelines, charts, breadcrumbs, token fields, split buttons, guided forms, inspectors and contextual
  command bars. Prove each extraction in two uses before adding another abstraction.
- **23. Project creation.** Generate a runnable application with theme, settings, commands, translations, updates,
  a Formula tool, headless tests, Nix, CI, release files and site. Build and test a fresh generated project offline.
- **24. Remove obsolete paths.** Find duplicate implementations, stale names, unused options and outdated build paths.
  Migrate callers and docs in the same change. A clean checkout must pass the downstream checks without aliases.
  Once the APIs settle, automate repeated edits with `trame migrate` when the tool saves work or reduces risk.
  Start with command tables. Use Formula's syntax and symbol information to distinguish toolkit calls from local
  helpers. Preserve IDs and local policy for focus, shortcuts and deferred execution. Report ambiguous sites with
  file and line. Never guess a command ID or change a binding to resolve a conflict.
  Preview the diff by default. Apply changes in an isolated checkout and run the application's checks before
  offering a patch against the original revision. A second run must produce no edits. Use the Tower and Classeur
  migrations as fixtures, including a stale palette choice and a command that loses its session.

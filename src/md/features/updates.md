# A program's updates

`trame:update` verifies and places releases. `prefs_page.Updates` supplies the product, its policy and its installation
target. The application decides where to show `update.notice` and when to restart.

## Why in prefs_page and not in update

The release tools import `update` without any window system. Only `prefs_page` knows both the setup record and the
updater. It binds the [installation target](update-record.md) to the executable placement callbacks. The worker sees no
mutable setup choices or window state. Keep this target at a stable address through `updates_stop`. During a network
request the worker can outlive the application logger. Its thread owns its allocations and has no application logger.

## Decisions

- **A frame reads a published status.** The updater owns the mutable offer. It copies the version and
  result before it sends news. Readers pin the published strings while copying them. The next publication
  with no reader frees old copies. A slow reader never makes the updater wait.
- **Publish `Installed` without allocation.** Direct placement, committed handoff and recovery with a failed
  record use the same status pointer and serial. The updater publishes its reserved snapshot once.
  The snapshot borrows the final version and result. Both stay unchanged until the last updater reference is released.
  Only earlier snapshots enter the retired list. Stop can suppress news, but the result of an admitted replacement
  remains available to readers that still hold a reference.
- **Buttons use reserved submissions on the running chores.** The updater owns one node per manual operation.
  Frequent clicks merge only after the pool confirms admission. A producer that finds admission in progress returns
  immediately. If delivery finishes before the submitting producer returns, the node stays reserved until both finish.
  A worker holds the updater through delivery or discard. A directly started updater uses the existing interface pool.
  Check and Install keep separate pending requests. Neither replaces a policy choice.
  An install names the serial of the displayed offer. The worker applies policy before it checks that serial.
  An obsolete request leaves the newer status alone, even if the new channel has no offer yet.
  An immediate refusal gets feedback in the current window. The pool reports a discard as a serialled notice.
  Readers of the current status never see that notice. Its serial still names the unchanged offer.
  An unread update failure takes precedence over a discard. A discard does not repeat a failure the reader already saw.
  Stop closes admission before it releases the program's reference.
- **Startup uses a reserved chore.** The updater copies its options and the interface receives the reference immediately.
  An explicit managed path or cached process restriction publishes its phase immediately. Neither needs a worker.
  Close policy delivery in both cases so the interface does not retry on every frame. A manual check still explains the restriction.
  The reserved chore computes the deadline and creates the updater thread. The interface takes no lock and makes no system call.
  Tools can start the thread directly from their own worker without a pool.
- **Policy and manual requests can precede activation.** The worker uses the latest policy, including `Off`.
  An explicit check stays pending for the selected channel. Startup does not replace a deadline already set by a channel change.
- **A worker that cannot start publishes `Refused`.** A missing or closed pool refuses startup immediately.
  A discarded chore or failed thread start closes admission and publishes the reason on a worker, with news.
  The caller keeps its reference. The chore drops its reference or passes it to the new thread.
  If stop wins, startup cannot call news or access the installation target. Stop never waits for a queued chore.
  The Updates page hides commands when the updater refuses work. All startup failures have the same remedy: restart the application.

- **A frame publishes one update policy when the choice changes.** It reads the preference and the install facts.
  Executable installs require `Install.known && Install.running_it`. The bundle worker checks eligibility on macOS.
  One atomic word selects the mode and a channel from the updater's immutable startup options.
  The word advances the channel revision on every channel change. Mode changes keep the revision.
  Returning to a channel before the worker reads the word cannot restore its old offer.
  The initial channel is valid even without a channel list. A frame allocates no policy data and retains no preference string.
  A command that changes only the mode or channel preserves the other part of the latest choice.
  The updater also owns its product strings until the last network reference is released.
- **The updater consumes policy before choosing work and after network requests.** A channel change invalidates the old
  offer and its pending install. A check that began before a channel change cannot publish its result.
  Keep an explicit check pending for the new channel. Do not announce a result until that check completes.
  A download can only enter
  placement if its channel is still current and, for an automatic install, the mode still permits installation.
  A click on a displayed offer can take over a download that already started automatically.
  Require the displayed serial once the download has started.
  If automatic placement stops before the request arrives, the offer retains its identity for the pending request.
  A real failure ends the attempt and gives the offer a new serial. Only a new request can retry that offer.
  Clear the previous request before publishing the failed attempt so a news callback can request a retry.
  Live handoff checks the offer's channel revision before and after verification, then again before replacement.
  The updater worker discards an obsolete stage only if it never gave out its path and placement has not started.
  If it gave out the path, the caller must finish the handoff. On abort, stop and reap the child before releasing files.
  An abort without a claim leaves any new stage alone. Cleanup never removes recovery records or backups.
- **A wake word covers both policy and commands.** A frame advances the word and posts a reserved node to the chores.
  Their existing ingress pass drains that node even if the ordinary ring is full. Only a worker signals the futex.
  The node holds an updater reference until the worker takes it or the pool drops it. One queued node covers all posts
  before the worker takes it. Bind the pool before publishing and keep it open until the updater stops.
  A missing or already closed pool refuses publication without changing the choice.
  Once the choice is visible, a concurrent pool close cannot turn its publication into a refusal.
  The pool signals on delivery or discard. Stop closes policy admission and wakes the updater without joining network work.
- **Shutdown owns the last lock.** The updater mutex orders admission of local work against stop. Resolve paths,
  recover an earlier transaction and inspect the initial file in one admitted operation. A worker that starts after
  stop cannot touch the installation. Keep the operation active through registration, antivirus preparation and
  cleanup. Stop waits on the application's shutdown worker with the application's deadline. After the last operation,
  that worker takes the staging lock, removes only unclaimed candidates without recovery state and releases the lock.
  A detached fetch has no path back to a callback or file operation after admission closes.
- **Record the installed version under the placement lock.** No frame or queue admission proves that the manifest
  was written. Record after a successful swap or a confirmed handoff, before releasing the lock. A rollback leaves
  the old version intact. A failure to record keeps the new executable installed and reports the incomplete record.
  Recovery can retry the same record without removing the installation inventory.
- **Adapt only a verified candidate.** A live handoff verifies the exact signed bytes again before launch and swap.
  If a local runtime requires changes, use direct placement and a normal restart. Prepare the separate executable
  with the installed runtime after readback. A preparation failure leaves the running file in place.
- **The folder** is `update.base_url` when set, else `update.latest_release_folder(repository)`: the `UPDATE_FOLDER`
  string every program wrote from its repository's name.
- **The news** wakes one window by default. A program with several windows (cliche) gives its own `news`.
- **Channels** (opencode native's): `Updates_Options.channels` gives each channel's folder; the followed one is
  `update.channel`'s, read at the start and published with the mode at each change. With no
  `update.base_url`, the folder is each channel's own.
- **The running program's path is found on the updater's thread** (`Updater_Options.exe` ""): `updates_start` runs on
  the interface's thread, which makes no system call, not even the `readlink` of `/proc/self/exe`. A copy in the Nix
  store is found there too and says `Managed`.

- **A product that changes its name** keeps its earlier feed, so an install several versions late still arrives:
  [identity-change.md](identity-change.md#the-updates-of-an-install-several-versions-late).
- **Windows binary writes flush before rename, warm Defender off the UI thread, and close cleanly on stop.** Every
  installed or updated executable, launcher, and thumbnail DLL flushes (`FlushFileBuffers` / `os.sync`) before close so
  immediate launches do not stall on dirty cache pages. After install or update completes on a worker thread,
  `process.warm_defender` spawns the new `.exe` with `CREATE_SUSPENDED | CREATE_NO_WINDOW` and terminates it so
  Defender scans the image off the next click. `updater_stop` sets an atomic stop flag polled between write chunks.
  The local operation closes and removes partial files before stop returns. `setup.launch` keeps the
  child's working directory outside the install folder and strips only the installer-added
  `__COMPAT_LAYER=DetectorsAppHealth` token while keeping user compatibility layers.

## Testing startup

A test checks startup while holding the pool lock, then releases the lock and waits for the pool to drain.
The first check proves that the initial policy uses that pool. The second proves that the worker started and processed the policy wake.
Neither check depends on the executable passing local admission. A macOS test executable can run outside an installed bundle.
Keep this proof in `testkit/update_fixture` so application tests need no knowledge of the updater's startup fields.

## Installed Mac bundles

The worker checks the same signed release manifest and streams the exact DMG it names.
It accepts only the native arm64 feed. The signed size and digest cover the whole DMG.
The installer checks the complete staged application before it exchanges that bundle with the installed one.

The running Mach-O must be the canonical executable in a direct application bundle under
`/Applications` or the current user's `Applications` folder. A symlink does not select an installation.
The kernel's mapped executable identity protects a process that started before another instance exchanged the bundle.
Require an unelevated, unsandboxed process, a bundle owned by that account and a writable local Applications folder.
These rules exclude development binaries, package-managed or administrator-owned copies, mounted images and App Translocation.

Only placement takes the persistent sibling file lock. Check the installation again under that lock before staging.
Retain the lock through [placement and disk image cleanup](../infrastructure/bundle-update.md). Never remove the lock file:
an instance with an open descriptor can still hold it. No startup or shutdown cleanup touches the installed bundle.

The worker reports `Installed` after the exchange. The next normal launch runs the complete new bundle.
An executable-only candidate cannot preserve the application's signature and resources.
Mac therefore uses normal restart even if the caller requests a live handoff.

## Live handoff

On Windows and Linux the regular updater installs a signed executable. A live handoff asks the same updater to stage it.
The download and the signed manifest checks are the same in both modes. Update feeds carry raw
executables. A release archive belongs to the manual install path and never supplies a live candidate.

The installed executable keeps its name until the application reports readiness. The candidate runs from a separate
path next to it. It must defer normal updater startup and use the canonical path for its own installation after commit.
The updater reads the candidate back after staging and checks it against the signed manifest again before launch and
placement.

If verification fails or the updater cannot copy the path, it discards the unclaimed candidate and releases the lock.
The current channel keeps its offer and reports the failure. A channel change discards the obsolete offer.
A second request cannot take a claimed candidate. Only its caller can finish the handoff.
If cleanup finds recovery data, it leaves the files in place and reports that recovery is required.

An exclusive file lock covers staging, placement and the handoff decision. Other instances cannot install or clean up
those files while the lock is held. A successful placement keeps the old executable under a separate recovery name until
the application publishes the final handoff decision. If the handoff fails, stop and reap the candidate before
restoring the old executable. If a replacement or restore fails, keep the backup for recovery.

Before placement, the updater writes a bounded recovery record in a verified private directory. It records both
executable hashes, the version from the verified offer and the location of the application's durable decision.
The decision file is the only commit authority. After a commit, check the installed bytes before recording that version.
If recording fails, keep the recovery record and ticket for an idempotent retry. The process that recovers a handoff
can have a different version from the installed candidate. Its own version cannot identify the release to record.
On Windows, a new ticket or recovery directory is created with the token user's SID as owner and a protected DACL.
The token's default owner can be an administrators group. That group does not satisfy the owner check.
Only tighten an existing directory if the user owns it and no untrusted account can write to it.
Verify the directory before writing any payload. A failed check logs the operation and the reason for refusal.

The operating system releases the file lock if the owner exits. The next start acquires it before reading the
recovery record. An absent decision in an intact ticket means rollback. A valid commit decision keeps the new
executable. If the file identities or decision are ambiguous, the updater preserves both files and reports the
problem. A failed restore leaves the record and backup for retry. A live owner keeps the lock and prevents recovery.

Placement and restoration replace the canonical name in one step after preserving the old file. On Windows,
live placement requires POSIX rename semantics. If the volume or system refuses the operation, keep the old
canonical file and fail the handoff. Managed or elevated copies do not enter this flow.

## Refused

- `update.app_start` in `trame:update`: it would pull `setup`, `config` and `ui` into the release tools.
- A settle in `updates_follow`: which window shows the change is the program's (cliche's settings are in a window that
  may be hidden); `changed` says when, and `host.host_settle` does it.

## Choosing an offer

The settings page and the update badge bind each Install button to the serial of the displayed offer.
The interface resolves a release against the previous layout before it builds the next frame.
If the offer changes between press and release, the new button must ignore that click.
The version alone cannot identify the offer: two channels can publish the same version.
After a click, the updater checks the serial again when the queued request arrives.

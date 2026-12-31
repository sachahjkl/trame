# A program's updates

`trame:update`'s Updater checks, downloads and places a release. Around it, five programs wrote the same glue:
the same `updater_start` options, the rule of `update.auto`, the serial compare, and a call of `setup.updated` on a worker,
written four ways. `prefs_page.Updates` is that glue; a program keeps its words (`update.notice` in its status line or a
toast) and its restart (when and how it gives way to the new copy differs in each).

## Why in prefs_page and not in update

`update` is imported by the release tools (`toolbox`, `release`), which have no window. The glue needs `setup` (the
installed manifest), `config` (the standard Updates set), `ui` (a chore) and the `Install` of the install page: all of
them are `prefs_page`'s already, and `update` stays a package with no interface.

## Decisions

- **A frame reads a published status.** The updater owns the mutable offer. It copies the version and
  result before it sends news. Readers pin the published strings while copying them. The next publication
  with no reader frees old copies. A slow reader never makes the updater wait.
- **Buttons submit requests to the window's chores.** A request holds the updater until delivery or rejection.
  An install names the serial of the displayed offer. A change of channel or offer cancels a stale click.
  Stop closes admission under the updater lock before releasing the program's reference.

- **The rule of update.auto is read at each follow, not pushed by the program.** It is the preference and
  `Install.known && Install.running_it`. Each program called its `updates_auto` from three places (the start, the
  preference's change, the end of the install's reading) and one forgot a place. A map lookup and two fields a frame
  cost nothing; `set_auto` is called only when the mode changes.
- **The manifest is written on a chore of the window's State (`ui.task`).** Not on the updater's thread: a hook there
  would run either under the updater's lock (the interface's `status` would wait on a disk write) or after
  `updater_stop` returned (its data freed). The chore's data is a copy: the setup's options are constants, the version
  is cloned.
- **The manifest is written once per version** (`Updates.manifest`): a later change of the serial with the same
  version installed writes nothing again.
- **The folder** is `update.base_url` when set, else `update.latest_release_folder(repository)`: the `UPDATE_FOLDER`
  string every program wrote from its repository's name.
- **The news** wakes one window by default. A program with several windows (cliche) gives its own `news`.
- **Channels** (opencode native's): `Updates_Options.channels` gives each channel's folder; the followed one is
  `update.channel`'s, read at the start and followed at each change (`update.set_channel`), as the mode is. With no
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
  Defender scans the image off the next click. `updater_stop` sets an atomic stop flag polled between write chunks and
  waits (bounded) for any open `<exe>.update` write to close and delete before process exit. `setup.launch` keeps the
  child's working directory outside the install folder and strips only the installer-added
  `__COMPAT_LAYER=DetectorsAppHealth` token while keeping user compatibility layers.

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

An exclusive file lock covers staging, placement and the handoff decision. Other instances cannot install or clean up
those files while the lock is held. A successful placement keeps the old executable under a separate recovery name until
the application publishes the final handoff decision. If the handoff fails, stop and reap the candidate before
restoring the old executable. If a replacement or restore fails, keep the backup for recovery.

Before placement, the updater writes a bounded recovery record in a verified private directory. It records both
executable hashes and the location of the application's durable decision. The decision file is the only commit
authority. The application keeps its private ticket until the updater has resolved the record.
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

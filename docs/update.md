# update: signed updates of a program

`#import "trame:update"` (or the relative path of the submodule).
Windows and Linux feeds carry an executable. The Mac arm64 feed carries a complete application in a DMG.
The signed manifest authenticates the DMG. The [HTTP transport](http.md) on Mac uses system libcurl.
The `Updater` checks the release, downloads the file and installs the new version on its worker.

## The Updater

```formula
u := update.updater_start({
    product = PRODUCT,
    folder  = "https://github.com/me/app/releases/latest/download/",   // the manifest, its .sig and the program are there
    current = APP_VERSION,
    news    = proc(user: rawptr) { ui.post(&(^App)(user).state, on_update_news, user) },
    user    = app,
}, ui.chores_running())
accepted := update.publish_policy(u, .Install, "")
...
st := update.status(u)          // on the interface's thread, in on_update_news: phase, version, result, failed, asked, serial
prefs_page.update_check(u)      // queue a check from a widget
prefs_page.update_install(u, st.serial) // queue the displayed offer only
update.updater_stop(u)          // on the shutdown worker, before stopping chores
```

Call the two-argument form after the application's chores have started.
`ui.chores_running()` reads the existing pool without starting it.
`updater_start(options, pool)` copies the options and returns the updater while startup is pending.
A reserved submission starts the thread and sets the first check deadline on a worker, even if the ordinary queue is full.
An explicit managed path or a restricted process returns its status immediately.
If the pool is missing or closed, the reserved submission is discarded, or thread creation fails, read the `Refused` status.
For a tool without a pool, call `updater_start(options)` directly on a worker.
If an application starts its updater directly, its buttons use the existing interface pool.
For a program with a setup page, use [the standard updates](prefs_page.md#the-updates).
For a custom installer, supply the matching [executable placement](setup.md#executable-updates).

Call `publish_policy` from the preference owner. It publishes the mode and channel together without waiting.
`Off` leaves checks to the user. `Check` offers a new version. `Install` also downloads and installs it.
While the updater accepts requests, the call returns false if the pool is missing or closed, or the channel is unknown.
Keep the last accepted choice until publication succeeds. A full ordinary queue still accepts the reserved wake.
Startup uses the latest accepted policy. The user can request a check while startup is pending, including in `Off` mode.

Each call to `update.status` copies the last published status into the requested allocator without taking the updater lock.
The default allocator is temporary. Keep the serial with the version shown on the button.
If the offer changes before the worker handles the click, the updater rejects that serial.
Pass the displayed serial to join a download that started after the button was shown.

`prefs_page.update_check` and `prefs_page.update_install` use one reserved submission per operation and updater.
A full ordinary queue still accepts them. Repeated clicks merge into a confirmed request until the worker takes it.
If another producer is still submitting the request, the call returns immediately and the user can try again.
The calls allocate no request data, take no mutex and start no pool in the frame.
They return false if they cannot queue the request. In a live frame, the window explains why.
If the worker receives an old install request, it leaves the current status alone.
If the pool discards an admitted request, `status_since` can report it once through `update.notice`.
The discard leaves `update.status` and the offer unchanged. An unread update failure takes precedence over the discard.
If the reader already saw the failure, the discard does not repeat it. The failure text remains available in `status_words`.
You can still use the serial from that notice to request the same offer.
The worker answers manual checks even when automatic updates are off.

When using a custom interface pool, call `update.queue_check(u, pool)` or `update.queue_install(u, pool, serial)`.
These calls return a `Manual_Result`. Use `update.manual_request_notice` to explain immediate refusals.

Use `update.status_since(u, serial)` to read only changes. If the serial matches, the result contains only that serial.
The updater reserves space for `Installed` at startup. It publishes this final status once, even if saving the installation record fails.
Existing readers keep their previous snapshot until they finish copying it.

Outside a frame, call `update.check_now(u)` or `update.install_now(u, serial)` directly.
If a worker needs the updater after the owner stops it, call `update.retain(u)` before submitting work.
Match each reference with `update.release(u)`, including when the queue refuses the request.

### Channels

A product whose releases come on channels (stable, beta...) gives each channel's folder, and the channel followed:

```formula
CHANNELS := []update.Channel{
    {"stable", "https://github.com/me/app/releases/latest/download/"},
    {"beta",   "https://github.com/me/app/releases/download/channel-beta/"},
}
u := update.updater_start({product = PRODUCT, channels = CHANNELS, channel = "stable", ...}, ui.chores_running())
accepted := update.publish_policy(u, .Check, "beta")
```

The manifest read is `manifest_name(PLATFORM, channel)` in the channel's folder; a manifest signed for another channel is
refused. `folder`, when set, holds every channel's files (a mirror: the manifests' names differ) and the channels' own folders
are not read; `folder_of(options, channel)` says which folder a channel reads.

The updater copies the initial channel and the channel list at startup. Declare every channel that the user can choose.
Changing channels cancels the previous offer and its pending click, even if the policy returns to the original channel
before the worker reads it. The worker discards checks and downloads that started before the channel change.
An explicit check waits for a result from the new channel.
Switching automatic installation off cancels an automatic placement that has no
explicit request. An accepted click for the same offer can take over the download. If the automatic placement has already
stopped, the click starts a manual attempt for the same offer. After a download or placement failure, click again to retry.
An operation already admitted can finish. On a worker, `set_auto` and `set_channel` each change one part of the choice.

`latest_release_folder("owner/name")` is the folder of a GitHub repository's latest release
(`https://github.com/owner/name/releases/latest/download/`). A program with the standard settings and the install page does
not start the Updater itself: `prefs_page.updates_start` does, with the rule of `update.auto` and the installed copy's
manifest ([prefs_page.md](prefs_page.md), "The updates").

The standard Updates set (`prefs_page`, `Standard_Defaults.update_channels`) shows `update.channel` as a choice of the
program's channels, and only for a program that has some. `prefs_page.update_source(prefs)` reads `update.base_url` and
`update.channel` for `updater_start`. `prefs_page.updates_follow` publishes later changes.

### What it does

`updater_start` accepts a Mac bundle in `/Applications` or the current user's `Applications` folder.
The running executable must belong to that installed bundle. A managed copy, mounted DMG or translocated launch cannot update.
After a successful atomic exchange, `Installed` tells the application to offer a restart into the new bundle.
Mac does not use the executable-only live handoff.

On all platforms, call `updater_stop` on the application's shutdown worker. Keep the callback data and chores alive
until it returns. The application sets the shutdown deadline. Stop disables news and prevents new local work.
It waits for admitted local work, cleanup and lock release. Network requests can finish independently.
Stop does not wait for queued startup. A startup chore delivered after stop cannot use the callback data or installation target.

`updater_start` touches no disk. Its worker verifies that the installation permits updates.
On Windows and Linux, the worker recovers interrupted updates before removing leftovers.
If another operation holds a lock, it retries on the worker. A manual check stays pending until admission.
The worker holds neither lock during a network request. With automatic checks on, it
checks `first_check` after activation (`FIRST_CHECK`, 20 s: the network can come later than the program), then every
`every` (`CHECK_EVERY`, a day); a check that failed is made again after `retry` (`RETRY_AFTER`, an hour). With `install` on,
what a check finds is downloaded and put in place at once. The phases:

| Phase | What it is |
|---|---|
| `Idle` | nothing on offer: the last check found nothing newer (or a 404: no release for this system), or none was made |
| `Checking` | the manifest and its signature are being fetched and checked (`check_release`) |
| `Available` | a newer version, signed and checked: `install_now` installs it |
| `Downloading` | the program is being downloaded (at most the manifest's size) and put in place (`place`) |
| `Staged` | a verified candidate awaits live handoff on Windows or Linux |
| `Installed` | the new program is in place: it runs at the next start. The program restarts when it likes: `host.restart_after_exit`, then it quits, and `host.program_end` starts the new copy (in front, with the keyboard) |
| `Managed` | the program runs from `/nix/store`: its package manager updates it, nothing is asked |
| `Administered` | this account cannot write the program's folder (an install for everyone: Program Files, `/opt`): an administrator updates it. Nothing is checked, downloaded nor written there, not even `remove_leftovers`; `check_now` says why |
| `Refused` | the process is elevated, the worker failed to start, or the installation failed its eligibility check. Read `status_words` for the reason |

`news(user)` runs on a worker at each change, including an asynchronous startup failure. It never runs after `updater_stop` returns.
Post to the interface and read `status` there. `Status.serial` grows at each change, so a program says each result once;
`Status.asked` says the result answers `check_now` or `install_now`, which a program says even when it is "up to date";
`Status.install` says the result is an install's, not a check's (`result` is then the reason of a failure).
While `Downloading`, `Status.received` and `Status.size` say how far it is (the size is the signed manifest's, always
known), and `progress(st)` gives the share, 0..1. The program is told at each whole percent, a hundred times at most;
a new download starts with no earlier result, so a failed install is not said again at each percent.

### Where the state is shown

One place shows the phase, the same way in every program:

| Where | What |
|---|---|
| the program's bar | `prefs_page.update_badge`: "Install 0.16.0", then the download's bar "Downloading 0.16.0…" filling in the button's green, then "Restart to update to 0.16.0", one morphing into the next in one place (`ui.swap`) |
| the Updates page | `status_words(st)`: the whole state in a sentence ("Downloading version 0.16.0: 12 MB of 28 MB."), with its bar while it downloads, and Check now, Install, Restart now |
| the status line or a toast | `notice(st)` only, once per `serial` |

`notice(st) -> (words, bad)` is what the badge cannot say: a failed install, asked or not ("The update failed: …"),
and the answer to `check_now` ("Up to date.", "The last check failed: …", a package manager). It is "" for a version
on offer, its download, a version in place and a check made by itself: the badge shows the first three, and a check
that failed is made again. `bad`: a failure.

```formula
if st.serial != app.update_serial {
    app.update_serial = st.serial
    if words, bad := update.notice(st); words != "" { say(app, bad, words) }
}
```
Downloads go through `http` (`docs/http.md`): WinHTTP on Windows, libcurl on Linux.

### Executable placement and recovery

For a tracked installation, the worker takes the product lock, checks the location, then takes the executable lock.
It checks the installed executable again after download. A changed installation cancels placement.
The worker verifies the candidate before local preparation. If preparation fails, the old executable stays in place.
The worker records the version while it still holds both locks. This operation needs no window or frame.

Direct replacement saves a journal with the verified version and the hashes of the previous and prepared files.
If registration fails after replacement, the phase is `Installed` with `failed = true`. Show `notice(status)`.
The next start retries registration. If the executable is missing during Windows recovery, only a matching backup
can restore it. If the journal or files are ambiguous, recovery preserves them and reports `Recovery_Ambiguous`.

### Live handoff

Set `Updater_Options.stage_for_handoff` to prepare a signed candidate without changing the installed file.
Use these calls on a worker. Serialize them for one handoff.

1. If the phase is `Staged`, call `candidate_executable` to get the verified candidate path.
   If it returns an empty path, do not launch a candidate. A failed first verification releases the unclaimed candidate.
   If it returns a path, finish that handoff even if the child cannot start.
2. Start the candidate from that path. Give it the canonical path of the installed executable.
   The candidate must delay normal installer and updater startup until commit.
3. If the candidate is ready, call `apply_handoff(u, decision_path)`. The updater records the path before replacing
   the installed file. Use the private ticket's `commit` file from `trame:handoff`.
4. If placement succeeds, publish the handoff decision. Then call `finish_handoff(u, true)` to publish `Installed`
   and mark the backup for normal cleanup. If it returns `Record_Failed` or `Recovery_Required`, the handoff
   has committed. Keep the ticket for recovery.
5. If the handoff fails, stop and reap the candidate. Call `finish_handoff(u, false)` to restore the previous executable
   if placement ran. If restoration fails, the backup remains as `<exe>.handoff-old` and the call can be retried.

Keep the ticket until the updater resolves the handoff. If the owner exits first, the next updater start acquires
the lock and reads the durable decision. It restores the previous executable if there is no commit. It keeps the
new executable if commit is valid. If the files or decision are ambiguous, it reports the error and keeps the backup.
If recovery restored the previous executable, restart to run it. A launcher with a known installed path can call
`recover_handoff(exe, placement)` on a worker before launching it. Supply the same placement as at startup.
An absent registration callback cannot complete a transaction that requires registration.

The recovery directory and the handoff ticket must be private. The recovery record is limited to 8 KiB. Recovery
hashes each executable in chunks and rejects files larger than 1 GiB. Live placement on Windows requires a volume
that supports hard links and POSIX replacement of the running executable.
On Windows, new private directories belong to the current user and start with a protected access list.
If the updater cannot verify control of the installation folder, staging fails with `Untrusted_Install_Folder`.
On a worker with a logger, a Windows directory refusal also logs the path and the access check that failed.
If you run the Windows tests under Wine, keep the prefix private on the host. Wine also uses Unix permissions.

The release publishes a manifest, its `.sig` and the file named by `expected_file_name` for each platform.

## A product

```formula
PRODUCT :: update.Product{
    name         = "app",                  // the manifest's "product", the stem of the release's file names
    sign_context = "app-update-v1\n",      // what a signature covers before the manifest
    public_key   = "<base64url of the Ed25519 public key>",
}
```

`max_binary` bounds the program a manifest may name (0: `MAX_BINARY`, 256 MiB). The same `Product` signs in the release tool
and checks in the program.

## What a release publishes

Use `PLATFORM_WINDOWS_X64` and `PLATFORM_LINUX_X64` for standalone executables. `PLATFORMS` lists these two targets.
Use `PLATFORM_MACOS_ARM64` for a Mac disk image. `PLATFORM` identifies the running target.
Publish the following files for each supported target and channel:

| File | What it is |
|---|---|
| `manifest_name(platform, channel)` | `update-<platform>[-<channel>].json`: schema, product, channel, version, platform, file, size, SHA-256, date |
| the same name + `.sig` | base64url (no padding) of the Ed25519 signature of `sign_context` + the manifest's bytes |
| `expected_file_name(product, version, platform)` | `<product>-<version>-<platform>` with `.exe` on Windows or `.dmg` on macOS |

On macOS, sign the manifest for the complete DMG. Publish a `.dmg.sha256` file with the digest, two spaces,
the file name and a final line feed. The updater verifies the bytes against the signed manifest.

A product without channels passes channel `""`: its manifests have no `"channel"`, and a manifest of a channel is refused there.

The release tool: `signing.key_decode` (the private key from its secret), `manifest_of(product, data, {version, platform,
channel, published})` (the manifest of the program's bytes: its file name, size and SHA-256 are made from them),
`manifest_bytes`, `sign`. `signing.public_key_of` and `signing.key_encode` make and show a key pair
([signing.md](signing.md)).

## What the program does

1. `check_release(product, manifest, signature, {platform = PLATFORM, channel = channel, current = APP_VERSION, announced =
   tag})` (a `Release_Target`): the signature first (`verify(product, manifest, signature, target)`, which reads its platform
   and channel), then
   what the manifest says (schema, product, channel, platform, version, file name, checksum, size), the version the release
   announced (`""`: none claimed; another one is a replay), and that it is newer (`check_newer`; a version that is not `X.Y.Z`, a
   development build, never updates). `require_signature = false` reads an unsigned manifest, for a channel of the user's own.
2. Download `m.file` with a limit of `m.size` bytes. Check its length and SHA-256 against the manifest.
3. Use the updater for tracked installations. For a standalone payload, call `place(exe, bytes, m)` on a worker.
   Windows and Linux write and verify `<exe>.update` before replacement. Windows first renames the old file to `<exe>.old`.
   Linux keeps the running executable open across the rename. On macOS, the worker mounts the DMG read-only,
   verifies the application and exchanges the complete bundle with the installed copy.
4. On Windows and Linux, recover unfinished work before calling `remove_leftovers(exe)`.

`error_text` describes each `Error`. A registration failure can occur after the new version is installed.

`version_valid`, `version_compare`, `sha256_hex` and `hex_digest_ok` are the checks' own pieces, for a caller that needs them.

## A product that changes its name

An install made under the earlier name checks the earlier product's manifest at the earlier URL, with the earlier key
and context. The release keeps that feed: the new program copied under the earlier file name, and the earlier product's
manifest of it. Every version that ever shipped follows it, then the new program adopts the install at its start
([setup.md](setup.md#an-earlier-name)). The reasons, and why no "moved" field, are in
[src/md/features/identity-change.md](../src/md/features/identity-change.md).

```formula
EARLIER_PRODUCT :: update.Product{name = "opencode-native", sign_context = "opencode-native-update-v1\n", public_key = KEY}
// the release step, per platform and channel, into the folder of the earlier feed
// "1.9.3": the last version released under the earlier name; 2.0.0 must be above it
why := toolbox.update_earlier(PRODUCT, EARLIER_PRODUCT, "tower-2.0.0-linux-x64", "2.0.0", "1.9.3", "stable", "out/earlier-feed")
```

- The same key signs both feeds; each product keeps its own context.
- The new versions continue above the earlier ones: an earlier updater takes only a newer version. `update_earlier`
  refuses a version that is not above `last_earlier`.
- The earlier feed stays at the earlier URLs. A renamed GitHub repository redirects them to the new one, where the two
  feeds have the same manifest names: keep a repository under the earlier name for the earlier feed.

## A program that should not update itself

A program installed by a package manager is updated by it: the program does not call `place` then. A copy that runs from
`/nix/store` is one (the toolkit's `desktop` package says so).

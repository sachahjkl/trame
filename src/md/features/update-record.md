# Recording an executable update

Setup derives an update target from stable identity and location data. The worker resolves configured folders and the registry without running Setup callbacks. Portable placement drops the registration callback. A retained callback must record the matching user installation or fail. If its executable, valid manifest or matching location is gone, leave the journal for recovery. A manifest can identify a user installation without a registry key. Never create a missing manifest or registry key during registration.

The placement worker supplies the canonical executable path and holds the installation's placement lock. The old manifest is the inventory that uninstall uses. Require a regular manifest with one executable name that matches the installation and one version. Change only the version value. Preserve line endings, comments and repeated file entries.

On Windows, validate the owner and canonical path on the same registry handle used to write DisplayVersion. A missing key stays missing. Retry the version write even when the manifest already shows the requested version: a previous write can have stopped between the two.

On NixOS the manifest, the runtime link and the installed ELF interpreter can identify an adapted installation. A removed profile does not make an adapted executable portable. A read error blocks handoff and preparation. After verification and before placement, patch a separate copy of the candidate using the installed profile. Keep the existing search path; only an exact first entry already names the profile. A patch failure leaves both the candidate and the installed executable intact. Only installation can build a new Nix profile.

## Serialize setup with placement

The executable lock protects one path. Two installers for the same product can choose different folders and
still write the same user record. They must agree on one lock before either reads the installation location.
Keep that lock in the person's state folder, outside the folders that setup moves or removes. Use the same
product slug for setup, cleanup, recovery and placement. Never unlink the lock to signal completion.

Acquire the product lock first, then check the canonical location, then acquire the executable lock.
Release them in reverse order. A staged handoff keeps both until abort, commit or shutdown. An ordinary
check or download holds neither. If another operation owns the product, refuse a conflicting change.
Resolve the location again before placement. A setup change during a download can make the original
executable ineligible. A portable copy has no registration to prepare or recover.

## Direct replacement and recovery

A direct replacement that requires registration writes a durable journal before moving either executable. The journal holds the verified version and the hashes of the previous executable and the prepared candidate. Preparation can change the signed bytes. Recovery checks the bytes at the installed path against the journal.

The direct journal has no ticket. If the previous executable is still installed, discard the unplaced candidate. If the installed path is missing on Windows, restore the previous executable from the matching `.old` file. If the candidate is installed, retry registration. If both hashes are equal, the requested bytes are already installed and registration can proceed. Preserve evidence when the files do not match these states.

A child handoff uses the same journal with an explicit kind and its real decision ticket. Each journal says whether registration is required. Only a committed replacement requires registration. A missing or failed callback leaves that journal in place. Keep the placement lock until registration and cleanup finish.

Placement removes `.old` before writing the handoff journal. If `.handoff-old` still exists, a regular `.old` file
is evidence of a conflicting operation. Refuse recovery before restoring the executable or recording the version.
If a committed handoff has already moved `.handoff-old` to `.old`, accept `.old` only if its bytes match the previous
executable. If a directory blocks that move, keep the journal and allow recovery to retry when the directory is gone.

An older record can lack both the verified version and the registration requirement. The running program's
version is not evidence of either. Refuse an unknown format and preserve the decision, record and backup.
For a tracked copy, loss of the registration during download cancels placement. A fresh start must check it again.

## Admit the updater before checking the feed

The executable updater treats a busy product or executable lock as a pending start. It retries on its worker after a
bounded wait that a stop request can interrupt. A manual check remains pending until admission completes.
Each attempt resolves the installed path again. Check eligibility under the product lock before touching the executable
folder. Inspect the executable under both locks before cleanup. A missing executable enters only journaled recovery.
Keep both locks through recovery and any new snapshot after restoration.
Release both locks before the first network request. A refused installation never checks the feed or removes files.

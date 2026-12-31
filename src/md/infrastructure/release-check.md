# One check per application commit

The application ship command pushes master and its version tag atomically. Both workflows
see the same commit, in either order. The branch owns the full test suite. The tag owns
packaging, signing and checks specific to the distribution environment.

Check the branch run after packaging so the two workflows can progress in parallel.
Only a successful push run of the application's CI on master for that exact SHA counts.
A missing run blocks publication. A manual build or a scheduled refresh can lack a branch
run, so it must run the full checks itself.

The archive is the evidence that a release carries its declared files. A staged copy can
survive an omission or already contain the wrong bytes. Extract the declared paths under
the versioned folder into a fresh directory. Compare each regular file with its original
source before signing the update or writing the archive checksum. Select all paths in one
pass so a compressed archive needs one scan and the executable stays on disk only once
during verification.

## Publish the site after the downloads

A push of master can reach Pages before the tag finishes packaging. Keep the deployed
site until the public stable release matches both generated home pages. A site change
can precede even the creation of the tag. Check the pages and public version first.
Only an older stable release means `waiting`. A missing release, a newer release or an
incomplete upload of the requested version needs investigation. Once the public version
matches, compare the peeled tag with the last change to CHANGELOG.md. Later commits
can change the site while the version stays the same.

A completion event can arrive late. Build the current master in a read-only job.
Use the event only as a signal. Take no source or artifacts from the triggering run.
Check master again before uploading the site. Only the deployment job needs write access.

Each required name must identify one uploaded asset with a size and SHA-256 digest.
GitHub supplies the digest of the checksum file and of the public download separately.
Verify the small file first. Require one entry for the exact download name so no reader
can select a different line. Tower shares a list across both downloads. This check
detects inconsistent uploads without fetching the archives. The checksums alone do
not authenticate the publisher.

Use the application tool built from trusted source for signature verification. Each
application owns its key and signature domain. Compare the signed file name, platform,
version, size and digest with the standalone executable in the same GitHub response.
The archive is a different file. Its producer checks the contents. Pages checks public
access to both downloads and never executes release assets. Wren publishes only a Windows
update. Tower also publishes beta manifests, which cannot authorize a stable download.

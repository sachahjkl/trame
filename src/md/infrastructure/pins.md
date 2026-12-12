# Application pins

A Git checkout builds from the submodule. A Nix tarball has no submodule. Both paths must select the same release.
Resolve the local release tag once. Take Formula from that commit, since the current toolkit can use a newer compiler.

Let Nix resolve the input in a disposable application clone. Hand editing the lock can retain the wrong content hash.
Use a path input for the clone. Socle requests Git submodules, but the lock needs only the flake files.
Compare a second pass with the whole staged patch, including the gitlink. Only that exact patch counts as already applied.
Recheck the application commit, index, working tree and tag before writing. Git can check and stage all three paths together.
An initialized submodule has its own checkout. Never force it over local edits.
If the checkout fails before moving HEAD, reverse only the exact patch that we staged.
Git must also match both working files to the index. Leave a concurrent writer's changes for inspection.

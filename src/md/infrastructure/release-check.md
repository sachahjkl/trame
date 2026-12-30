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

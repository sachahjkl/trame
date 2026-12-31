# Replace an application from a signed disk image

The update worker holds the installation lock outside the bundle. The engine checks the running copy,
the install location and the signed manifest before placement. Only the product key authenticates the
disk image. An ad hoc signature checks local integrity but cannot authenticate a publisher.

Use a private sibling directory so the candidate and the installed copy share a volume. Check the image
again after writing it. Mount it read-only with no Finder interaction. Copy only the single application.
The Applications shortcut must point to `/Applications`. Never follow links inside either application.
Detach before committing. Normal detach observes cancellation like attach and copy. Track attachment
separately from the copy process. An exited attach client does not settle a request started by the
system. An empty mount point does not prove that the image has detached.

The worker can try one forced detach within a short deadline that ignores cancellation. Use only the
exact private mount point while it still names a mounted volume. A detach must not need a new file
for command output. The disk can fill during the copy. The BSD device names in
[`hdiutil attach -plist`](https://keith.github.io/xcode-man-pages/hdiutil.1.html) can be reused after
ejection. A separate lookup cannot bind a later detach command to that attachment.

Remove the work tree only if attach never started, or if attach and a subsequent detach both reported
success. A late attach can outlive a forced detach after an unconfirmed attach. Keep the directory
in that case, when detach remains unconfirmed, or when a cancelled copy can still write to it.
Also require the non-recursive removal of the mount point before deleting the work tree.

On Darwin the application calls `updater_stop` on its shutdown worker. The stop closes admission and
disables news. It waits only for placement already admitted, including child cleanup and release of the
installation lock. It does not wait for a check or download. The application owns the shutdown deadline.

Verify both the installed bundle and the actual copy to install. Require a strict ad hoc signature,
a thin arm64 executable and matching identifiers and executable names. The outer name belongs to the user.
Both version fields must agree. Require the exact signed release version and a strict increase.
Never launch the candidate, change quarantine attributes or change the system trust policy.

Check the test runner's mapped executable and sandbox entitlement separately from the disk image test.
This distinguishes a rejected process from a rejected download on a new macOS release.

Capture device and inode on entry because the caller's portable file information lacks both.
Recheck the parent, both bundles and their executables immediately before a single `RENAME_SWAP`
relative to open directories. Refuse filesystems without atomic exchange. The final cancellation
check admits the exchange. If cancellation wins that check, keep the installed name intact. An exchange
already admitted can finish after cancellation. After a successful exchange the work directory holds the
old bundle. Finish cleanup without changing the committed result.

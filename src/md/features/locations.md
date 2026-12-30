# Locations: places that are not plain paths

`trame:location` turns what a person types or another program gives into a path the file system reads: a file's URI
(`file:///a%20b`), a share of the network (`smb://`, `sftp://`, `ftp://`, `dav://`, `davs://`, `nfs://`, `afp://`).
classeur wrote it; the file picker needs it too, so it is the toolkit's. The file picker's path bar takes these URIs:
`File_Source.resolve` makes one a path, and the computer's source (`local_files`) mounts the share on the way.

## Decisions

- **On macOS the mount table defines identity.** Read `getfsstat` with `MNT_NOWAIT` on a worker.
  Storage and Network must describe the same instant. Read one complete table into the worker's temporary allocator.
  Storage needs all records, even hidden mounts. Network borrows the same records and owns only the resulting shares.
  `MNT_DONTBROWSE` affects listing alone. A hidden share remains reachable by explicit URI and still hides
  the corresponding subtree of its parent mount.
  Keep the raw table on the worker because mount sources can identify accounts.
  Formula owns the Darwin filesystem ABI. The folder watcher uses `fstatfs` on its open descriptor so a path
  replacement cannot change the filesystem it checks.
  Keep local and unrecognized records as boundaries. A local volume can hide a directory of an enclosing share.
  Never infer a share from a name under `/Volumes`, stat the share, or ask a server to identify itself.
  Match decoded path components exactly, including case. Prefer the longest mount and export prefixes.
  Preserve the SMB account and port in the URI, never in the label. Reject passwords and ambiguous matches.
- **Only an explicit mount invokes NetFS.** Ask NetAuth to handle authentication and cancellation.
  Request the SMB share root or the specified NFS export. Resolve again from the kernel table after success.
  The mount API has no cancellation handle. A worker can wait for the user's response.

- **A share is read through a path, not by a protocol of our own.** Linux: gvfs mounts it as a folder (FUSE, under
  `$XDG_RUNTIME_DIR/gvfs`; `gio mount <uri>`); a mount of the kernel's (cifs, nfs, sshfs) is found in
  `/proc/self/mountinfo`. Windows: an SMB or WebDAV share is its UNC path, read directly. Every program then reads its
  files as it reads the disk's: no client of SFTP or SMB in the toolkit.
- **Resolving reads the mounts, so it is a chore's.** `resolve` lists gvfs's folder and reads the mount table; `mount`
  may wait for a password the session's agent asks. The picker asks its source (`File_Source.resolve`), which answers
  later; the list shows its reading meanwhile, and the reason when the place is not reached.
- **The path bar sends a URI as typed.** It joined every text that is no root to the folder shown: `sftp://h/` typed in
  `/home/a` went to `/home/a/sftp:/h`. A URI is now a whole place, like a path from the root, and its dropdown reads
  no folder while it is typed.
- **ASCII folds.** A scheme and a host name compare by ASCII (`ascii.equal_fold`, `ascii.lower`), never by Unicode.
- **classeur's trash stays its own.** `trash:///` is a place of classeur's model (its Recycle Bin of every drive):
  it reads it before it asks this package.

## Refused

- **Native SFTP and SMB clients** (a `File_Source` over libssh2, libsmb2): sftp on Windows, no gvfs on Linux, but keys,
  agents, `known_hosts` and passwords to handle, and a heavier native library. ROADMAP.md keeps it under Maybe.

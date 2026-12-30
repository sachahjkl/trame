# Local file names

The file system defines the syntax of a path returned by a directory read or a symbolic link.
On POSIX, `alias\file` is one name. Resolving a relative link from an invented `alias` directory
can overwrite another file even when the save succeeds.

Use the same native parent for directory creation and for the sync after a rename.
A sync of another directory can report success while leaving the replacement unprotected.
Both streamed writes and document saves use the same rename and directory sync. If the sync fails,
the new file is already visible. Reporting that the old file remains can trigger an unsafe retry.
Keep the source's separator in the picker because a remote source can use different rules.

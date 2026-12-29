# File locks on macOS

Tower uses separate locks for launching a service and for its lifetime. Each open must compete for the same inode.
Leave the file in place after closing. The kernel releases the lock when the last descriptor closes, even after a crash.
Set close-on-exec at open time so a child cannot prolong the service lease.

Use a private regular file in a directory controlled by the caller. Reject a symbolic link at the final component,
an unexpected owner, extra hard links and access for other users. Allow system aliases in parent paths such as `/var`.
Check the name against the locked inode before reporting success. Only contention maps to `Busy`.

# Empty ZIP directories

Paths imply parent directories only when a file exists below them. An empty directory needs its own entry.
Keep the caller's choice explicit: an empty file and a directory both have zero bytes.
Use a trailing slash in both headers and set both Unix and DOS directory attributes.
Readers that use only one of these signals must agree.

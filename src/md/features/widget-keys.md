# Widget keys

A parent key seeds each child. Continuing the same byte hash through two labels made `ab/c` and `a/bc`
identical. The duplicate repair in `build_box` then assigned state to whichever path appeared first.
Swapping the rows could move focus to another record.

Encode a type tag and the byte length of each text segment before its bytes. Numbers have a separate tag
and a fixed width. A separator alone fails when an ID contains that separator. Only the ID after `###`
participates. A translation must not change its length prefix. The key is local to the running interface.
Use text IDs for stored preferences.

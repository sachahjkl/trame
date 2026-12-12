# Reading a live log

The stream example dropped old lines by moving an array on the interface thread. The docking console had no data.
Both need ordered records, but only the producer knows whether a source is a channel or a compiler.
Keep the file writer in log independent. Give the view immutable records and return actions to their owner.

Reuse the indexed tree's fixed-height path in vlist. A worker builds the filtered sequence and position map together.
Bound the input before filtering. A sparse sequence is still ordered. Never use a display offset as a record identity.
Publish only the requested filter generation and increasing revisions. Keep the last accepted snapshot until its replacement arrives.

A contiguous range has two endpoints. Use single-cursor list navigation and extend the range with Shift.
Avoid an explicit set: selecting all must cost the same as selecting one row.
Intersect the range with surviving records before resolving the cursor. Preserve the first visible sequence across eviction.
Reading pauses following, even when a short result fits. Only End or scrolling back to the bottom resumes it.
Severity is text because colour alone loses information in high contrast.

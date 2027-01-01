# Publish a complete file from a frame

The interface owns its preference registry. It must finish reading the registry before handing work to the saver.
The saver can hold its mutex while building a file. Publishing from a frame cannot take that mutex or wake the saver.

An opted-in writer keeps one atomic slot for the latest complete text. The saver polls at the existing queued-store
interval. Three reusable buffers cover the saver, the pending text and the next publication. Start with 16 KiB per
buffer for a small preference file and its formatting scratch. The saver allocates and grows the buffers. The open
call starts the worker as before and does not allocate snapshot buffers. A frame can refuse a put before the buffers
are ready. If startup fails, the writer refuses every put.

A refusal does not consume the preference version. The next frame can retry, or close can use the regular writer.
Close exports a complete user layer or reports failure without replacing the file with a partial export. The saver
takes ownership of the regular writer's buffer without another allocation. An accepted publication needs no further frame.

Regular deposits and deposits with a merge replace an earlier pending snapshot under the saver mutex. A later
snapshot replaces the regular content and its merge callback. A merge already taken by the saver finishes first.
The saver owns at most one write in flight, so an older snapshot cannot write after a newer one.

Flush includes the pending slot. Close seals it before the saver takes its final text. Preparation seals after draining
and reopens admission if the claim fails. The authority suspension rules still govern all writes.

### Reloading a file

The producer can close one queued writer's admission without taking its mutex or waking it. The saver checks
this gate when it authorizes a write. A write that obtained authorization before the gate closed can finish.
The reload worker discards pending and staged text, waits for that write, and then reads the file. The
producer reopens admission after it adopts the read and records the new baseline. A reload does not use
flush: flush would write the text the reload must discard.
Adoption clears the old generation's write result before reopening admission. Cancellation keeps it.
An earlier failure must not make close rewrite the newly read baseline.

### Preference generations

The interface records a changed name once per batch. Reserve space when a definition or an
unknown key enters the registry. A load or registration can affect a later export without
requesting a write. Include hidden values and removals, even when no observer runs.

Windows that share a user layer need the name of an edit at the mutation. An effective-value observer cannot see a
reset under a command-line override or a user value waiting for a definition. Use the same observer list for both
events. A user edit advances the version once and notifies the edit observers before the effective observers.
Baseline loads, registration and reload replay can update the journal without emitting an edit event.
Pass the edit intent to each mutation. A callback can start a new edit while a baseline load is in progress.
Copy an unregistered name for delivery because a callback can register it and free the pending key.
Keep observer IDs across a reload so existing subscriptions and removals still work.

Complete texts can replace one another. Distinct edits need an ordered queue. Each generation
owns a bounded FIFO of complete batches and a mirror of the two groups of saved values.
Only the saver sorts and encodes that mirror. A full queue or a short buffer keeps the names
and revision for retry. The saver grows one shared buffer for oversized batches. Flush includes
accepted batches. Close can supersede them with one complete export.

The interface can already be idle or hidden when a refused batch becomes ready. Record a retry
request only after a full queue, a short buffer or contention for the shared buffer. Give every
request a token so servicing an earlier request cannot consume a later one. The saver polls
capacity and grows the buffer. After a successful check, it signals one normal interface turn.
An allocation failure sends no signal. Only another real publication attempt can request another
allocation. A normal accepted write sends no wake signal. The separate save callback still runs.

The source's pending check only observes accepted work. Flush and close can call it without
servicing retry requests. Only the saver services requests. It calls external signals outside
the mutex. An unconsumed write failure sends one signal, even if later writes also fail.
The writer retains a wake target until the saver joins. The desktop adapter retains the native
wake target without borrowing the window or asking the interface to poll.

During reload, keep the old queue for cancellation. Mark edits by reload number, even for
names already awaiting publication. After the write barrier, the reader prepares a separate
mirror and the candidates for change notification. Adoption replays only concurrent edits,
keeps observer IDs and swaps the mirror before reopening admission. The reader can then
destroy the previous registry and its journal. The new file alone does not request a write.
The read barrier waits for a signal that the saver already authorized. Adoption drops old
retry requests and failure notifications. On cancellation, rearm a request only if the saver
already signalled it and the producer still needs to publish it. Its signal can have arrived
while admission was closed. A failed allocation sends no signal and cancellation does not retry it.

A consumer can link its stable reload marker when it starts the writer. Only the consumer sets
and clears the marker. At the first user edit that sees a pending request, reserve the next
reload number before updating the edit's journal entry. Admission uses that number and closes
the write barrier. Later requests during the read do not start a new generation. A save that
sees the marker leaves its changes and retry state untouched.

Only the live registry holds the marker link. The reader and replay use an unlinked replacement.
Move the link after replay and clear it when the writer stops. Bind it when a journal exists,
even if the saver fails to start: the reader can still prepare and adopt a registry.
Adoption does not clear an unreported saver startup failure or make an unavailable saver
able to persist edits. With no path or no journal, leave the registry unlinked.
A writer without a marker starts its edit generation at explicit admission as before.

Local edits already own their text. Validate every edited name before transferring any ownership.
For an unchanged schema, exchange values with the old registry and let its worker free displaced
strings. Reserve space for unknown names on the reader. If an edited name changes type or moves
across a command-line or policy boundary, decline the adoption. Cancellation keeps all local edits.

### Verify a saved revision

Before handing off a profile, the producer checks that the writer accepted the current revision.
It stops publication, reload and close until verification returns. The worker drains the saver and
compares the file with the same canonical encoding of the accepted mirror. It never reads the live
registry. A matching file cannot excuse a failed write: keep the latest write result under the
saver mutex, independently of the notification consumed by the interface. A later successful
write replaces that result. Verification never creates a missing profile.

Registration can move a pending name into the registered group without a user edit. Track that
change for serialization but keep the original edit's reload number. During adoption a local reset
removes the user value even if a command-line or policy value now decides the setting.

### Report the final write at close

The shutdown worker stops the saver and joins it once. It checks the last write result and any
work the saver left behind. The interface can consume error notifications at any time without
changing that result. If the latest version was not accepted, close submits a complete export
without draining older work first. Otherwise, drain before deciding whether to retry: a newer
accepted write can supersede an earlier failure. When the drain reports a failed write, submit
the latest version once and return the final result. An invalid mirror needs a complete export.
Verification only drains and compares; it never retries a write. A drain that refuses access
does not authorize a retry. If reload is still active, keep admission closed at shutdown.
Closing a fresh profile with no edits does not create a file.

The saver can report a successful write before it releases the payload. This gives Wren the
exact persisted preference bytes without a second export or a read on the interface thread.
The callback runs outside the mutex and in write order, including for final writes and retries.
It borrows the payload only for the call. It does not use the preference registry or the
interface. The saver never calls it after the join.
The saver still owns the write until the callback returns. The callback must not flush,
drain, stop, reload or otherwise wait for that writer.

A retirement claim can succeed while writes are suspended. A successful claim seals admission.
If it drops a pending snapshot, close reports unsaved work, as it does for a snapshot the saver
already took. A rejected claim restores the pending snapshot and leaves admission open.

Retirement preparation refuses an active reload before it waits or calls the claim. It leaves
the pending snapshot alone. After the owner ends reload, it can retry preparation.

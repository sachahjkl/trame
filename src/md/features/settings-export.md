# Manual settings export

The window owns the preference registry. Manual export freezes the generation after it commits pending field edits.
Each task reply reads a bounded number of registry slots and copies a bounded number of bytes. Long names and values
span replies. Even skipped slots count against the budget. The worker receives only export data and never reads the
registry. The capture checks the registry again before it hands off the complete snapshot for writing.

A separate mutation count covers user-layer changes that neither notify effective observers nor ask the writer to
save. The capture also checks registration, pending map storage and the effective version advanced by reload adoption.
If any check fails before handoff, the export fails and preserves the existing file.

The worker accumulates text and row offsets in two flat buffers. A lost task can run its disposal callback on the
window thread, so disposal frees a fixed number of allocations and never walks captured rows. Window closure discards
an incomplete capture. Once the final write is accepted, it can finish without a window or registry.

Destroying a capture clears its cursor and completion flag. The same storage can start a fresh capture.
When a reply reaches the build that already copied a batch, defer the next batch to the next post drain.

Each active path has one identity shared by the page and its jobs. A new request to that path invalidates older
captures and writes that have not entered the write gate. Only workers take the gate. If an older write has entered
it, the newer write waits until the older replacement finishes. A failed replacement leaves the last complete file.
Jobs to other paths remain independent. Only the latest export request can update the page's export note.
The page drops the path when no job needs it. On destruction it detaches all paths and leaves admitted writes alone.

The Page owns separate task slots for import and export file choices. Leaving or destroying the Page cancels both.
Building the Page for a different registry or State also cancels both before changing the binding.
This keeps a late choice from starting a transfer in the next profile. A write already admitted retains its destination.

The synchronous config API and manual export share the encoders. An empty TOML or INI file can be a complete result.
Only explicit completion permits atomic replacement. Own keeps hidden, refused and unknown user values. Foreign
formats apply the current definition's validation to a user value under a higher layer. Check string choices in
bounded slices before transfer, so a worker neither owns nor borrows the choice list.

## Manual import

A worker reads and prepares the complete Own document before the first edit. It splits lines with the same rules as
`load_text` and decodes escapes in the file buffer. It never uses the live registry. It leaves the file untouched.
The preparation rejects a name and decoded value whose combined size exceeds 128 KiB. Check the entire file first,
including unknown and refused values. There is no separate interactive limit on the combined size of all settings.

Classeur stores its group paths in one value. A 96 KiB group value must still import. A synchronous observer can copy
all bytes of one edit into other windows, so the import cannot split a single edit without changing that contract.
Each build applies at most 16 lines. The 32 KiB budget counts input and the space to compare previous values.
A larger entry uses a build by itself. A reply received in the same build must wait. Registry insertion still has the
cost of amortized map and journal growth. Each application's callbacks control their own cost.

Only the interface reads the current definition's choices. Resume matching from the last choice and byte checked.
Charge the comparisons against the byte budget and a separate choice budget. Pass the match result to the ordinary
value validator so it does not scan the choices again.

Apply rows in file order using the same validation, priority and user-edit notifications as `load_text`. Index
duplicates during preparation. Compare each touched name with its effective value before the first row for that name.
Report a net effective change to the page when the last row for that name finishes. Never walk the registered schema.

A second request, closing the page or changing the registry generation discards remaining rows. Already applied
rows stay applied and their synchronous registry observers have run. The job owns the file buffer and flat
metadata arrays. A lost reply releases a fixed number of allocations and never accesses the page.

Record the row's generation immediately before config observers run. If an observer changes the registry, report any
effective change due for that row and stop before the next row. Check the generation again after the page callback.
If the page stays open, use the same frame budget to report changes from earlier rows with unfinished duplicates.
Back and Escape leave through the same procedure as an application that hides the page. A save-only flush keeps the
import active.
The settings button and a switch to an editor view also end the visit. Revoke the page before changing views.
Do the same before stopping a writer, while the page can still commit an unfinished field.

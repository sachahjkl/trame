# The system UI font: intent

CSS `system-ui` names a role. A role and a weight resolve to the system face through the platform's font service.
On Windows, use Segoe UI in the DirectWrite system collection. The role and the literal family share a cache identity.
On Linux, let Fontconfig resolve the generic through its configuration.
Read the collection member from the low bits of `FC_INDEX`. The high bits can identify a one-based named instance.
Use every coordinate of that record in the member's OpenType `fvar` table. Never infer a named instance from its style or requested weight.
When Fontconfig selects a variable pattern, use its explicit `fontvariations` coordinates. An empty list selects the base face.
The family and character fallback loaders share the face for the same file, member and instance or variation settings.
Check that identity before opening the native face to read its table, so new characters can reuse the selected instance.
If the coordinates are unavailable, leave the request open for retry. This includes builds without native table access.
Keep the existing rules for literal family names and the existing application defaults.

On macOS, use CoreText's standard UI role in the current system language. Select the bold trait or the emphasized role.
Apply the italic trait to the selected face when requested.
Open the file CoreText supplies. For a collection, match the PostScript name or the unique matching name table.
The name table identifies an instance whose PostScript name differs from the name of the collection member.
Pass the CoreText variation coordinates to the native backend. Use the requested CSS weight if the face has a `wght` axis.

The common loader owns the request cache. It folds the family by ASCII and includes the requested weight, style and stretch.
The platform adapter selects the family before the cache lookup so aliases share a request key.
All adapters distinguish a published face, a confirmed missing family and an unavailable result.
File-based providers supply the path, face index and optional coordinates in temporary memory.
The loader publishes a face with coordinates under its selection key, because one file and index can serve several instances.
Faces without coordinates share their file and index key. A request caches an alias only after the face is published.
Only a confirmed missing family or missing glyph gets a negative cache entry.
The platform adapter reports when a service call, allocation, source open or face selection needs a retry.
A failed key allocation leaves the request open without entering either cache.
Try the emoji face before the text face when the character requests emoji presentation.
If the emoji lookup needs a retry, use the text result for this lookup without caching it.
Workers can resolve the same request at the same time. Publication keeps one face per key and releases duplicate opens.
The face owns its path and coordinates. Explicit variation edits override selected axes and keep the other coordinates of the base instance.
Resolve system font requests on a worker. Character fallback keeps its own selection and cache.

## Application emoji source

The shared font state owns the emoji face. A window asks the existing font workers to prepare an unresolved source once.
The job borrows the font state until delivery or disposal. Other windows use the same face and preparation request.
A failed source stays failed until the application sets a source again. A lost job releases its claim.

Interface shaping only reads the published face, even through an exact measure or draw call.
Until publication, the ordinary fallback can draw. Keep those shapes and widths out of the word caches.
Publish file-backed emoji from owned bytes so the backend does not need the file during drawing.
Advance the text source epoch on publication. Layout and paint caches then miss without freeing words on the worker.
Tools outside the interface can still load the face on demand.
Exercise the normal drawing path with the file open held on a worker. Use an offscreen Metal target on Apple Silicon.
Metal has no software device. Use the software device for the other desktop backends.

## Face slot publication

The face cache lock serializes writers and protects keys. Lookups by ID stay lock-free.
Reserve ID zero without allocating its chunk. A face owns all of its prepared data until a slot takes ownership.
Prepare its single cascade entry and any required chunk before publishing the slot.
Copy all cascade members before publishing a cascade. A failed copy leaves no slot or key.
Assign the entry its final ID, including the slot generation. Insert the source key under the same lock.
If preparation or key insertion fails, keep the old slot state and release the candidate.
If another worker already inserted the key, return its ID and release the duplicate candidate.

A release store to the slot count publishes a new slot. A release store to the slot generation publishes a reused slot.
Keep the generation separate from the face data. An unloaded slot rejects all IDs until the next publication.
Remove the source key and every alias under the cache lock before retiring the slot.
Removing a key marks its entry as a tombstone without moving other entries. This lets unload remove keys without temporary storage.
The caller still excludes users of a face while unloading it.

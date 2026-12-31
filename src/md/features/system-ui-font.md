# The system UI font: intent

CSS `system-ui` names a role. A role and a weight resolve to the system face through the platform's font service.
On Windows, use Segoe UI in the DirectWrite system collection. The role and the literal family share a cache identity.
On Linux, let Fontconfig resolve the generic through its configuration.
Keep the existing rules for literal family names and the existing application defaults.

On macOS, use CoreText's standard UI role in the current system language. Select the bold trait or the emphasized role.
Apply the italic trait to the selected face when requested.
Open the file CoreText supplies. For a collection, match the PostScript name or the unique matching name table.
The name table identifies an instance whose PostScript name differs from the name of the collection member.
Pass the CoreText variation coordinates to the native backend. Use the requested CSS weight if the face has a `wght` axis.

The file-based providers distinguish a found face, a missing family and an unavailable result.
A found face supplies the path, face index and optional coordinates in temporary memory.
The shared loader publishes a face with coordinates under the request key, because one file and index can serve several instances.
Faces without coordinates share their file and index key. A request caches an alias only after the face is published.
Only a confirmed missing family gets a negative cache entry.
A failed service call, allocation, source open or face selection leaves the request open for retry.
Workers can resolve the same request at the same time. Publication keeps one face per key and releases duplicate opens.
The face owns its path and coordinates. Explicit variation edits override selected axes and keep the other coordinates of the base instance.
Resolve system font requests on a worker. Character fallback keeps its own selection and cache.

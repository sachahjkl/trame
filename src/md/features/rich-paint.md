# Rich text paint

The paint pass needs positioned glyphs. Selection and hit testing need clusters. Keep their shaping path intact.

The overlay text state reuses ready glyphs by exact fragment text, resolved face, size and font source epoch.
Key by the painted text rather than the layout version. This also shares a run between normal and selected paint.
Copy the glyphs and text because frame memory resets and the existing worker cache can evict results.
DirectWrite still shapes on a worker. Store its result only after delivery.
Provisional shaping never enters the paint cache. An unrelated fallback resolution does not discard ready glyphs.

Use four slots per bucket and replace slots in order. Only visible fragments ask for glyphs.
Bound both the number of slots and the bytes per slot so scrolling through new content cannot retain a document's glyphs.
Oversized fragments still draw through the usual shaping path.

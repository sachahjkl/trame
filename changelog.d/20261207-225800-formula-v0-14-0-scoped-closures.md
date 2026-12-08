type: Changed

**Formula `v0.14.0` and scoped closures in `font`**: upgraded the pinned Formula compiler to `v0.14.0` (`24b4f2a`) and replaced the `user: rawptr` parameter on `font.atlas_sync_page` (`font.Upload_Proc`) and `font.slug_sync_page` (`font.Slug_Upload_Proc`) with non-allocating `proc[..]` scoped closures.

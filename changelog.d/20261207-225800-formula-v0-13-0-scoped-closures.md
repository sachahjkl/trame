type: Changed

**Formula `v0.13.0` and scoped closures in `font`**: upgraded the pinned Formula compiler to `v0.13.0` (`fcbe346`) and replaced the `user: rawptr` parameter on `font.atlas_sync_page` (`font.Upload_Proc`) and `font.slug_sync_page` (`font.Slug_Upload_Proc`) with non-allocating `proc[..]` scoped closures.

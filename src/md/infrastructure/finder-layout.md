# Finder layout on disk images

Finder needs a file alias to the background on the final volume. An alias to the staging
file has the wrong volume and file identifiers. Create the alias with CoreServices after
mounting the writable HFS+ image. Convert the detached image without copying its files
to a new filesystem. During the installation test, compare the saved store byte for byte
and resolve its alias against the read-only volume.

The root has only two visible items. A single B-tree leaf holds all six Finder records.
Use the names from the mounted filesystem because HFS+ can decompose Unicode characters.
The background and the icon centres share a 680 by 410 point content area. Keep the
window controls that consume content space hidden. Finder must stay closed during packaging.

Keep the writable mount outside the staging tree. If normal and forced detachment both
fail, report the mount path and never recursively delete through it.

Embed only Graphite so the packaging tool can run outside the checkout. A caller can
supply a PNG without changing the toolkit. Reject an empty command option so a missing
path cannot silently select Graphite. Check the format and the 1360 by 820 pixel size
before resizing. Both TIFF representations must cover the same Finder content area.
Keep intermediate files in a private temporary directory outside the image. Remove
them on success and on failure.

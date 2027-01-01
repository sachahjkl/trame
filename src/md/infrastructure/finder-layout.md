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
Place the two icon centres at the same height, with room for their names below. Keep
the Finder bounds, grid settings and icon positions fixed so the artwork and icons align.

The store uses a fixed Buddy layout: the header and `DSDB` superblock fit in the
smallest blocks, the allocator root has its own block, and the leaf occupies one page.
Buddy offsets start after the file version. The low five bits of an allocated address
store its size exponent. The free lists describe the remaining splits of the initial
2 GiB region. Keep the opaque header words and the `Iloc` tail used by Finder.
Use a zero-initialized allocation for unused table entries, reserved fields and padding.
Check the padding with an arena backed by dirty memory.

Keep the writable mount outside the staging tree. If normal and forced detachment both
fail, report the mount path and never recursively delete through it.

Embed only Graphite so the packaging tool can run outside the checkout. A caller can
supply a PNG without changing the toolkit. Reject an empty command option so a missing
path cannot silently select Graphite. Check the format and the 1360 by 820 pixel size
before resizing. Both TIFF representations must cover the same Finder content area.
Use 72 dpi for the point-sized TIFF. Double the pixel dimensions and dpi for the
second TIFF so Finder can select a sharper representation at the same size.
Keep intermediate files in a private temporary directory outside the image. Remove
them on success and on failure.

Exercise both ways to choose the image on the Mac runner. Leave Hello on the embedded
default. Pass the PNG path explicitly to the separate installation fixture. This checks
the action's argument handling without adding an application asset to the toolkit.
Test the store and alias again after conversion and remounting. A launch alone cannot
confirm which background Finder will resolve.

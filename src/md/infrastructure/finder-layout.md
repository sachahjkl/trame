# Finder layout on disk images

Finder needs a file alias to the background on the final volume. An alias to the staging
file has the wrong volume and file identifiers. Create the alias with CoreServices after
mounting the writable HFS+ image. Keep the volume and file identity from that record.
Store the mount path under `/Volumes`, using the mounted volume's name in NFC.
Use fixed-disk metadata and omit the enclosing disk image alias and home path hint.
These fields otherwise tie the Finder background to the packaging machine.
CoreFoundation bookmarks use a different format from the Alias Manager record in `icvp`.

Convert the detached image without copying its files to a new filesystem. Resolve the
exact alias before conversion and after remounting outside `/Volumes`. The volume and
file identity must allow resolution when the mount path differs from the stored path.
Compare the saved store byte for byte during the installation test.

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

The packager and updater share one mount cycle. Read the attach client's `-plist` response
from a private pipe with a byte limit. Require a complete response from a successful
client. CoreFoundation reads the property list. Exactly one system entity must name the
canonical mount point and its device. That device must be unique in the response.
`statfs` must report the same point and device in the requested access mode. Record its
filesystem ID. Check all four values before using the volume and before each detach.

If the attach client never starts, the caller can remove the empty point. A normal exit reports
the client's result, but can leave a system request in progress. A volume already at the point
cannot confirm the request by itself, even on the first observation. If the response is absent,
truncated or ambiguous, the attach stays uncertain. If attach is uncertain or the volume disappears,
changes identity or has the wrong access mode, keep the mount and image.
Do not infer ownership of a volume from a failed directory removal.

After a normal detach refusal, make one short forced attempt if the same volume remains.
If detach times out, keep the image without sending another request. The identity check precedes
the command; it does not make the observation and the command atomic.
Detach does not need a file for output. Forced detach can authorize cleanup but cannot
authorize conversion, publication or installation. Remove the mount point without recursion
before removing its work tree. Keep the destination of an uncertain writer. The packaging
diagnostic gives the paths left for inspection.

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

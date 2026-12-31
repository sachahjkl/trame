# Pages release checks

Shared runners can exhaust GitHub's anonymous API quota. Only the latest release lookup needs the job token.
Keep that request in a separate step so the checker and application tool never inherit the token.
Downloads must work for visitors without credentials.

Pass one response through a fresh runner file. A failed lookup or invalid file stops deployment.
Retrying anonymously can hit the same quota or observe a different release.
Local checks use the anonymous API. Both paths compare versions before resolving the tag because publication can still be pending.

The Apple Silicon disk image and its checksum are public downloads in every release layout. Both home pages link to them.
The signed update manifest and its signature are release assets, without links on the home pages.
Tower uses the stable channel for the disk image. The other release layouts use the manifest without a channel.
Keep the disk image outside the list of standalone update programs so each layout keeps its Linux and Windows contracts.

Require canonical public URLs for all four disk image assets. Match the checksum and the signed manifest to GitHub's metadata.
Require a single canonical checksum line so the published file can also serve as input to `shasum -a 256 -c`.
Download the exact disk image advertised on the site to a private directory. Limit the transfer to its recorded size.
Run the application tool's `update verify-dmg` from the application checkout. It checks the signature with that application's
public key and verifies the downloaded bytes, version, and channel. GitHub metadata alone cannot verify the bytes visitors receive.
An older latest release keeps the current site in place. A missing or invalid asset in the current release fails the check and also keeps the current site.

The composite action owns the checker source. A local action and an action pinned by commit both resolve that source from their action directory.
The application checkout still supplies the compiler, the site output, the release tool and the history. Check its Trame gitlink independently.
Run the release fixtures in Linux CI because desktop tests do not exercise the Pages runner.

# Pages release checks

Shared runners can exhaust GitHub's anonymous API quota. Only the latest release lookup needs the job token.
Keep that request in a separate step so the checker and application tool never inherit the token.
Downloads must work for visitors without credentials.

Pass one response through a fresh runner file. A failed lookup or invalid file stops deployment.
Retrying anonymously can hit the same quota or observe a different release.
Local checks use the anonymous API. Both paths compare versions before resolving the tag because publication can still be pending.

The Apple Silicon disk image and its checksum are public downloads in every release layout. Both home pages link to them.
Keep the disk image outside the update platform list. An app signed ad hoc and distributed without notarization has no signed update manifest here.
Require the disk image to answer an anonymous HEAD request. Fetch only its small checksum and match its size and digest to GitHub's metadata.
Require a single canonical checksum line so the published file can also serve as input to `shasum -a 256 -c`.

The composite action owns the checker source. A local action and an action pinned by commit both resolve that source from their action directory.
The application checkout still supplies the compiler, the site output, the release tool and the history. Check its Trame gitlink independently.
Run the release fixtures in Linux CI because desktop tests do not exercise the Pages runner.

# Signed disk image manifests

The Mac release uses schema 1 and the product's existing update key and signing context.
The signed version is a stable `X.Y.Z`. The optional channel identifies the feed.
Publish `<product>-<version>-macos-arm64.dmg`, `update-macos-arm64[-<channel>].json` and its `.sig`.
The size and SHA-256 cover the final disk image byte for byte, including its trailer.
Finish all disk image signing before generating the manifest.

The package tool creates read-only UDZO images with `hdiutil`. Identify their UDIF container from the version 4
`koly` trailer, its header size and the bounded data and XML ranges it references.
Linux release tools can do that without mounting the image. This check identifies the container only.
The product signature authenticates the manifest and is required on every Mac feed.
The Mac installer remains responsible for checking the image and bundle.

The disk image commands are explicit. `PLATFORMS` still lists only standalone Linux and Windows programs,
so existing publication loops and earlier product feeds do not start signing disk images.
On Mac, binary integrity also requires the container check. For existing programs it still checks size and hash.

The application tool exposes these commands through `toolbox.update_command`:

```text
update manifest-dmg <dmg> <version> <channel|-> <out.json>
update verify-dmg <manifest.json> <dmg> <version> <channel|->
```

The first command uses `UPDATE_SIGNING_KEY` and checks it against the configured product's public key before writing.
The second command uses only the public key and checks the signed version against the version argument.
Both require the canonical basenames and enforce the product's payload size limit.

The site, manifest and product release tests share the synthetic UDIF image in `trame:testkit/update_fixture`.
The fixture writes the trailer independently of the production reader.
This keeps the format check separate from mounting, which requires a real image on a Mac.

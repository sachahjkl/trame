# Local release preparation

The tag can start publication before branch CI has tested the release commit.
Apps that distribute a tested Apple Silicon disk image select `prepare_only` in their release tool.
This project policy has no command-line override.

Reuse the publisher's local commit and tag path. The release files and checks stay the same.
The maintainer pushes master first and verifies that exact commit before pushing the tag.
See [Release commands](../../../docs/release.md#release-commands).

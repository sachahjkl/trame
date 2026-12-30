# Third-party notices

Every build ships the same file. Resolve each supported target separately before combining crates.
Combining targets first can apply a Windows feature to a Linux dependency. Resolving each part separately
can select versions from lock files that the build never uses.

Cargo metadata can unify features from build and development dependencies even with a platform filter.
Use `cargo tree` as the only dependency traversal. Match its names and versions against metadata
before reading licences. Local packages count towards coverage but their code already has attribution.
An unmatched package invalidates the file. Silently skipping it can omit a required licence.

The build and notices share `native_parts`. Only Rust parts select features of `native/trame`.
An application can carry these parts in its own library on just one system. Its `notice_project`
callback selects that system's manifests and parts once. The original project owns the target list,
toolkit location, works and licence texts. This keeps the file independent of the host and avoids recursion.

Keep paths used to run Cargo separate from display names. A checkout or build directory can differ
between machines. List each library once and merge crates by name and version.

# Third-party notices

`toolbox.third_party_notices` writes a program's `THIRD-PARTY-NOTICES`: the licence texts of what its executable holds
besides its own code. The release puts the file beside the program. A check fails when the file is not what the command
writes.

## What a program states

The toolkit knows its own works (its licence, fonts, icons, Formula's standard library) and its native libraries
(`native_crates(features)`). A program states the rest in its `Project`:

- `crates`: the Cargo manifests of its own Rust libraries (opencode native's `native/ocn_native/Cargo.toml`).
- `works`: what it links or embeds that no crate brings (libghostty-vt, built from Zig sources): a name, a licence id and
  the licence's file in the project or its text.

One file per project. A program's crates and the toolkit's are deduplicated by name and version: a program that builds
the toolkit's crates into its own library (trame_webp, trame_mermaid by path) lists each crate once.

## One file for every target

The notices include crates for Linux x64, Windows x64 and macOS on Apple Silicon. Each target in `NOTICES_TARGETS` adds
one `--filter-platform` to the same `cargo metadata` call. Cargo returns the union for the project's manifests
regardless of the host. A manifest with no Apple-specific dependencies adds no Apple-specific notices.

The same file goes beside each build. Including a licence for a crate that one build does not use is acceptable.
Omitting a licence for a crate that another build uses is not.

`cargo metadata` runs without `--offline` to fetch crates for targets that the host build does not fetch.
`--locked` keeps the versions from the lock file.

## Path crates

A crate without a source (a path dependency) is walked for its dependencies but not listed. It is the program's code or
the toolkit's, whose licences the file already gives; neither ships a licence file of its own. A third party's crate kept
in a project is a path crate too: the program states it as a work.

A crate from the registry whose package ships no licence file (webview2-com: its repository has a LICENSE, its package
none) takes the text the program gives for its name (`Project_Work.crate`), kept in the program's tree. The tool never
fetches a text from the network: the notices must be the same on every run. It names every such crate in one error, so
the program fixes them in one pass.

## Shared licences for file search

`trame_filesearch` reaches `objc2-core-foundation` and `objc2-core-services` through `notify` on macOS. Their 0.3.2
archives have no licence file. Both package manifests declare `Zlib OR Apache-2.0 OR MIT`. Both archives point to
[objc2 revision `7b1abfd750a2cacaea71d6a56ecfb83cb7de560b`][objc2] in `.cargo_vcs_info.json`.

Trame keeps the [shared upstream notice][upstream-license] verbatim, including its note on the Apple SDK.
Trame also includes the [Apache-2.0 text][apache], one of the options that upstream offers. The generator inserts these
texts only when it finds either crate among the linked dependencies. Applications do not need to carry their own copies.

The archive SHA-256 values match `native/filesearch/Cargo.lock`:

- [objc2-core-foundation 0.3.2][foundation]: `2a180dd8642fa45cdb7dd721cd4c11b1cadd4929ce112ebd8b9f5803cc79d536`
- [objc2-core-services 0.3.2][services]: `583300ad934cba24ff5292aee751ecc070f7ca6b39a574cc21b7b5e588e06a0b`

[objc2]: https://github.com/madsmtm/objc2/tree/7b1abfd750a2cacaea71d6a56ecfb83cb7de560b
[upstream-license]: https://github.com/madsmtm/objc2/blob/7b1abfd750a2cacaea71d6a56ecfb83cb7de560b/LICENSE.md
[apache]: https://www.apache.org/licenses/LICENSE-2.0.txt
[foundation]: https://static.crates.io/crates/objc2-core-foundation/objc2-core-foundation-0.3.2.crate
[services]: https://static.crates.io/crates/objc2-core-services/objc2-core-services-0.3.2.crate

## Refused

- A notices file per system: several files to release, a check that depends on the system.
- `--offline`: a fresh registry can lack crates for other targets.
- Listing a path crate: the program's own crates have no licence file, and the program's licence is already named.

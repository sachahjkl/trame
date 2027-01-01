# release: a program's release

`#import "trame:release"`. The steps of a release, the same on a laptop and in a
release workflow; a project's own tool (`tools/<tool>`) gives them its `Release_Options` and calls them as its commands.

For applications that push master and a tag together, run Trame's `.github/actions/require-branch-ci`
before publishing the tag. Give the publish job read access to Actions and checks. The action waits
for the same commit's `ci.yml` push run on master. If it fails, fix the failure or rerun that check
before retrying publication. Manual builds keep their own checks.

## Signed local tests

Use the Linux x86-64 `testproof` package for a reviewed application commit.
Run it from the application's Nix development shell with its pinned Trame checkout.
The application must expose `tools/<project>tool check`. Prepare its Cargo registry first.
The worker has no network. It uses lavapipe and reads the registry without access to Cargo credentials.

1. Generate a dedicated Cosign key pair in a private directory on the signing account.
   The unattended signer uses an empty Cosign passphrase. Restrict key access to that account.
2. Set the GitHub repository variable `TEST_PROOF_PUBLIC_KEY` to the public PEM.
3. Run `testproof record owner/project 1,29,795 /path/to/key-prefix`.
   Replace the example counts with the expected totals in execution order.
   The signer checks out HEAD and its Trame commit in fresh clones.
   It signs only after a successful exit and an exact match for every Formula test summary.
4. Push `refs/notes/test-results/<full-commit-id>` with the release branch in one atomic push.
5. After checkout, run Trame's `.github/actions/test-proof` at a pinned commit.
   Pass `public-key` from repository settings and `totals` from the release policy.
   Require this job before publication. A missing note, wrong key or result older than 24 hours fails verification.

To check a local note, run `testproof verify owner/project 1,29,795 /path/to/key-prefix.pub`.
The note contains the in-toto statement and Cosign bundle. Verification uses the pinned key without a public transparency log.
Logs stay under `~/.local/state/trame/testproof`. The statement binds their SHA-256 digest.
It covers the Linux profile only. Counts cannot distinguish different tests with the same total.

## Coordinate consumer pins

Run this Linux command from the Trame checkout. Give it a local release tag.
Omit the checkout paths to check the sibling applications in `tests/downstream/suite.txt`.

```sh
./build/trame coordinate v0.424.0 ../classeur ../tower
./build/trame coordinate v0.424.0 ../classeur ../tower --prepare
```

The tag fixes both revisions: Trame comes from the tag and Formula comes from the tagged `flake.lock`.
The command takes each consumer's committed `HEAD`, reports its pin patch and checks it in a separate clone.
It builds the exact Formula revision with Nix. It then builds the consumer and runs its tests in the locked
development shell without access to the desktop session.

Use consumers with a Trame gitlink, a commit-pinned Trame GitHub URL and a Nix flake.
A direct Formula input must use a commit-pinned Formula GitHub URL when its revision needs to change.
For a `follows` edge or inherited Formula input, Nix resolves the existing input graph.
A graph that resolves a different Formula revision fails the check. Formula vendor manifests are outside this migration.
For [custom checks](toolbox.md#consumer-checks), initialize the application's submodules locally first.

Preview discards the clones after verification. If you request `--prepare`, the command keeps the verified clones in
one `build/coordinate-*` directory. Only a passing batch produces that directory. Review each clone with
`git diff --cached` before committing there. The command leaves the source checkouts and their local edits intact.
Nix needs the release inputs and build dependencies in its cache or available from their sources.

## Release commands

```formula
config :: proc() -> release.Release_Options {
	@(static) files := [?][2]string{{"README.md", "README.md"}, {"LICENSE", "LICENSE"}}
	return {project = project(), dist = "build/dist", files = files[:], check = proc() -> cli.Exit { return run_check(nil) }}
}
release.package_archive(config(), args)   // <tool> package [version]
release.notes(config(), args)      // <tool> notes <version>
release.ship(config(), args)       // <tool> ship <patch|minor|major|x.y.z> [--dry-run]
```

Each step returns a `cli.Exit`, as a command does. `check` is the project's checks: `ship` commits only when it
returns `.Done`.

`Release_Options.project` is the project's `toolbox.Project` ([toolbox.md](toolbox.md)): its name, repository, changelog, version file
and line, and release build; its fields read as the Release_Options's (`o.name`).

`commands(o) -> [3]toolbox.Command` gives the three as commands of the project's tool (`package`, `notes`, `ship`), for
`toolbox.tool_main`; the Release_Options is copied, its slices must live as long as the tool (a `@(static)` table, or main's frame):

```formula
release_commands := release.commands(config())
toolbox.tool_main("classeurtool", {build, test, check, release_commands[0], release_commands[1], release_commands[2]}, toolbox.ROOT_MARK_DEFAULT)
```

| Step | What it does |
|---|---|
| `package_archive` | `<dist>/<name>-<version>-linux-x64.tar.gz` (stripped, mode 755, owner 0) or `<name>-<version>-windows-x64.zip`: the program and `files`, and `<archive>.sha256`. A version given (a tag, `v` or not) must be the sources'. |
| `notes` | The changelog's section of a version on the standard output: a GitHub release's notes. |
| `ship` | From a clean checkout (any branch, a worktree, a detached HEAD): the fragments checked (a malformed one stops it, and so does nothing to release), then `publish` (below): the number, the fragments assembled into `## [<version>] - <today>` with the version's link, the sources' version set, `check` run, a commit (the changelog, `changelog.d/` and the version file), the annotated tag `v<version>`, master and the tag pushed at once. `--dry-run` shows the section it would release. |

Set `Release_Options.prepare_only` to keep the release commit and annotated tag local.
Use it when branch CI and Apple Silicon tests must verify the release commit before publication.
The same checks run before the commit. There is no command-line override.
`--dry-run` only previews the changelog section.

1. Push the release commit to master.
2. Check branch CI and test on Apple Silicon for that exact commit.
3. If both pass, push the verified tag.

The changelog is made of fragments ([changelog.md](changelog.md)): a change adds its file to `changelog.d/`, beside
`Release_Options.changelog`, and never edits the changelog. `ship` assembles them: the version's section, its link
(`<repository>/releases/tag/v<version>`), the fragments deleted. A changelog that still has an `## [Unreleased]` section
written by hand gets its entries in the version too, after the fragments', and loses the section.

Each `Release_Options.files` pair gives a source file and a relative archive path such as `data/logo.png`.
Use `/` between path components on both systems. `package_archive` creates the parent folders.
After packing, `verify_archive` extracts these files from the versioned folder into an empty temporary folder.
It compares each file's SHA-256 with the source file's SHA-256. If a file is missing or differs,
packaging stops before signing the update or writing the archive checksum.

A program that updates itself ([update.md](update.md)) gives its product in `Release_Options.update`: `package_archive` then writes, beside
the archive, the program alone (`expected_file_name`, stripped on Linux as in the archive), what an installed copy downloads,
and its manifest and `.sig` (`manifest_name`), signed by `$UPDATE_SIGNING_KEY` ([toolbox.md](toolbox.md)). A release (a
version given) without the key is refused; a package without a version is not signed. The release workflow gives the key
as a secret and uploads `<dist>/*`.

The pure parts are there for a project's own steps: `semver`, `semver_newer`; the version line's (`version_of`,
`version_set`) are `trame:toolbox`'s ([toolbox.md](toolbox.md)). The changelog's are in `trame:changelog` ([changelog.md](changelog.md)).

A release workflow on a tag `v*` runs the project's checks, `package`, then `gh release create <tag> <dist>/* --notes-file`
with `notes`' output (classeur's and papier's `.github/workflows/release.yml`).

## publish: the number, the commit, the tag and the push

`release.publish(Publish)` is the end of every release, `ship`'s and the toolkit's own (`trame release`):

1. `git fetch --tags origin master`, then `origin/master` merged into HEAD when HEAD lacks some of it (a worktree or a
   detached HEAD works; a branch's own merges stay as they are);
2. the version: `version_next(last, asked)`, `last` the highest tag `v<x.y.z>` (or `Publish.floor`, the sources' version, when
   no tag says more); `asked` is `patch`, `minor`, `major` or an exact `x.y.z`, which must come after `last`;
3. If set, `Publish.check(head, user)` checks the candidate on each attempt. An error stops publication without a reset.
   The writer only runs if HEAD and the clean checkout still match. Trame checks CI, Pages and every application in `tests/downstream/release.txt`.
   `Publish.write(version)` writes the release's files and gives the paths to commit and the subject (the checkout is reset
   when it fails);
4. a commit, the annotated tag `v<version>`, then `git push --atomic origin HEAD:refs/heads/master refs/tags/v<version>`.

When origin moved meanwhile (another session published), the atomic push is refused and nothing went out: the commit and
the tag are undone and it starts again at 1 with the next number, `Publish.tries` times (3). A tag is never published
without its commit on master. `Publish.no_push` stops after the tag.

The toolkit's own release (`trame release`, [CONTRIBUTING.md](../CONTRIBUTING.md)) gets its demo programs from the Release
workflow (`.github/workflows/release.yml`): one Windows x64 zip per demo, attached once the release is published.
`./build/trame demos` builds the same zips locally, in `build/demos`.

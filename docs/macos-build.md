# Build for Apple Silicon

## Build the example locally

Use an Apple Silicon Mac with the Xcode Command Line Tools, a Formula compiler
with Darwin arm64 object support, and Rust with the `aarch64-apple-darwin` target.

From the Trame checkout, build the tool and the example:

```sh
mkdir -p build
formula build --target darwin --emit obj --collection trame=src --collection vendor=vendor tools/trame -o build/trame.o
clang -arch arm64 build/trame.o -framework AppKit -framework QuartzCore -lobjc -o build/trame
./build/trame build hello
```

Check the executable type without opening a window:

```sh
file build/hello
```

The output identifies a Mach-O arm64 executable. Trame builds the Rust text
archive with Cargo and stores it in `build/native/darwin-arm64`. The cache
stamp identifies the Rust target, requested features, and Cargo profile.
Darwin builds use this local cache. They do not download release archives or
read `TRAME_NATIVE_PREBUILT`.

For a program with `toolbox.Feature.Vt`, such as Plume, the project tool builds
the terminal archive with Zig. To build both archives in Trame, run:

```sh
./build/trame build_native -features:text,vt
```

Trame checks the SHA-256 of the official Zig download before use. It installs
`libghostty-vt.a` beside `libtrame_native.a` in `build/native/darwin-arm64`.
The project tool writes the archives to the project's build directory.
The final Clang command links the archives from that directory.
It also links the SDK's `libiconv` for applications that use libgit2.

To check the example's Formula code for Darwin without linking it:

```sh
formula check --target darwin --collection trame=src --collection vendor=vendor examples/hello
```

Project tools use `check_darwin` to check a project's source with its Darwin
feature defines. The cross-target check requires neither the macOS SDK nor the
Rust archive.

## Build an application in GitHub Actions

Use the `build-formula-darwin` action in a Linux job to build Formula from the Trame lock file.
Make the `macos-26` job depend on that job.
Check out the application and its submodules before you run the macOS actions.

Run these steps from the application repository:

```yaml
- uses: ./ext/trame/.github/actions/setup-formula-darwin
- uses: ./ext/trame/.github/actions/build-app-darwin
  id: app
  with:
    program: galerie
    debug: "true"
- uses: ./ext/trame/.github/actions/package-darwin
  with:
    executable: build/galerie
    finder-test: build/galerietool
    name: Galerie
    id: software.froment.galerie
    version: ${{ steps.app.outputs.version }}
    icon: .project/image.png
```

`build-app-darwin` builds and checks the signatures of `build/trame` and `build/<program>tool`.
It passes `build debug` for the Finder test and `build release` by default, then checks the architecture and signature.
The application must print `<program> x.y.z` to standard output and exit successfully when called with `--version`.
The action returns `x.y.z` in its `version` output.

For an isolated Finder test, use both `debug: "true"` and `finder-test` as shown above.
The package action tests a temporary debug bundle. It runs the application tool with `build release`
before creating the disk image. If the application has no Finder test, omit both inputs.

If Trame is in another checkout directory, set `trame` to that directory in both the build and package actions.
The default is `ext/trame`.
See [Package a macOS application](macos-package.md) for the disk image and installation test.

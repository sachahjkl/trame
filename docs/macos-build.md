# Build the Apple Silicon example

Use an Apple Silicon Mac with the Xcode Command Line Tools, a Formula compiler
with Darwin arm64 object support, and Rust with the `aarch64-apple-darwin` target.

From the Trame checkout, build the tool and the example:

```sh
mkdir -p build
formula build --target darwin --emit obj --collection trame=src --collection vendor=vendor tools/trame -o build/trame.o
clang -arch arm64 build/trame.o -o build/trame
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

To check the example's Formula code for Darwin without linking it:

```sh
formula check --target darwin --collection trame=src --collection vendor=vendor examples/hello
```

Project tools use `check_darwin` to check a project's source with its Darwin
feature defines. The cross-target check requires neither the macOS SDK nor the
Rust archive.

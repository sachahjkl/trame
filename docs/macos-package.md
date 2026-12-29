# Package a macOS application

Run `trame macos` on macOS with the Xcode command line tools. Give it an existing Mach-O executable.
It packages one executable and its icon. Link or embed any non-system dependencies before packaging.

```sh
./build/trame macos ./build/my-app \
  '-name:My App' -id:house.example.my-app -version:1.2.3 \
  -icon:assets/logo.png -out:build/packages
```

The command writes `My App.app` and `My App.dmg` to `-out`. The default directory is `build/macos` in the Trame checkout.
If either output exists, choose another directory. The command refuses to overwrite an existing output.
Relative arguments resolve against the current directory.

Use an ICNS file or a square PNG. For a PNG, `sips` and `iconutil` produce the standard icon sizes.
A 1024 × 1024 PNG provides the largest size at its native resolution.
The disk image contains the signed app and a symbolic link to `/Applications`.
The command uses an ad hoc signature and checks it with `codesign --verify --deep --strict`.
An ad hoc signature does not satisfy Gatekeeper for public distribution.

## Document types

Use `-documents:<path>` to supply a plist whose root is the array for `CFBundleDocumentTypes`.
For each document type, give its name, its role, and its content type identifiers.
See [the test plist](../tests/macos_package/documents.plist) for a viewer of plain text.

## Installation test

On an isolated `macos-26` runner, add `-install-test` to verify and mount the image read-only.
The command checks the `Applications` link and copies the app into a private, temporary `Applications` directory.
It detaches the image before checking the installed copy's signature.

Use `-launch-test:<argument>` to include the installation test and run the installed executable after detachment.
This option requires a GitHub Actions runner on macOS 26. It passes one argument to the installed executable.
The test starts the executable with a private working directory and environment. It requires exit code zero within 60 seconds.
If your app opens a window, implement a test argument that verifies the first window and then exits.

With `trame` built, run this opt-in test on the runner:

```sh
formula build tests/macos_package -o build/macos-package-fixture
./build/trame macos build/macos-package-fixture \
  '-name:Package & Install Test' -id:house.sacha.trame-package-test -version:1.0.0 \
  -icon:.project/image.png -documents:tests/macos_package/documents.plist \
  -out:build/macos-package-test -launch-test:--check-install
```

The fixture checks the installed path, the bundle files and the absence of the mounted app.

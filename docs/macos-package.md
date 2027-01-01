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

## Disk image background

Finder displays the application and the Applications folder over a Graphite background.
To use your own background, pass `-dmg-background:packaging/dmg-background.png` to `trame macos`.
In the `package-darwin` action, set `dmg-background: packaging/dmg-background.png` under `with`.

Use a 1360 × 820 pixel PNG. The Finder content area measures 680 × 410 points.
Leave space for two 110-point icons centred at (175, 221) and (505, 221), with labels below.
Finder draws the icons and labels. Include any arrow or instructions in the image.

If your Formula tool stages its own disk image on macOS, call `trame:toolbox` directly:

```formula
why := toolbox.disk_image_background(image_dir, "packaging/dmg-background.png")
if why != "" do return why
```

Use the staging directory that contains the app and the Applications link.
The function writes `.background/install.tiff` with 1× and 2× representations.
Omit the second argument to use Graphite. An invalid custom image stops packaging.
The `trame macos` command also writes the Finder layout and checks the background alias during `-install-test`.

## Check the executable

The command runs `xcrun vtool -arch arm64 -show-build` on the executable inside the bundle.
Its `platform` must be `MACOS` and its `minos` must match the deployment target, currently `13.0`.
The SDK version can differ from the deployment target.

On the isolated macOS 26 runner, add `-finder-test:build/galerietool` to package a debug build of Galerie.
The command signs a temporary `.app` and runs `build/galerietool finder-test` with that bundle.
If the test passes, it runs `build/galerietool build release` and checks the new executable's signature and version.
The first line of `--version` must contain the executable or bundle name and the exact package version.
Build details can follow in parentheses, as in `My App 1.2.3 (abc123)`. Trame ignores later lines.
The release build must replace the development executable with a different binary.
An unchanged executable fails the check. Only the release bundle enters the disk image.
Use `-launch-test` to check the installed release after the disk image is detached.

For applications that open a window without a document, set `window-test: "true"` in `package-darwin`.
The command-line equivalent is `-window-test`. Use an isolated `macos-26` runner.

For a second launch with a document, also set `installed-document: build/wrentool` or pass `-installed-document:build/wrentool`.
After the first window exits normally, Trame runs `build/wrentool installed-document <bundle> <root>`.
Both paths are absolute. The copied bundle is inside the private installation root.
Create a fresh fixture and profile below that root. Trame removes the root after the command finishes.
A nonzero exit or a five-minute timeout fails the disk image check.
LaunchServices starts the installed copy after the disk image is detached. The application needs no test argument or CDP endpoint.
The installed window check sets `HOME` and `CFFIXED_USER_HOME` to the same fresh, private profile directory.
It also sets `TMPDIR` and all five XDG directory variables listed below to separate directories inside the profile.
Trame uses this profile even when an argument selects a workspace. It removes the profile after the window check finishes.
Trame checks visible WindowServer pixels against a submitted Metal frame.
To save the verified window with its native title bar, also set `window-screenshot: "true"` (`-window-screenshot`).
The action writes `build/macos/window.png` before requesting shutdown. The image excludes the desktop and other applications.
The test requests a normal quit. A timeout or forced cleanup fails the test.
If you also set `launch-test`, the direct executable check runs first.

`toolbox.window_test(bundle)` runs this check on a private install. It returns an empty string on success.

Direct calls to `toolbox.window_test` use the environment entries supplied by the caller.
Use `environment = {"HOME=/private/test home", "NIX_CONFIG=key = value"}` to configure the installed copy.
Each `NAME=value` becomes one `open --env` argument before the application arguments. Do not quote the value.
The test rejects duplicate names, NUL bytes and names outside this list:

- `PATH`, `HOME`, `CFFIXED_USER_HOME`, `TMPDIR`
- `XDG_CONFIG_HOME`, `XDG_DATA_HOME`, `XDG_CACHE_HOME`, `XDG_STATE_HOME`, `XDG_RUNTIME_DIR`
- `NIX_CONF_DIR`, `NIX_USER_CONF_FILES`, `NIX_CONFIG`
- `REX_SERVER`, `REX_BIN_DIR`

It refuses an existing instance. It waits up to 60 seconds for visible content and 8 seconds for a normal exit.
For a direct display check, call `render.metal_window_check(&renderer)` before the first frame and after each frame.
It returns zero until WindowServer matches the submitted frame, then returns the number of matching foreground samples.
This result is independent of Metal presentation timestamps.

Use an ICNS file or a square PNG. For a PNG, `sips` and `iconutil` produce the standard icon sizes.
A 1024 × 1024 PNG provides the largest size at its native resolution.
The disk image contains the signed app and a symbolic link to `/Applications`.
The command uses an ad hoc signature and checks it with `codesign --verify --deep --strict`.
An ad hoc signature does not satisfy Gatekeeper for public distribution.

## Document types

Use `-documents:<path>` to supply a plist whose root is the array for `CFBundleDocumentTypes`.
For each document type, give its name, its role, and its content type identifiers.
See [the test plist](../tests/macos_package/documents.plist) for a viewer of plain text.

Use `-resources:<directory>` or the `resources` input of `package-darwin` to include additional files.
The packager copies the directory contents into `Contents/Resources` before signing each bundle.
For example, `-resources:assets` puts `assets/data/catalogue.json` at `Contents/Resources/data/catalogue.json`.
Use regular files and directories only. Keep the output outside that directory. Reserve `AppIcon.icns` for the application icon.

## Licence files

Pass `-application-root:<directory>` to include `LICENSE` and `THIRD-PARTY-NOTICES` from that directory.
The `package-darwin` action sets `application-root` to `.` by default. This selects the project directory.
For a project in a subdirectory, set `application-root` to that directory. The `trame` input only selects the toolkit.
Without `-application-root`, a direct `trame macos` command skips this step.

Trame skips absent files. It rejects symbolic links, unreadable files and non-regular files.
Before signing, Trame adds each file to `Contents/Resources`. If a resource already has that name, its bytes must match.
Trame checks the bytes after signing and again after installation when you use `-install-test`.

## Installation test

On an isolated `macos-26` runner, add `-install-test` to verify and mount the image read-only.
The command checks the `Applications` link and copies the app into a private, temporary `Applications` directory.
The device reported by `hdiutil attach` must match the device mounted at the requested point.
It detaches the image before checking the installed copy's signature.
If the mount or a write cannot be confirmed, the command fails and reports the paths it kept.
The command requires a successful normal detach before it converts or publishes an image.
The installed `Info.plist` and main executable must be regular files and match the signed staging bundle byte for byte.
The installation test logs `Verified installed DMG identity` with the bundle identifier, version and executable name before launch.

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
  -application-root:tests/macos_package/project \
  -resources:tests/macos_package/resources -out:build/macos-package-test -launch-test:--check-install
```

The fixture checks the installed path, the bundle files and the absence of the mounted app.

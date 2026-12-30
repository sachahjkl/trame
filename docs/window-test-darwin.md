# Test a loaded window on macOS

Use the isolated macOS 26 runner. Set `window-test: "true"` in `package-darwin`.
Set `window-test-argument` to the argument that selects the application data to check.
The package test starts the installed copy with [fresh profile directories](macos-package.md).
For a PNG of the installed window, set `window-screenshot: "true"`.

In the application, check that the expected data is on screen. Call `platform.window_test_ready(w)` before presenting that window.
If the condition changes, pass `false` before presenting another frame. The flag belongs to that window.
The call does not start a capture. Only a launch with a test nonce enables the window check.

For several arguments, call `toolbox.window_test(bundle, screenshot, arguments, require_ready = true)` from the application tool.
If the fixture needs specific directories, pass them in `environment`.
LaunchServices receives the arguments separately. The runner checks the application identity, the ready frame and normal exit.
An ordinary startup frame cannot satisfy this check. If no ready frame appears within 60 seconds, the test fails.

## Finder profiles

The cold launch uses the same [private directory layout](macos-package.md) as the installed window check.
`toolbox.macos_test_environment(root)` creates a fresh profile under `root` and returns eight environment entries and an error string.
If the error string is empty, keep `root` until the application exits. Remove it after the test.
The entries use temporary memory. The Finder test also sets `TRAME_DEVTOOLS` for its private connection.

Pass `cold_args = {"--profile", "{profile}"}` to `toolbox.finder_test` or `toolbox.finder_command`.
Keep command arguments alive for the lifetime of the command. Trame replaces `{profile}` with a separate application directory.
The second document goes to the running application without arguments. Trame removes the profile after the test.

## Capture the second Finder document

Set `finder-test` to the application tool. Set `finder-screenshot: "true"` in `package-darwin`.
After the second document passes validation, Trame saves its client area in `build/macos/finder.png`.
The image comes from the private test bundle. Use `window.png` to check the installed application and its native title bar.

If the second document opens in another window, validate that window first.
Return `toolbox.finder_capture(&second)` from the validation callback before closing the second connection.
Without a capture request, this call returns an empty string.
For a direct `toolbox.finder_test` call, pass the same absolute `screenshot` path to both functions.
Use a new path for each run.

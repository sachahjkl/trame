# Test a loaded window on macOS

Use the isolated macOS 26 runner. Set `window-test: "true"` in `package-darwin`.
Set `window-test-argument` to the argument that starts the application with its test profile.
For a PNG of the installed window, set `window-screenshot: "true"`.

In the application, check that the expected data is on screen. Call `platform.window_test_ready(w)` before presenting that window.
If the condition changes, pass `false` before presenting another frame. The flag belongs to that window.
The call does not start a capture. Only a launch with a test nonce enables the window check.

For several arguments, call `toolbox.window_test(bundle, screenshot, arguments, require_ready = true)` from the application tool.
LaunchServices receives the arguments separately. The runner checks the application identity, the ready frame and normal exit.
An ordinary startup frame cannot satisfy this check. If no ready frame appears within 60 seconds, the test fails.

## Finder profiles

Pass `cold_args = {"--profile", "{profile}"}` to `toolbox.finder_test` or `toolbox.finder_command`.
Keep command arguments alive for the lifetime of the command. Trame creates a temporary profile for the first launch.
The second document goes to the running application without arguments. Trame removes the profile after the test.

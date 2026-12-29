# Open a terminal in a folder on macOS

Call `desktop.open_terminal(dir)` on a worker. On macOS, it sends the existing folder to the system copy of Terminal.
Terminal opens its shell in that folder. Trame passes a file URL, so spaces and shell metacharacters in the folder name stay literal.

The call returns false if the folder is invalid, macOS refuses the request, or the completion does not arrive within ten seconds.
It does not retry in another application. The time limit does not cancel a request already sent to macOS.

The `darwin_terminal_` tests in `src/desktop` use temporary folders and a synthetic NSWorkspace completion.
They verify the destination bundle, the literal folder URL, and failure handling without launching Terminal or opening a window.

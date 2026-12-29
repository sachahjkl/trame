# Open a terminal in a folder on macOS

Use the same `desktop.open_terminal` entry point as Linux and Windows. Keep directory checks and the open request on a worker.
Reject a missing directory, an ordinary file and an invalid path. Keep the existing restriction on opening from an elevated process.

Pass the folder as one local file URL to NSWorkspace. Address the system copy of Terminal directly so Finder, another app, or a copy in the current folder cannot receive the request.
Give Terminal the folder rather than shell text, arguments, or an AppleScript command. Terminal chooses its own shell and opens it in the requested folder.

Use the existing bounded NSWorkspace completion. A refusal or missing completion returns false without another launch attempt.
Tests inspect the folder URL, the application URL and the completion result through a substitute for the native open call.

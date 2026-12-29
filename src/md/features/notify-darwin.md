# Notifications on macOS

Cliché uses a resident window as the notification owner. The window can stay hidden while the recording worker runs.
Use UserNotifications for a packaged application. Check the existing authorization before each submission. Never request authorization.

Run bundle checks, category changes and submission on a serial dispatch queue. The interface queues an owned copy of each request.
Native completions never use a window pointer. Deliver refusal, acceptance and actions on the AppKit thread.
Look up the window by its existing lifetime identifier at delivery. A hidden window still has an identifier. A destroyed window does not.

Use a unique native identifier for each submission. Keep the public identifier on replacement, and ignore events for an older submission.
Translate the default action, button identifiers and reported dismissals. Keep the application's icon and the system's banner policy.
Use generated requests and responses in tests. No test calls the notification center.

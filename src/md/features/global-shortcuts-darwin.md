# Global shortcuts on Darwin

Papier receives a window event even while its window is hidden. Cliché feeds the same events to the shortcut service.
Both use the AppKit event loop. Keep the low-level window API and the service API on the thread that owns the window.

Use the system's exclusive hotkey registration for each combination. The handler receives only registered presses and releases.
It delivers one press until the combination is released. It needs no keyboard monitor or accessibility permission.

Reject enabled system shortcuts and keys that have no native mapping, including Print Screen. Let the system report conflicts.
Resolve printable keys through the current keyboard layout at registration. Control and Command are distinct in recorded combinations.
Cliché can register a temporary bare Escape during scrolling capture. Ordinary shortcut fields still require a modifier.

Give each native registration a token that is never reused in the process. A queued event from an old registration cannot reach its replacement.
Release registrations before destroying their window. While a field records, apply the service's hold request before the next event poll.

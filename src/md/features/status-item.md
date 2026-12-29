# macOS status items

Papier uses primary activation to toggle its history. Cliché uses it for the selected capture or recording action.
Keep primary activation separate from the menu. A secondary click or a Control-click opens the menu at the status item.
AppKit owns menu tracking. Trame keeps the actions in the tray queue and wakes the owner even when it is hidden.

The status item belongs to a native window, not to the Dock or to the window's visibility. A window can stay hidden
for its entire lifetime. Destroying it removes its status items and invalidates their action targets.

AppKit owns the displayed image. Keep the supplied colors, including Cliché's red recording indicator, at a menu-bar
size. A missing image selects the application icon. Reject invalid replacements and keep the current image.

Use the native menu for submenus, enabled states and selection marks. Shortcut descriptions do not bind keys.
The regular click path never opens the menu automatically. An explicit menu popup returns one selection to its caller.
The shortcut and notification backends are separate from the status item.

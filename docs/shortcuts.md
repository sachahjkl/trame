# shortcuts: global shortcuts

`#import "trame:shortcuts"`. Keys that reach a program wherever the keyboard is: a screenshot tool's Print Screen, a
launcher's. The program names its actions and the keys it would like for each; the system says which keys each action
got, and when one is pressed.

```formula
s := shortcuts.start({app_id = "cliche", window = anchor, wake = wake_loop, user = app})
defer shortcuts.stop(s)
shortcuts.bind(s, {
	{id = "region", description = "Capture a region", trigger = hk},   // hk: platform.hotkey_parse("Print")
})
// each turn of the program's loop
for e in platform.poll_events(anchor, false) { shortcuts.feed(s, e) }   // Windows and macOS: window events
for id in shortcuts.take(s) { run(id) }
st := shortcuts.status(s, "region")   // {.Bound, "Print"}
```

| Procedure | |
|---|---|
| `start(o) -> ^Service` | starts the system's side (Linux: a thread). `Service_Options`: `app_id` (the `.desktop` file's name), `window` (Windows and macOS), `wake(user)` (called from any thread when there is something to take). |
| `bind(s, list)` | the whole set of actions and their keys, replacing the one before. Each is `Waiting` until the system answers. |
| `take(s, allocator) -> []string` | the ids pressed since the last call. |
| `status(s, id, allocator) -> Status` | Call on the thread that calls `bind`. Read the latest reply without waiting. The system supplies the key names in `trigger`. |
| `backend(s)` | `.Portal`, `.Windows`, `.Darwin` or `.None`. |
| `can_configure(s)`, `configure(s)` | the system's own page of the program's shortcuts (the portal's version 2). |
| `feed(s, event) -> bool` | Windows and macOS: takes a `Hotkey` event for a shortcut of this service. |
| `hold(s, held)` | Windows and macOS apply the last request before the next poll reads keyboard messages. Stop the service before destroying its window. |
| `portal_trigger(hotkey) -> string` | the portal's format of a combination: `CTRL+SHIFT+a`, `LOGO+Print`. |
| `status_text(asked, status, allocator) -> string` | a settings page's words of the state, plainly: "Works in every program: Print.", "The system gave other keys: …", "Waiting for the system's answer…" (`""`: nothing to say). `asked`: the keys the program asked for. |
| `problem_text(asked, status, allocator) -> string` | what went wrong, for a red line: keys another program holds, refused, keys that do not parse, no shortcuts on this desktop (`""`: nothing). |
| `same_keys(a, b) -> bool` | the same combination in other words: `Ctrl+Shift+4` and `CTRL+SHIFT+4`. |
| `stop(s)` | |

`State`: `Waiting`, `Bound`, `No_Keys` (none asked, none given), `Taken` (an existing registration holds the keys),
`Refused` (the user or the system said no), `Unavailable` (no global shortcuts here).

## Linux

The desktop portal's `org.freedesktop.portal.GlobalShortcuts` (KDE, GNOME 48, Hyprland's portal, ShojiWM's desktop), on
a thread with its own session bus connection:

1. The program's app id is registered (`org.freedesktop.host.portal.Registry`, xdg-desktop-portal 1.19): a program out
   of a sandbox is otherwise known by no name, and the system cannot keep its keys.
2. At each `bind`: the session before is closed, a new one created (`CreateSession`), the set bound (`BindShortcuts`, each
   action's `description` and `preferred_trigger`), and the answer waited for: the system may ask the user first, and may
   give other keys than the ones asked.
3. `Activated` becomes an activation; `ShortcutsChanged` (the user changed the keys in the system's settings) new
   statuses.

The shortcuts work while the program runs: the session ends with its connection.

## Windows

`RegisterHotKey` on `Service_Options.window`, one id per action from 1, from the window's thread (`bind` and `hold` are called
there). A press comes as a `Hotkey` event of the window: `feed` turns it into an activation. Keys another program holds
are `Taken`.

## macOS

The window thread registers each combination with `RegisterEventHotKey`. A hidden window still receives its `Hotkey` events.
Pass them to `shortcuts.feed`, or read the registered ID directly if you use `platform.hotkey_register`.
Registration lasts until the program unregisters the combination or destroys its window.

The system sends events only for registered combinations. Registration does not need Accessibility or Input Monitoring access.
A conflicting registration gives `Taken`. A reserved system shortcut or a key with no mapping gives `Refused`.
The low-level `platform.hotkey_register` returns false in both cases.

`Ctrl` is physical Control, `Alt` is Option, and `Win` or `Super` is Command.
Use `platform.key_text(hotkey)` for registered shortcuts. On Mac, Control–Shift–2 displays as `⌃⇧2` and Command–Shift–2 as `⇧⌘2`.
Use `ui.chord_text` for application commands. Their Ctrl bindings display as Command on Mac.
Printable keys use the keyboard layout at registration. Rebind the shortcuts after a layout change.
Use a key other than Print Screen on macOS. The low-level API also accepts a temporary bare Escape, for scrolling capture.

## Print Screen

`platform.Key.Print` is Print Screen (X11 and Wayland keysym `Print`, Windows `VK_SNAPSHOT`: Windows sends only its
release, which the window gives as a press and a release). `platform.hotkey_complete` says what a shortcut may be: a key
with a modifier, or Print Screen alone; `ui.hotkey_field` and `hotkey_parse` follow it.

Tests: `./build/run_tests shortcuts` (the portal's triggers, Print Screen, complete combinations, a nil service).

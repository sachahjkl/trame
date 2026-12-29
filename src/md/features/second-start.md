# A second start: the launch message and the window's handler

A second start of a program hands what it was asked to the copy that runs (`trame:instance`). Seven programs wrote the same
steps: encode the launcher's activation token and the arguments, switch on PING and QUIT, post to the interface's thread,
raise the window with the token. The shared layer has two parts:

- `instance.Launch{token, args}` with `launch_encode` and `launch_decode`: the message's format.
- `host.instance_serve`: the handler on the instance's thread and the hand-over to the window's thread.

## The message

`Launch.args` is a list of words. The program decides what a word means:

- A program that opens files (classeur, feuille) gives absolute paths.
- A program that takes commands (cliche, papier) gives the command's words: `{"show"}`, `{"copy", "12"}`.
- A program with options (opencode native) gives its command line's options as written (`--session=…`), and reads them
  with its own option reader.
- A program that only comes to the front gives none.

So one format carries paths and commands. The program's own reader turns the words into its action. A word is never split
again: a path with a space or a newline stays one word.

The bytes: the mark `0x01`; the token as a 32-bit little-endian length and its bytes; the count of words; each word as
a length and its bytes. Decisions:

- **Lengths, not a separator.** A NUL never comes in a command line's word, but a path from another source (a drop, a
  file list) can hold any byte the system allows, and the encoder must not refuse a word. A length carries any byte.
- **A mark byte first.** `MESSAGE_PING` and `MESSAGE_QUIT` start with `0x02`. A message that does not start with
  `0x01` is no launch: `launch_decode` says so and the handler drops it.
- **The decode checks every length and the count.** A message cut short, even between two words, or with bytes after
  the last word is refused whole. Half a launch is never acted on. A count larger than the bytes can hold is refused
  before any allocation.
- **Allocation failure never creates a partial launch.** Check each size against the remaining envelope budget before adding it.
  The launch alone cannot exceed `ENVELOPE_MAX`. The transport also needs space for its identity and length.
  Return `nil` if encoding fails. An empty launch still has a header. An empty argument list needs no allocation.
- **No version field.** Before 1.0, a format change changes both sides in the same release. A launch from an older copy
  is refused, and the identity check of `acquire` already keeps another executable apart.

## The handler: host.instance_serve

`instance_serve(&service, h, owner, on_launch, on_quit)` serves the Owner on its own thread (`instance.serve_start`):

- **PING**: no work. The answer alone says that a copy runs.
- **QUIT**: `on_quit(h)` on the window's thread. nil: `platform.request_close(h.win)`, as the title bar's close.
- **A launch**: `on_launch(h, launch)` on the window's thread. If it returns true, the host raises `h.win` with the
  launch's token and settles a few frames (`host_settle`).
- **Anything else**: dropped.

Decisions:

- **The service is the caller's memory (`Instance_Service`), not a heap object.** A posted call points to it. The
  program keeps it beside its Host, so it lives as long as any call the State still holds. A heap object freed by the
  stop would be read by a call that runs after it.
- **Keep the wake path for hidden windows.** Papier drains posts without drawing a frame. A full ring must never
  hold the server during shutdown. Use the existing spill list for these notifications. A closed queue rejects them.
- **One delivery per post.** Decode messages on the server. It owns a linked queue and frees consumed entries on
  the next message or shutdown. The window advances a cursor after the callback returns. It never locks the queue.
  Each notification carries the service generation. Old notifications cannot consume launches after a restart.
  Launches and quit requests run in receipt order. A stop inside a callback takes effect before the next delivery.
- **on_launch says whether to raise.** cliche and papier take commands that open no window (a capture, a copy). The
  program decides; the host does the raise with the token, which every program wrote the same way.
- **The strings of a launch are valid only during on_launch.** The program copies what it keeps, as with any message
  of `trame:instance`.
- **The host knows nothing of the words.** No paths are made absolute here: the second start does that, in its own
  folder, before it encodes.

## Stopping an instance server

When an application saves a profile at exit, it must include every launch the server has acknowledged.
Closing first stops admission without releasing the profile lock. A handler already in progress finishes before closing completes.
The server interrupts a partial connection and removes its endpoint on the thread that started the Owner.
Closing completion publishes the handler's writes. The application can then drain its launch queue and save the profile.
Later launches can wait for the lock and take ownership after the final stop.

The closing request retains the server and does not run the stop hook. The server consumes the wake signal and waits for stop.
Stop can bypass or interrupt closing. Only stop releases the lock, runs the hook and consumes the server.

The interface requests a stop and continues its event loop. Shutdown does not submit a task or allocate a worker.
The server interrupts a partial connection, stops its Owner on the thread that started it, then calls the optional stop hook.
The hook can release queued launches after the final handler call. Completion publishes the hook's writes to the interface.
The Host and callback data stay live until completion. A handler or stop hook must not wait for the interface.

The caller supplies the completion flag because the server frees its allocation before it publishes completion.
The stop request wakes the server before it hands over this flag. The server waits for the handoff before closing the wake handle.
After publication, only the Formula runtime has work left: its self-cleaning thread releases its private resources.
The blocking stop uses the same handoff and waits on a worker.

## Subtle points

- Keep the service alive through State destruction. Finish the stop before `host_close` destroys the post queue.
- papier serves its instance in a watcher with no window. It takes the message format (`launch_encode`,
  `launch_decode`), not `instance_serve`.
- The test that breaks a separator format: a path that holds the separator, a newline and non-ASCII letters, sent and
  read back as one word.

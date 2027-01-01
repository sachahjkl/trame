# Crash sessions (`trame:crash`)

A program learns at its start that its last run ended badly: a crash wrote a report, or nothing did (a kill, the
out-of-memory killer, a power cut). The second case needs a trace that the run leaves while it runs and removes when it
ends: the session file.

## Decisions

- **Ownership lasts for the process.** The first installation owns the report folder even when no Trame handler runs.
  macOS keeps its native crash reporter. Trame records the interruption at the next start without guessing its cause.
- **Require evidence of death.** On Darwin, compare two known start times, including when the new process got the old PID.
  If the start time is unavailable, only `ESRCH` from the existence check proves absence. Keep uncertain markers.
  Publish the report before deleting its marker. If recovery fails, even a new owner of the same PID must leave the evidence intact.

- **One session file per process**: `session-<pid>.txt` in the report folder, its process id and its start. Two
  instances of a program run at the same time (two windows, a test instance beside the person's). One shared file was
  overwritten by the second instance, so a crash of the first went unreported, and a clean end of either removed the
  trace of the other while it still ran.
- **A start reads every session file.** A file whose process is gone, or whose process id now names another process
  (its start differs), gets an `unclean` report and is removed. The file of a process that still runs is left alone.
  A name that starts with `session` and ends with `.txt` is a session file, so the single file of an older version is
  read the same way.
- **An end removes only the marker it opened.** The handler knows its path from `install_once` and allocates no storage
  for it. If a previous run's marker blocked `begin_session`, the handler leaves that marker alone.
- **"Seen" is the start of the session that ended cleanly, not its end.** `last_report` gives the newest report newer
  than `clean-end.txt`. A session saw, at its start, every report written before it began (the crash bar shows it then).
  A report written while it ran is another instance's crash, and it saw nothing of it. So the clean end renames its own
  session file to `clean-end.txt`: the file keeps its time, the start. When that start is older than the time
  `clean-end.txt` has, the newer one stays (an instance that began earlier and ended later says nothing new).

## Crash report output

- **Keep the marker until the report file closes successfully.** Every write must accept all bytes, including `[end]`.
  If creation, writing or closing fails, keep the marker for recovery. A partial report can still contain useful frames.
- **Write only to a new report file.** A collision must not overwrite an existing report or open a pipe at that name.
  Leave stderr alone: it can be a full pipe, and changing its flags can affect the parent process.
- **Resolve Linux symbol names offline.** The handler records the module and offset of each frame. It does not call
  `dladdr`, which can wait for the loader lock. Keep writes bounded to one attempt per buffer and leave disk sync to the OS.

## Refused

- **A live preferences registry or a mutable text buffer as a source.** The handler can interrupt the saver or read
  while another thread saves. It cannot wait for the writer and must never read a mix of two saves.

- **A lock file per program** (one instance owns the session): a second instance would have no trace at all, and a
  stale lock after a crash is the same problem again.
- **The end's time in `clean-end.txt`**: it hid the crash report of an instance that crashed while another one ran and
  then ended cleanly.

## Subtle points

- A text snapshot has two fixed buffers. One producer invalidates the inactive buffer before copying into it, then
  publishes its generation. A handler can still read the previous buffer during that copy. If another save reuses
  the buffer selected by the handler, its generation changes and the handler returns zero. Atomic bytes and
  sequentially consistent operations keep that interrupted read defined.
- A source installed for the process points to storage that lives until process exit. The startup worker can publish
  initial text before handing publication to the writer. A failed export or save leaves the previous text in place.

- The session file records the compiler that built the process. An `unclean` report takes that value from the file,
  even after an update. A session file without compiler information leaves the field absent.
- Only `fsx` stamps are compared, never a clock read in the program and a file's time: the rename keeps the stamp the
  file system gave when the session began.
- The test of the design runs real child processes: one holds its session while another crashes, then ends cleanly;
  the next start still gives the crash.

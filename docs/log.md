# log: a program's log

`tlog :: #import "trame:log"`. Pure Formula, any target.

A program's log is a file of lines, written by a thread of its own: the thread that logs never waits on the disk. The log is a
`runtime.Logger`: the program sets it as `context.logger` once, and `std:log`'s procedures (`log.info`, `log.warnf`...) write
there.

```formula
#import "std:log"
tlog :: #import "trame:log"

logger := tlog.install({program = "myapp", echo = #config(DEBUG, false)})
context.logger = logger
log.infof("opened %s", path)
...
tlog.close(logger)    // at the end: writes what waits
```

## Install

`install(o: Install_Options, allocator) -> runtime.Logger` makes the log and starts its writer.
It returns an empty logger if it cannot allocate the log or start the writer.

| `Install_Options` | |
|---|---|
| `program` | the file's name: `<program>.log` |
| `dir` | "": `default_dir(program)`, that is `platform.user_dir(.State, program)/logs` |
| `level` | the lowest level written (the zero value: `.Debug`) |
| `options` | `.Short_File_Path`, `.Long_File_Path`, `.Line`, `.Procedure`: where each line was logged, at its end |
| `max_bytes` | the file is rotated before it passes this size (0: `MAX_BYTES_DEFAULT`, 1 MiB) |
| `keep` | the older files kept (0: `KEEP_DEFAULT`, 3) |
| `echo` | each line on standard error too (by the writer) |
| `tail_lines` | the lines `tail` gives at most (0: `TAIL_LINES_DEFAULT`, 100) |

A line is `2026-11-13T17:03:00.123Z INFO  text`: the UTC time, the level (`DEBUG`, `INFO`, `WARN`, `ERROR`, `FATAL`), the text.
A line end in the text starts a new line indented by four spaces: one entry stays together.

Before a line would make the file pass `max_bytes`, `<program>.log` becomes `<program>.log.1`, `.log.1` becomes `.log.2`, and so
on: `keep` older files stay. A file holds at least one line, however long. When the file cannot be opened, the lines go only
to the ring (and to standard error with `echo`).

## Writer and order

Each line is formatted on the thread that logs and put, under one lock, after the lines before it. The writer is one job of a
`tasks.Pool` of one thread ([tasks.md](tasks.md)): it takes every line that waits and appends them to the file. The file has the
lines in the order the threads logged them.

- `flush(logger)`: every line logged before the call is in the file when it returns.
- `close(logger)`: flushes, ends the writer and frees the log. Set another `context.logger` first.
- `path(logger) -> string`: the file ("": the system has no folder for it).

## The last lines

The log keeps its last lines in a ring of `TAIL_BYTES` (32 KiB). While the log is open, `tail(logger.data, buf)` copies up to
`tail_lines` whole lines, oldest first, and returns the byte count.

For a crash report, declare zeroed `Tail` storage that lives until process exit.
Use `tail_read` as the report source. Attach the open logger only after the crash installation succeeds.
Attachment transfers the recent text once. Later messages go directly to the attached tail.
`tail_attach` returns false for an empty logger, a missing tail, or storage already attached to a log.

```formula
// At module scope:
report_tail: tlog.Tail

// At startup, after opening the log:
if crash.install({program = "myapp", version = VERSION, log_tail = {tlog.tail_read, &report_tail}}) {
    _ = tlog.tail_attach(logger, &report_tail)
}
```

The source takes no lock, allocates nothing and does not retry. It includes lines that have yet to reach the file.
If a write interrupts the copy, the source discards overwritten bytes and any line they cut.
The tail stays readable after `close`. Do not reuse it for another log.

The `crash` package does not import `log`, and `log` does not import `crash`: each works alone, and the program joins them.

## Tests

`tests/log`: rotation in a temporary folder (the sizes, the files kept, the lines in order across them); lines from eight threads
at once (each whole, each thread's in order, none lost, the tail equal to the file's end); the tail from a small buffer (whole
lines only); a level below the lowest; a retained tail after close and refusal of a second log.
The package tests also check an interrupted reservation, an interrupted copy and a first line larger than the ring.

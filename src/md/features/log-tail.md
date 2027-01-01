# Crash log tail

A crash handler can interrupt the thread that formats and submits a line. That thread can hold the log lock.
It can also overwrite the oldest ring bytes before the new line is ready. The report must tolerate both states.

A log starts with its own ring. The one accepted crash installation can attach the log to a zeroed ring that
lives until process exit. Copy the retained text once under the log lock. Later lines write into that ring
directly. A refusal leaves the log and crash ring unchanged. Closing the log frees the log object without
invalidating the report's source. Never attach a second log to that ring.

The writer reserves its end position before touching any bytes and commits it after the whole line is ready.
Count every input byte in the positions, including any prefix that exceeds the capacity and was never stored.
The reader copies at most one ring from the committed end. After the copy it reads the reserved end. Any bytes
that this reservation could overwrite are no longer trustworthy. Discard that prefix and any line it cut.
Sequentially consistent atomic positions and bytes keep those reads ordered with publication. Read once:
an interrupted writer cannot make progress until the handler ends.

The test suspends a writer after part of a wrap and suspends a reader before it checks the reserved end.
A long first line, a destination that fits one line exactly, and an attached tail after closure have separate checks.

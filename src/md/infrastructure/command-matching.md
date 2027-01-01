# Command matching

The dispatch callback identifies the application's command catalogue. A command ID identifies one row within that catalogue.
Compare decoded literal values so that two spellings of the same ID cannot hide a duplicate.
If any ID is unknown or ambiguous, keep the original dispatch sites.

A toolbar click and its checked state must agree with the same row. Compare the local handler, predicate and view constant
by symbol. Require the predicate to receive the same application as the handler. Keep wrappers with guards, extra arguments
or other work. A different row can still qualify independently.

The Space rewrite needs a known command with a local handler. Its guard compares the loop row's ID with a string constant.
Only remove the extra read when the toolkit consumes Space and the guard has no other use.

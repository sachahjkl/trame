# Process actions on Darwin

The process inspector reads an identity with `PROC_PIDTBSDINFO`. It uses Unix seconds and microseconds from `proc_bsdinfo`.
The resulting Unix microsecond count fits the existing start-time field. The unit stays specific to Darwin.

An action needs a positive PID and a nonzero identity. Validate the identity immediately before the action.
This prevents group signals, the priority call's implicit current-process target, and actions on an identity already known to be stale.

Use `kill` for signals and `setpriority(PRIO_PROCESS, ...)` for nice values. Let the system check access to the query and the action.
The identity carries no ownership or permission information. A successful query does not imply permission to act.

The query and the action are separate. If the process exits and its PID is reused between them, the action can target the replacement.
Darwin has no PID handle accepted by these calls. A later check cannot undo an action, so this API does not claim to pin a process.

Mach affinity tags do not select a set of logical processors. Leave both affinity operations unsupported.

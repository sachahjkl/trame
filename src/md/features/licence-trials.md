# Offline trials

## Who grants access

Each program chooses the duration of a new trial at build time. The default is seven consecutive
24-hour days from the first unlicensed launch. Do not take this value from editable user preferences.
A verified licence takes priority. A program with a licence must finish its first licence check before
it can start an unlicensed trial. Removing a licence does not erase the trial.

Trame reports the time left and the reason a trial stopped. The program owns the consequences.
An instrument can stop playback. An editor must let the person save their work. A utility must finish
an installation already in progress. A closed shop must not leave the person with no way to continue.
No state of the trial counts as a licence. The distribution channel selects the authority.
Direct builds check signed licences. Store builds use only their own store for purchases and restoration.
Only a completed negative check can start a local trial. A pending check, an unavailable store or
an unverified proof cannot start one. Keep trial records separate from purchase and licence data.
On a refund, recheck access without resetting the original trial. Free features remain free.
An expired trial must preserve save, recovery, activation and exit, including a cancelled close.

## One clock per program and user

Use a stable program folder across updates, installations, windows and profiles. Separate development
runs from the installed program. Tests and pictures must not read or change the person's trial.
Keep the original grant with its first observation. A change to the default cannot reopen an expired
trial or shorten a term already promised. Older records without a duration have a known term only
when their program supplies it.

UTC counts time while the program is closed. While it runs, elapsed monotonic time sets a lower bound.
Do not add overlapping sessions together. Time zones and daylight saving do not affect the calculation.
Show a partial last day as one day. Expire at the boundary, including in an idle window.

Lock before sampling the clock or reading either private copy. Write each copy atomically.
A crash can leave one older copy. Keep the latest observation and the greatest elapsed time for
the same grant. Do not create a fresh grant from a read failure, conflicting starts, clock rollback
or damaged data. An offline checksum detects damage. It cannot prove a trial existed after all local
records disappear.

## Ownership

Disk access, including folder lookup, belongs to a worker. The interface reads a published snapshot.
A change of licence invalidates outstanding unlicensed results. A late reply cannot touch a destroyed
window. Publish changes to the visible day or access state even when there is no input. A scheduled
check must not keep an idle window drawing or occupy a worker while it waits.

## Licence page

Only a successful store reply with no registration and no queued file starts the clock.
Memory stores and programs without a trial identifier skip it. The page owns a separate
request so a slow trial never marks the licence store busy. Each store change retires the
request. A queued answer checks cancellation before it touches the page, even after removal
and a new unregistered reply. The worker schedules the next change of the displayed day
on the chores pool. This also covers a closed settings panel. Expiry and invalid records
stop the timer. Neither changes the program’s access or the availability of its commands.

Programs without a licence store use the same timer directly for About. The timer knows
only its window and trial configuration. The Licence page owns the decision to start it.
Both displays report the trial without restricting any command.
About uses the shared explanation so that an expiry message never suggests a free feature will stop.

The settings sidebar links the trial status to Licence. The folded sidebar puts that link in More.
Hide the link on Licence, where the full status already appears. A pending store operation, an
unreadable licence or a registered copy takes precedence over any previous timer result.
While sales are closed, keep registration accessible without a purchase prompt.

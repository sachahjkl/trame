# Retained window wake targets

A worker can already be signalling when its owner detaches. Retain the wake resource separately so a late signal
never needs to read a window or use a recycled handle.

Prepare the wake target with the native window. Acquiring a target during a frame only increments a reference.
Windows and Linux share one wake resource across the real windows of a thread. The thread can wait on any window.
Offscreen windows use private wake resources.

On Linux, the eventfd interrupts the thread's wait. It does not identify a window. A signal marks its target
pending before it writes to the eventfd. Any window can drain the shared counter once per poll. Only the target's
poll clears its pending bit and makes `take_wake` report the wake. A loop can check `events_waiting` for each
window before it sleeps. A wake left on an unpolled window does not keep its neighbors awake.

A retained target keeps the eventfd open. Closing a window disables new signals from its target. The last real
window detaches the eventfd from the thread, so a later window starts with a fresh eventfd. A signal already in
progress can finish without touching the old window or the new eventfd.

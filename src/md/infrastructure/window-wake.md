# Retained window wake targets

A worker can already be signalling when its owner detaches. Retain the wake resource separately so a late signal
never needs to read a window or use a recycled handle.

Prepare the wake target with the native window. Acquiring a target during a frame only increments a reference.
Linux retains the window's eventfd. Windows shares the event across a thread's native message pump.
Real windows on one thread share an event because the thread can wait on any of them. Each window keeps its own
pending bit. The last window disconnects the event from the thread even if a worker still retains it.
Offscreen windows use their own existing event.

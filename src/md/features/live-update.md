# Live updates and application looks

## Focus during a switch

A pointer click on an update action does not start a new editing task. Keep the current
keyboard target on pointer press so the snapshot includes its focus and selection.
The same button remains a Tab stop for keyboard users.

## Frame ownership

The old host requests a capture only for an explicit handoff. Its render thread polls
the submitted ticket without waiting. The transfer worker converts the raw rows and
writes one bounded RGBA image into the private rendezvous. A missing image must never
prevent recovery. The incoming worker validates dimensions and removes the file after
reading. Treat it as sensitive session state. The image is not part of the durable store.

A temporary host paint hook runs after the UI tree and before presentation. The incoming
tree stays live so new tokens appear through the reveal. A fixed image of the incoming
window freezes the generation. With partial redraw on software Vulkan, keep the live base
separate and apply the overlay to a fresh copy. Otherwise each frame can blend the old
overlay into the next one. Other backends redraw the whole view during composition.
Release the texture only after submitting the last draw. If capture fails or motion is
disabled, show the ordinary window directly.

For software Vulkan, a single overlay submission without image operations can use the acquired
swap image as its copy of the clean base. Only use matching formats and extents. Keep captures
on the private image: a swap image need not support transfer reads. Reserve the upload ring and
descriptors before touching the swap image. Either can flush a command buffer, but only the final
submission waits on the acquire semaphore. Start with a transfer, make it visible to attachment
reads and writes, then transition from the colour attachment to presentation. Never retain the
swap image as the base for the next frame.

Wayland can propose a temporary size before the incoming surface settles. A rejected
draw at that size does not consume the capture. Only a committed frame can start the
clock or end the reveal. Otherwise a successful transfer can lose its entire transition.

## Update authority

An installed file and a running application have different lifetimes. Keep the existing
signed updater and installation rules. A managed installation stays with its package manager.
Use a separate handoff for a running client. The old client keeps authority while the
candidate restores a versioned snapshot and connects to the same services. A spawned process
is not evidence of readiness. Commit only after restoration and a usable frame. A refusal,
timeout or failed candidate leaves the old client responsible. Keep all transport and
process work off the frame thread. Never transfer raw pointers or replay commands.

A normal restart closes the only working client before proving its successor. Loading a new
module into that process couples heaps and callbacks across releases. A second process can
fail independently. The application owns the meaning of its state and its readiness checks;
Trame owns the common protocol and transition primitives.

Keep the outgoing image visible until the incoming one is ready. Reveal it from the action
origin using the presentation clock. Do not copy the blank interval before the reveal in
the reference. Reduced motion can skip composition without skipping the handoff.
Reuse tween, swap and the renderer where they already express the effect.

Some drivers compile the application pipeline on its first draw, even when the shader already exists.
Use the first valid held frame to exercise the same shader and texture on a small transparent tile.
Do this once before commit, while the owner still accepts input. Do not start the clock, wait for
the GPU or add a frame solely to prepare the shader. Skip this work for reduced or disabled motion.

An application chooses geometry, typography, materials and movement. A theme supplies
colours. Explicit user preferences take precedence, including motion and contrast.
Resolve these choices when they change. Widgets must not branch on a product name.

A private rendezvous holds the snapshot and versioned protocol markers. The old process
starts the candidate and checks its exit status against a deadline. The candidate reports a
ready frame, then waits for permission to claim authority. The old process ends its instance
service only after readiness. It can reclaim it if the candidate fails before the final
authorization. A candidate cannot write shared state before this authorization.

The candidate receives a ticket name. Recovery reads the same name from a persisted path.
Both use the handoff module's check for the exact lowercase encoding produced by the parent.
Each caller still checks its own directory and authority. The parent can be gone during recovery.

An immutable snapshot can become stale while the candidate starts. Discarding input during that interval
loses edits. Replaying input in the candidate can send a command twice. Instead, the current owner handles
the action once and cancels the transfer. Serialize the final decision with input dispatch across all windows.
After that decision, only the outcome of the transfer can enable input in either process.

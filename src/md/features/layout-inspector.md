# Explain a widget's size

A narrow label can be a short request or a large request constrained by an ancestor.
The final rectangle alone cannot distinguish the two. Keep the requested size at the end of the
downward pass, before the parent distributes a deficit. Keep the last pass if scrollbars change the space.
For a floating percentage, the parent resolves the request after its own children have a size.

Look up a live widget by its existing key. Report its path toward the root, never scan unrelated subtrees.
Report the measured difference, not a guessed cause. Wrapping, percentage recalculation and shrinkage can
all change a size. Keep percentages dimensionless and use the same CSS pixels as the tree for lengths.

The source location comes from the same frame as the key. It is available for named boxes when warnings
are enabled. Reuse the DOM's colour conversion so both inspectors show the same style.

Name the parent that resolved a smaller size on each axis. A parent can itself have lost room.
Following those edges distinguishes the immediate constraint from an earlier reduction.

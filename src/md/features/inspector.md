# Inspector

An occurrence owns expansion and selection. Its object identity only answers whether an edge returns to an ancestor.
A global visited set hides valid aliases. A path of labels breaks on duplicate headers and translations.

The worker retains occurrences for one immutable source. It reads immediate children once, on first expansion.
It checks the final open state before descending. Closing a parent preserves the child's state without visiting it.
An explicit stack keeps deep input off the call stack.

The tree reports expansion changes instead of copying its open set each frame. One worker consumes the changes in order.
Only a complete indexed order reaches the view. A newer change prevents publication of the previous result.
The owner supplies display text and releases its source after the last read.

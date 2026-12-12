# Late custom drawing

A result can arrive while the rest of the tree draws. Read it once at the last point where it can change this
recording, without waiting. A final overlay covers later siblings and menus. A general callback after building
runs too early and has no paint state.

Reserve a batch boundary at the box. Keep the effective drawing state, not pointers into stacks that can grow.
Append the late primitives to the same recording. Merge only the batch ranges into paint order. Each batch
addresses its own instances, so glyph runs and retained storage keep their indices. A damage cut names a batch
and a position inside it. Only that batch uses the position. Move its batch index with the merge.

Close a picture's own requests before sealing it: replay must never call back into a previous frame.
A frame closes before automatic damage and upload. Host's base and native overlay each close independently.
Without requests there is no split, capture or merge.

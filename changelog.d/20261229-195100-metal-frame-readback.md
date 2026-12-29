type: Fixed

**Avoid stale Metal pixels.** A failed offscreen frame now returns no pixels. Earlier submitted captures and partial frames that reached Metal remain readable.

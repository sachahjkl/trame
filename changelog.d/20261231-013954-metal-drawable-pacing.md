type: Fixed

**Mac frames keep their pacing while a drawable is pending.** A frame uses its original slot when Metal supplies the drawable. Input and timers can still run while the frame waits.

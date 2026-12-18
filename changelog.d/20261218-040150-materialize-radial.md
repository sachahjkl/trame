type: Changed

**Materialize draws early frames faster on lavapipe.** The shader skips noise calculations where the reveal and its glow have not yet reached the outgoing image.

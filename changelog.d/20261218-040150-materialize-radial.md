type: Changed

**Materialize draws early frames faster on lavapipe.** The shader skips both noise calculations well ahead of the reveal. Nearer the reveal, it skips the second calculation when the first already determines the result.

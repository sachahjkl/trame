# Interface folder watch: intent

The file picker and file tree use the same bridge from native folder events to the interface thread.
An application can use the bridge for its own folder lists.
The [native watch](folder-watch.md) still owns event grouping and the first report after activation.

## Requests and reports

- The interface copies paths and publishes the latest request. A failed copy leaves the previous request in place.
  The waiting thread owns every native operation. It checks for a new request between native waits.
- A path keeps its identity while successive requests include it. Removing and adding the same path changes its
  identity, even if the worker has yet to take either request. In that case the worker first applies a set without
  that path so the native watch can activate it again and report it once.
- The worker keeps pending changes for paths whose identity stays the same. A queued report retains the identities
  it covers. The interface filters the report against its latest request before it calls the owner.
  This retains the activation report for paths that stay, and suppresses reports from an earlier activation.
- At most one change report is in flight. Reserve the reply before clearing pending changes. If report allocation fails,
  keep the changes for a later attempt. The reserved reply can spill when the State's post ring is full.
- Native waits can return a retained path during the removal pass, then return new activations in a later batch.
  A native callback after a batch is taken can report the same path again. The bridge merges changes while they are
  pending. Each later batch can mark the path dirty again, including while a previous report is in flight.
- Test report identity and queue admission with controlled native batches. Use real watches to check activation,
  reactivation and shutdown. A native report for one path does not prove that the interface has drained all changes.

## Ownership

- Reserve the failure reply before submitting the starter. Thread creation, native open and native waiting can fail
  after admission. The reservation stays with the worker until it exits. A failure produces one empty report, so
  the owner can stop and create a new watch.
- The starter, worker and queued report hold references as needed. Only the interface reads the callback and its
  owner data. Stop detaches the owner immediately. The worker closes the native watch after its wait returns.
- A closed State cannot deliver another report. The worker detects closure through the counted task link.
  The application still owns its watch reference and releases it with stop.

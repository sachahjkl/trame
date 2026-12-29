# Drop batches

An offscreen window accepts injected drops only while its target is enabled. Disabling it ends an active offer with
one leave event. No native registration is needed. A completed batch remains available to the consumer.

Each destination window gives an offer a new identifier at entry. Events and data carry that identifier.
The active offer owns the hover state and the native answer. An earlier drop must not change either.

A terminal event keeps its data until the program can read that event. A second offer can enter and drop in the same
native pump without replacing the first offer's data. The event queue still determines the order of delivery.

An application can move the data of a completed drop to a worker by its identifier. Move the data headers and the
allocator together. The transfer neither copies paths nor walks them. A leave is not a completed drop, but the
application can explicitly transfer its unused data for disposal on a worker.
The worker owns the moved data independently of the window. It frees the batch with its original allocator.
The transfer requires an allocator that can free on the worker and outlive the window.

Received file names are views into one byte allocation. The offer owns that allocation and its array of views from
collection onward. Each destination writes or decodes names directly into the allocation. It can count lengths first,
but it does not allocate individual names and then copy them into the final allocation.

Releasing an unclaimed offer, a leave or a batch after a worker refuses it frees at most two file allocations.
The release does not walk file names. Ordinary drag data still owns its file names individually.

The window cleans up unclaimed data when it retires the terminal event. It can keep the latest terminal data until the
next entry for callers that read outside event dispatch. Synchronous dispatch keeps the same latest data without a queue.

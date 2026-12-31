type: Fixed

**Responsive Mac windows during Metal saturation.** Trame keeps handling input and timers while a worker waits for the next drawable. Pending redraws and captures resume when a drawable is ready. Custom event loops can call `host.hosts_waited` after waiting to preserve frame timing for each window.

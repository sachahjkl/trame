type: Fixed

**Responsive window closure.** Closing a detached view no longer stops other windows from drawing while font work finishes. Applications can use the same split close for their own windows.
At the end of the frame loop, `host_close` accepts a shutdown bound and reports when the Host must be kept for a retry.

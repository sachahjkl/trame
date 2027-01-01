type: Fixed

**Desktop shutdown deadline**: Applications can now set one deadline for worker tasks and native window cleanup. A blocked window destructor can no longer leave the process running past this deadline.

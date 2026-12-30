type: Fixed

**Finder test isolation.** Each cold launch uses a private home, temporary directory and XDG directories.
An application that takes `--profile` keeps its own separate directory for both documents.

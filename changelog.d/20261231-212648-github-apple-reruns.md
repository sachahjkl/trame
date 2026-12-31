type: Fixed

**Apple Silicon GitHub Actions reruns**: Pass the compiler artifact ID from the build job to the setup action.
Release jobs select the disk image from the current attempt even when an older artifact has the same name.

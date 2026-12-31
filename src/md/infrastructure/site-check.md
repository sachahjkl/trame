# Checking the published site

The browser must see the same files that the project's publish command makes. The shared build and check commands
use one generator. The check runs that generator in a temporary directory, so an earlier build cannot hide a missing
feed or a missing image. A custom site supplies its full publish pipeline as the check generator, including its
own asset steps.

Check the download list before any project-specific browser checks. A project that uses the shared site command
does not need to register another callback for the same list. Restore the browser profile before passing control back.

The gallery check prefers the third screenshot to exercise scrolling past lazy images. A shorter gallery uses its
last screenshot. The expected arrow positions wrap at the ends of the actual gallery. Wait for each position before
sending the next key, and wait for focus and scrolling to return after closing the viewer.

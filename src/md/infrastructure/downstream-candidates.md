# Downstream candidates

A release tests every sibling in the checked release list. An explicit sibling lets a toolkit author test another consumer without changing that list.
Only a single directory name can select a sibling. The command removes the optional `@ci` suffix before it checks the name.

A candidate tests a proposed change in a disposable clone. It cannot replace a release check.
Only an explicit build-only check on Linux amd64 can use one.

The patch identifies the application, base commit, target and resulting tree. It cannot grant itself permission to change files.
Trame keeps the exact paths in `tests/downstream/<name>.scope`, one relative path per line in Git diff order.
The staged diff must modify every listed file once and preserve mode 100644.
The canonical diff and tree checks bind the reported bytes to the tested checkout.
The final checks detect changes to the checkout or to any selected revision during the run.

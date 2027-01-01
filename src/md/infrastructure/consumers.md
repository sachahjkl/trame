# Consumer selection

The CLI owns the validation rules. The checkout under test owns the list of projects to check.
Keep the release list separate from the suite list. Adding a checkout to the pin audit must not
silently cause its build tool to run during a release.

An explicit selection replaces the default. Never scan a parent directory for projects to execute.
A default list contains sibling names in execution order. Reject missing, empty or ambiguous lists
before running a consumer. A name cannot select a path outside the parent or double as an option.
The suite and coordination commands also accept explicit checkout paths.

Keep the CLI entry point responsible for dispatch. Each group declares its options and help once.
The groups share the same command type and preserve the order of the command list.

# Project creation

The local template carries application policy. The toolkit comes from one committed Git tree, never the working
directory. This excludes build outputs, local edits and the destination itself. Resolve HEAD once. Formula owns
the manifest, full commit and tree digest. Nix uses the same source and its compiler lock.
Use `vendor.vendor_add_local` for offline installation. A local checkout supplies the commit, not a second
implementation of archive extraction or file modes.

Validate all template files and pins before staging. Keep the staging directory beside the destination.
Only the final rename exposes the application. An error removes only the directory this invocation created.

The menu and palette dispatch the same stable command. Language changes replace labels, never command IDs.
Load settings before opening the window and save after closing it. The update provider supplies a version,
not executable code. A test can substitute a release without a network or publishing account.

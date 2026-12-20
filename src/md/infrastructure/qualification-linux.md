# Linux amd64 release qualification

The Formula project template links directly with the compiler on Linux amd64.
The platform and D-Bus modules name libc by its ELF SONAME, `libc.so.6`.
The external linker accepts unresolved object symbols, so an object-only build
cannot check these library names. Test the generated project as an executable too.

The same five staged files go through two gates. The ELF gate runs during construction, even when the build host cannot
execute the files. The smoke gate runs in the target Linux environment and checks what ELF metadata cannot prove:
whether the loader, shared libraries and the selected application paths work together.

Each distribution job extracts one archive before upload. The package check
requires exactly one known application and checks its shipped helpers. This
keeps individual jobs independent of the other applications and catches
stale files introduced during packaging.
The same ELF check covers the extracted file picker and the standalone designer.
These two programs ship independently of the five application smoke tests.

Debian's absolute symlinks must resolve inside the target tree. In particular,
GCC can otherwise link a host libgcc_s.so.1 on Ubuntu even when the same
build passes on NixOS.

The ELF gate reads GNU readelf output in the C locale. It requires the system interpreter and version requirements.
It reads imported versions rather than exported version definitions. Compare the numeric components, since `2.9`
precedes `2.28`. A private or unrecognized glibc version gives no evidence that the file runs on glibc 2.28.
The gate checks all five files before it starts any of them.

Wren starts its vault helper only on demand. A version check cannot detect a
newer libc requirement in that executable. Check the helper beside the resolved
browser, even when the staging directory contains a symbolic link. Require it
for distribution checks. A development build can run without the helper.

The smoke gate starts with an explicit environment and a private working directory. This prevents a caller's loader
overrides, desktop session and application state from making a smoke test pass or interfering with a running instance.
Only the Trame hello example receives an X11 display, from Xvfb. The process group bounds the smoke test and includes
the virtual display server. The command uses the loader and graphics stack of the environment that runs it.

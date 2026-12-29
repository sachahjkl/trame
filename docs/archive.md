# archive: what a zip or a tar holds

`#import "trame:archive"`. It reads zips and tars and writes zips; pure Formula (the toolkit's `flate` for the
compressed parts), any target. A file manager shows an archive as a folder with it; a program takes one file out of a
download with it.

```formula
idx, err := archive.open("/home/me/photos.zip")      // .zip, .tar, .tar.gz, .tgz (by the name: kind_of)
if err != .None { ... }
defer archive.index_destroy(&idx)

list: [dynamic]archive.Entry
archive.children(&idx, "2024/june", &list)            // right under a folder of it ("": its top)
data, rerr := archive.read(&idx, "2024/june/a.jpg", limit = 64 << 20)
xerr := archive.extract(&idx, "2024/june/a.jpg", "/tmp/a.jpg")
```

| | |
|---|---|
| `open(path)` | the index: every `Entry` (`name`, `dir`, `size`, `packed`, `mtime` in nanoseconds since 1970 UTC) |
| `children(idx, dir, out)` | the entries right under `dir`; a folder the archive names only through its files is made up once |
| `find(idx, name)` | the entry of that name, or nil |
| `read(idx, name, limit)` | a file of it, whole; `Too_Large` past `limit` |
| `extract(idx, name, out)` | a file of it written to `out`, its folders made; a name with `..` or a drive is refused (`Unsafe_Name`) |

Names inside are `/`-separated, without a leading or a trailing `/` (a `\` of a zip made on Windows becomes `/`). An entry
whose name has a `.` or `..` part, or a drive (`C:`), is left out of the index: a malicious archive lists nothing that a
copy out of it could follow out of its folder. `find` is one look (`Index.by_name`).

## How it reads

- **zip**: from its end: the end of central directory record (within a comment's 64 KiB), then the central directory,
  ZIP64's record and extra fields when a size, an offset or the count does not fit 32 bits.
  A file is read at its local header: stored, or deflate (`flate`, `.Raw`); an encrypted one, or another
  method, is `Unsupported`. A zip's dates are its DOS times, taken as UTC.
- **tar**: header by header (ustar's prefix, GNU's long names, pax's `path`), its checksum checked; a gzipped one is
  inflated on the way, 256 KiB at a time, its data skipped. Each `open` and each `read` of a gzipped tar goes through it
  from its start (a gzip stream cannot be entered elsewhere).

## Checking a ZIP archive

1. On a worker, call `archive.open_as(path, .Zip, strict = true)`.
2. If the index opens, call `archive.read` for each file. Skip directories. Set a limit for each file.
3. Free each result before reading the next file. Destroy the index when done.

Strict indexing checks the central directory counts, local headers and data bounds.
It returns `Unsafe_Name` for unsafe or absolute paths and `Bad_Data` for duplicate paths.
An explicit directory and its children are valid. A file and a directory at the same path are not.

Opening the index alone does not check every file's contents. Each ZIP read checks the uncompressed
size and CRC-32 against the central directory, even outside strict mode. This includes empty files
and entries with a data descriptor. `Entry.crc32` holds the expected CRC-32.
On a mismatch, the reader returns `nil, .Bad_Data`. Extraction checks the data before writing it.

## Writing a zip, alone or after a program

The package also writes zips, file by file. The writer can start after the bytes of another file, an executable: the
offsets it records are the file's own, so the whole file opens as a zip, and a program reads the files it carries.
A self-installing bundle ships many programs as one download that way (atelier's).

```formula
w: archive.Zip_Writer
archive.zip_begin(&w, "build/bundle", after = "build/host")    // the host's bytes first ("": a zip alone)
archive.zip_add(&w, "papier/papier", data, mode = 0o755)
archive.zip_add(&w, "papier/logo.png", png, compression = .Store)
if err := archive.zip_end(&w); err != .None { ... }            // the first error of the whole writing

// in the program that carries it
idx, err := archive.open_as(process.executable_path(), .Zip)  // open_as: whatever the file's name
```

| | |
|---|---|
| `zip_begin(w, path, after)` | makes or empties `path`; `after`: a file copied first, as it is |
| `zip_begin_file(w, file)` | borrows a writable, seekable, empty `os.File` at offset zero; returns `.Unreadable` for a nonempty file or a different offset |
| `zip_add(w, name, data, mode, compression)` | adds a file. `mode` sets its Unix permissions (default: `0o644`). `compression` selects a `Zip_Compression` policy. |
| `zip_add_directory(w, name)` | preserves an empty directory. Pass the name with or without a final slash. The entry uses Unix mode 0755 and the DOS directory bit. |
| `zip_check_rewrite(idx)` | checks whether a strict ZIP32 archive can be rewritten without losing bytes outside its member records |
| `zip_copy(w, idx, entry)` | copies one ZIP32 member from a strict index without recompressing it |
| `zip_end(w, comment)` | writes the central directory and the optional raw archive comment, closes only files opened by `zip_begin` and returns the first error |
| `open_as(path, kind)` | `open` without the name's guess |

After `zip_begin_file` succeeds, give the writer exclusive use of the file until `zip_end` returns.
The caller keeps responsibility for synchronization and closure, including on error.

`Zip_Compression` selects the policy for one file:

- `.Auto` (default) tries normal Deflate on non-empty files. It uses method 8 only if Deflate makes the file smaller.
  Otherwise it stores the original bytes with method 0.
- `.Store` writes method 0 without calling Deflate. Use it for files that are already compressed.
- `.Fast`, `.Normal` and `.Maximum` select the [Deflate search level](flate.md#whole-buffers).
  They use method 8 for non-empty files, even if the compressed data is larger.

All policies store empty files with method 0.

An error stops the writing: every later call does nothing and `zip_end` returns it. A name that would leave its folder
is `Unsafe_Name`. Sizes and offsets stay under 4 GiB (no ZIP64 is written): past that, `Too_Large`. Names are written
as UTF-8 (bit 11).

### Copying unchanged ZIP members

On a worker, open the source with `archive.open_as(source, .Zip, strict = true)`.
If you plan to rewrite it, call `archive.zip_check_rewrite(&idx)` once before writing, even if you replace every
member. This check also rejects executable prefixes, gaps and overlaps. It accepts a central directory whose
order differs from the physical record order. It leaves the archive comment available in `idx.zip_comment`.

To keep a member, pass its unmodified entry from the same index to `archive.zip_copy(&w, &idx, entry)`.
Copy examines only that member and can read it from a ZIP after an executable.

Copy supports stored and Deflate members of a ZIP32 archive, including explicit directories. It rejects ZIP64,
encryption, data descriptors, unsupported flags, and inconsistent or incomplete headers. It preserves the local
record, the compressed bytes, and the central record, except for the offset of the local header.
This keeps the member's dates, attributes, extra fields, and comment.

Call `archive.zip_end(&w, comment = idx.zip_comment)` to preserve the archive comment.
`idx.zip_comment` contains raw bytes and belongs to the index's arena.

Write to a separate temporary file. Copy does not decode payloads or check their CRCs. After `zip_end` succeeds,
open the temporary file in strict mode and verify each file with a bounded `archive.read` before replacing the
original atomically. Discard the temporary file if any step fails.

`zip_check_rewrite` checks structure only. If the operation requires the original payloads to be valid,
verify their CRCs with bounded reads, including any files you plan to replace.
Keep the source file unchanged and ensure it is still the file you intend to replace.
The archive functions reopen the path and check records. They do not lock the file or guarantee its identity
across calls.

Errors: `Unreadable`, `Not_An_Archive`, `Bad_Data`, `Unsupported`, `Not_Found`, `Too_Large`, `Unsafe_Name`.
`tests/archive` builds its zips and tars byte by byte.

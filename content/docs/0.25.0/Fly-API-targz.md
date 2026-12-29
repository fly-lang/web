+++
aliases = ["/docs/fly-api-targz/"]
title = "fly.targz"
description = "The module fly.targz of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 128

[extra]
api = true
+++

# fly.targz

Gzip decompression (DEFLATE) and the ustar archive format.

```fly
import fly.os.io
import fly.targz
import fly.targz.TarGzError

void main() {
    handle {
        targz.extractTarGz("pkg.tar.gz", "deps/pkg")
    }
    if error {
        if error.code == TarGzError.UNSAFE_PATH {
            io.printErrLn("the archive writes outside deps/pkg: refused")
        }
        fail error
    }
}
```

It is written in Fly alone, with no external tool and no difference between the systems. It
does not compress: it only reads archives.

A stream or an archive that cannot be read fails with a constant of `TarGzError`. A stream
whose content is empty gives `""`, which is not a failure.

**Size limit.** DEFLATE expands up to about 1032:1, so a 1 MB "zip bomb" asks for 1 GB.
`inflate`, `gunzip` and `extractTarGz` stop at **256 MiB** of output with
`TarGzError.TOO_LARGE`; `inflateMax`, `gunzipMax` and `extractTarGzMax` take another limit, up
to `2147483647` bytes. No expansion ratio is checked: the size limit is what bounds memory.

### `TarGzError`

```fly
public enum TarGzError
```

Why a stream or an archive could not be read, or unpacked.

- `TRUNCATED = 1`: the input ends before its content does
- `NOT_GZIP = 2`: not a gzip stream
- `UNSUPPORTED = 3`: a gzip compression method or flag that is not supported
- `BAD_BLOCK = 4`: an invalid DEFLATE block type
- `BAD_CODE = 5`: an invalid Huffman code
- `BAD_DISTANCE = 6`: a back-reference before the start of the output
- `BAD_CHECKSUM = 7`: the content does not match its CRC-32: it is corrupt
- `BAD_SIZE = 8`: the content does not have the size the trailer declares
- `BAD_HEADER = 9`: a tar header that is damaged, or not a tar header
- `NOT_WRITTEN = 10`: an entry that could not be written to disk
- `UNSAFE_PATH = 11`: an entry whose path leaves the destination directory (see `safeName`)
- `BAD_LENGTH = 12`: a stored block whose two lengths disagree
- `TOO_LARGE = 13`: more output than the limit: 256 MiB, or the `maxBytes` of the `Max` functions

### `inflate`

```fly
public string inflate(const string data)
```

Decompresses a raw DEFLATE stream, with no gzip or zlib wrapper, to at most 256 MiB of output.

It fails with the `TarGzError` that names the damage: `TRUNCATED` (for `""` too), `BAD_BLOCK`,
`BAD_CODE`, `BAD_DISTANCE`, `BAD_LENGTH`; and with `TOO_LARGE` past the limit. Bytes after the
end of the stream are ignored.

### `inflateMax`

```fly
public string inflateMax(const string data, const int maxBytes)
```

`inflate` with another limit: `maxBytes` bytes of output at most.

### `isGzip`

```fly
public bool isGzip(const string data)
```

`true` when the data starts with the gzip magic (`0x1F 0x8B`) and names DEFLATE as its method.
It reads three bytes: cheap enough to choose how to read a file.

### `gunzip`

```fly
public string gunzip(const string data)
```

Decompresses a complete gzip member, to at most 256 MiB of output, and **verifies** it: the
CRC-32 catches corruption in transit, and the size in the trailer catches truncation. `""` is
an empty file. Data made of several members one after the other is not supported.

It fails with `TarGzError.TRUNCATED` for less than 18 bytes, whatever they are, `NOT_GZIP` when
the data is not a gzip stream, `UNSUPPORTED` for a method or a flag that is not supported,
`BAD_CHECKSUM` or `BAD_SIZE` when the content does not match its trailer, `TOO_LARGE` past the
limit (at once when the trailer declares more), and as `inflate` for a damaged stream.

### `gunzipMax`

```fly
public string gunzipMax(const string data, const int maxBytes)
```

`gunzip` with another limit: `maxBytes` bytes of output at most.

### `TarReader`

```fly
public class TarReader
```

The entries of an archive held in memory, one at a time: `next` moves to an entry, the other
methods tell about the one it is at, and do not fail.

```fly
import fly.os.fs
import fly.os.io
import fly.targz
import fly.targz.TarReader

void main() {
    TarReader t = new TarReader(targz.gunzip(fs.readBytes("pkg.tar.gz")))
    while t.next() {
        io.printLn(t.name())
    }
    delete t
}
```

#### `new TarReader`

```fly
public TarReader(const string archive)
```

Reads an uncompressed archive, before its first entry. One too short to hold even one header
(512 bytes) fails with `TarGzError.TRUNCATED`.

#### `TarReader.next`

```fly
public bool next()
```

Moves to the next entry; `false` at the end of the archive. GNU long names and pax extension
records are read here and not reported: a caller only sees real entries. A GNU long name
becomes the `name` of its entry; what a pax record says is not applied.

A damaged archive fails with `TarGzError.BAD_HEADER`, and is then at its end: a header that
fails its checksum, or one that claims more data than the archive holds.

#### `TarReader.name`

```fly
public string name()
```

The path of the current entry, `""` before the first `next`.

#### `TarReader.size`

```fly
public long size()
```

The size of the current entry in bytes.

#### `TarReader.type`

```fly
public int type()
```

The raw typeflag of the current entry: 48 (`'0'`) or 0 for a regular file, 53 (`'5'`) for a
directory, 50 (`'2'`) for a symbolic link. `isFile` and `isDir` spare the caller the ASCII
codes.

#### `TarReader.isFile`

```fly
public bool isFile()
```

`true` when the current entry is a regular file.

#### `TarReader.isDir`

```fly
public bool isDir()
```

`true` when the current entry is a directory.

#### `TarReader.data`

```fly
public string data()
```

The contents of the current entry.

### `safeName`

```fly
public bool safeName(const string name)
```

`false` for an entry path that would write outside the destination: an absolute path, a Windows
path with a drive, or one with a `..` segment; and for an empty one. `/` and `\` both separate.

Archives come off the network: without this check a hostile, or merely careless, one can drop a
file anywhere the program can write. `extractTar` and the others make it; a program that writes
the entries of a `TarReader` itself calls it.

### `extractTar`

```fly
public void extractTar(const string data, const string destDir)
```

Unpacks an uncompressed archive held in memory under `destDir`, which is created, with the
parent directories of each entry. A file that is already there is replaced.

Only regular files and directories are written: links and other entries are passed over. The
permissions in the archive are not applied: files are `0644`, directories `0755`.

It returns nothing and fails at the first problem; the entries before it stay on disk.

- `TarGzError.UNSAFE_PATH`: an entry whose path leaves `destDir` (see `safeName`).
- An entry or a directory that cannot be written fails with the `FsError` of the write
  (`ACCESS_DENIED`, `DISK_FULL`…), or with `TarGzError.NOT_WRITTEN` when the write reported
  nothing and the file is not there.
- `TarGzError.TRUNCATED`, `BAD_HEADER`: the archive is too short or damaged.

### `extractTarGz`

```fly
public void extractTarGz(const string archivePath, const string destDir)
```

Reads a `.tar.gz` from disk, verifies it and unpacks it under `destDir` as `extractTar` does.
The uncompressed archive may be 256 MiB at most.

It also fails as `gunzip` does (`NOT_GZIP`, `BAD_CHECKSUM`, `TOO_LARGE`…), with nothing
extracted, and with `FsError.NOT_FOUND` when `archivePath` does not exist.

### `extractTarGzMax`

```fly
public void extractTarGzMax(const string archivePath, const string destDir, const int maxBytes)
```

`extractTarGz` with another limit: an uncompressed archive of `maxBytes` bytes at most.

+++
aliases = ["/docs/fly-api-os-fs/"]
title = "fly.os.fs"
description = "The module fly.os.fs of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 119

[extra]
api = true
+++

# fly.os.fs

Files and directories.

```fly
import fly.os.fs
import fly.os.fs.FsError

fs.dirCreateAll("out", 493)                     // 493 is 0755
fs.writeStr("out/report.txt", "done\n", 420)    // 420 is 0644
string text = ""
handle {
    text = fs.readStr("conf")
}
if error {
    if error.code == FsError.NOT_FOUND {
        text = "defaults"
    } else {
        fail error
    }
}
```

**Failures.** An operation that cannot do its work fails with an `FsError`, the same on every
system: a missing file is `NOT_FOUND` on Windows, Linux and macOS. The message names the
operation, the path and the system's own code: `cannot write 'out/report.txt' (os error 3)`.
Each function names the constants a caller usually tells apart; any operation on a path can
also fail with `ACCESS_DENIED`, with `NOT_A_DIRECTORY` when a part of the path is a file, and
with `OTHER`. The questions `exists`, `isFile` and `isDir` answer a `bool` and never fail.

**Text and bytes.** On Windows `read`, `readStr`, `write`, `writeStr`, `append` and
`appendStr` work in the text mode of the system: a read turns `\r\n` into `\n` and stops at a
`0x1A` byte, a write turns every `\n` into `\r\n`. For source text that is harmless; a
tarball, an image or any other exact payload is damaged with no failure. `readBytes`,
`writeBytes`, `copy` and a `File` move the bytes as they are. Linux and macOS never convert
anything.

**Permissions.** `perm` and `mode` are the bits of Unix: 420 is `0644`, 493 is `0755`. They
count when the file or the directory is created, less the umask of the process; one that
exists keeps its own. On Windows only the owner's write bit (128) of a file counts: without it
the file is read-only.

**Paths** are written with `/` on every system; Windows takes `\` too, and paths longer than
260 characters.

### `FsError`

```fly
public enum FsError
```

Why an operation on a file or a directory could not be done. `fly.os.io` fails with it too.

- `NOT_FOUND = 1`: no file or directory with that name, or one of its directories is missing
- `ACCESS_DENIED = 2`: the system does not allow it: permissions, a read-only file, a file in use
- `ALREADY_EXISTS = 3`: the name is already taken
- `NOT_A_DIRECTORY = 4`: a file where a directory is needed
- `IS_A_DIRECTORY = 5`: a directory where a file is needed
- `NOT_EMPTY = 6`: a directory that still has entries
- `DISK_FULL = 7`: no room left on the device
- `OTHER = 8`: any other reason: the message has the system's code

### `File`

```fly
public class File
```

An open file, from `open`, `create`, `openOpts` or `tempFile`. **`delete` closes it.**

Its bytes are read and written as they are, with no conversion of line endings on any system.
`io.fileReader` and `io.fileWriter` make a `Reader` or a `Writer` of it, for the functions of
`fly.os.io`:

```fly
import fly.os.fs
import fly.os.fs.File
import fly.os.io
import fly.os.io.Reader

File f = fs.open("notes.txt")
Reader r = io.fileReader(f)
bool more = false
string line = ""
more, line = io.readLine(r)
delete r
delete f
```

A failure of a method is an `FsError` whose message names the file:
`cannot read 'data.bin' (os error 5)`.

#### `File.read`

```fly
public long read(Buf buf, const ulong n)
```

Read up to `n` bytes into `buf`, from where the file is. Returns how many, and puts the
number in `buf.size`; 0 is the end of the file. Fewer than `n` are normal. `buf.ptr` must
have room for `n` bytes: `buf.cap` is not looked at.

#### `File.write`

```fly
public long write(Buf buf, const ulong n)
```

Write the first `n` bytes of `buf`, all of them, where the file is. Returns `n`. Fails with
`FsError.DISK_FULL` when there is no room left.

#### `File.seekTo`

```fly
public long seekTo(const long offset, const int whence)
```

Move to `offset` from the start (`whence` 0), from where the file is (1) or from its end
(2). Returns the new position from the start. Fails when the system cannot move there: a
pipe, an offset before the start.

#### `File.seekPos`

```fly
public long seekPos()
```

The position in the file, from its start.

#### `File.sync`

```fly
public void sync()
```

Wait until what was written is on the disk. On Windows it does nothing.

### `Stat`

```fly
public struct Stat
```

What the system knows of a file or a directory, from `stat`, `lstat` or `dirRead`.

On Windows `mode` is made up from the kind alone: 33188 (`0100644`) for a file, 16877
(`040755`) for a directory, 41453 (`0120755`) for a link. It does not show what `chmod` did.

- `ulong size`: the size in bytes; of a directory, what the system gives
- `ulong mtime_sec`: last change: whole seconds since 1970, 0 when the system does not give it
- `ulong mtime_nsec`: last change: the nanoseconds after `mtime_sec`
- `uint mode`: the mode of Unix: permissions and kind of file
- `int is_file`: 1 for a regular file, else 0
- `int is_dir`: 1 for a directory, else 0
- `int is_symlink`: 1 for a symbolic link, else 0; always 0 from `stat`, which follows it

### `DirEntry`

```fly
public struct DirEntry
```

An entry of a directory, as `dirRead` lists it.

- `string name`: the name alone, without the directory
- `Stat stat`: what `lstat` gives for it: of a symbolic link, the link itself

### `open`

```fly
public File open(const string path)
```

Open `path` for reading; the caller deletes the `File`. Fails with `FsError.NOT_FOUND` when
there is no such file, with `ACCESS_DENIED` when the system does not allow it. A directory
fails with `IS_A_DIRECTORY`: here on Windows, at the first `read` on Linux and macOS.

### `create`

```fly
public File create(const string path)
```

Open `path` for writing: the file is created, with the permissions `0644`, or emptied when it
exists. The caller deletes the `File`. Fails with `FsError.NOT_FOUND` when a directory of the
path is missing, with `ACCESS_DENIED` when the file cannot be written, with `IS_A_DIRECTORY`
when `path` is a directory.

### `openOpts`

```fly
public File openOpts(const string path, const int flags, const int perm)
```

Open `path` with the flags and the permissions of `open(2)`; the caller deletes the `File`.
The flags are the numbers of Linux on every system, added together:

| Flag | Number | |
|---|---|---|
| `O_RDONLY`, `O_WRONLY`, `O_RDWR` | 0, 1, 2 | read, write, or both |
| `O_CREAT` | 64 | create the file when it is missing, with the permissions `perm` |
| `O_EXCL` | 128 | with `O_CREAT`: fail when the name is taken |
| `O_TRUNC` | 512 | empty the file |
| `O_APPEND` | 1024 | every write goes to the end |

Windows and macOS know these flags only. Fails as `open` and `create` do, and with
`FsError.ALREADY_EXISTS` when `O_EXCL` finds the name taken.

```fly
import fly.os.fs
import fly.os.fs.File

File f = fs.openOpts("data.bin", 2 + 64, 420)   // read and write, created when missing
delete f
```

### `read`

```fly
public fly.os.io.Buf read(const string path)
```

The whole file at `path` in a new `Buf`, which the caller frees with `io.bufFree`. An empty
file gives a `Buf` of size 0. Fails with `FsError.NOT_FOUND` when the file is missing, with
`ACCESS_DENIED` when it cannot be read, with `IS_A_DIRECTORY` for a directory. On Windows it
reads in text mode (see the top of the page): `readBytes` gives the exact bytes.

### `write`

```fly
public void write(const string path, const fly.os.io.Buf data, const int perm)
```

Write the bytes of `data` to `path`: the file is created with the permissions `perm`, or
emptied first when it exists. Every byte is written, or the call fails: with
`FsError.NOT_FOUND` when a directory of the path is missing, with `ACCESS_DENIED` when the
file cannot be written, with `IS_A_DIRECTORY` for a directory, with `DISK_FULL` when there is
no room left. On Windows it writes in text mode: `writeBytes` writes the exact bytes.

### `append`

```fly
public void append(const string path, const fly.os.io.Buf data, const int perm)
```

Write the bytes of `data` at the end of `path`, which is created with the permissions `perm`
when it is missing. Fails as `write` does, and on Windows is in text mode like it.

### `stat`

```fly
public Stat stat(const string path)
```

What the system knows of `path`; a symbolic link is followed. Fails with `FsError.NOT_FOUND`
when `path` does not exist: to ask whether it does, use `exists`, `isFile` or `isDir`.

### `lstat`

```fly
public Stat lstat(const string path)
```

Like `stat`, but a symbolic link is not followed: the answer is about the link itself. On
Windows a junction counts as a link. A `path` that ends with `/` names a directory: that of
the link, when it is one, and a file fails with `FsError.NOT_A_DIRECTORY`.

### `size`

```fly
public ulong size(const string path)
```

The size in bytes of the file at `path`; a symbolic link is followed. Fails with
`FsError.NOT_FOUND` when the file does not exist.

### `exists`

```fly
public bool exists(const string path)
```

Whether `path` exists, whatever it is. It never fails. A symbolic link is followed on Linux
and macOS, so one that leads nowhere is `false`; on Windows it is `true`.

### `truncate`

```fly
public void truncate(const string path, const long size)
```

Make the file at `path` exactly `size` bytes long: what is past them is cut, and a shorter
file grows with null bytes. Fails with `FsError.NOT_FOUND` when the file is missing, with
`ACCESS_DENIED` when it cannot be written.

### `chmod`

```fly
public void chmod(const string path, const int mode)
```

Give the file or the directory at `path` the permissions `mode` (420 is `0644`, 493 is
`0755`). On Windows only the owner's write bit (128) counts: without it the file becomes
read-only. Fails with `FsError.NOT_FOUND` when `path` does not exist, with `ACCESS_DENIED`
when the system does not allow the change.

### `del`

```fly
public void del(const string path)
```

Remove the file at `path`; of a symbolic link, the link. A read-only file is removed on every
system. Fails with `FsError.NOT_FOUND` when the file is missing, with `IS_A_DIRECTORY` when
`path` is a directory (`dirDelete` removes one), with `ACCESS_DENIED` when the system does
not allow it.

```fly
import fly.os.fs

if fs.exists("build.lock") {
    fs.del("build.lock")
}
```

### `copy`

```fly
public void copy(const string src, const string dst)
```

Copy the bytes of the file `src` to `dst`, as they are. `dst` is created with the permissions
`0644`, or emptied first when it exists; those of `src` are not copied. The whole file is read
into memory. Fails with `FsError.NOT_FOUND` when `src`, or a directory of `dst`, is missing,
and as `write` does for `dst`.

### `move`

```fly
public void move(const string src, const string dst)
```

Give the file or the directory `src` the name `dst`. A file that is at `dst` is replaced.
Fails with `FsError.NOT_FOUND` when `src`, or a directory of `dst`, is missing, with
`ACCESS_DENIED` when the system does not allow it, with `OTHER` when `dst` is on another
volume: `copy` and `del` do that. The message names `src`.

### `rename`

```fly
public void rename(const string src, const string dst)
```

The same as `move`.

### `dirCreate`

```fly
public void dirCreate(const string path, const int perm)
```

Create the directory `path`, with the permissions `perm`; Windows does not use them. Fails
with `FsError.ALREADY_EXISTS` when the name is taken, with `NOT_FOUND` when its parent is
missing. `dirCreateAll` accepts the first and creates the second.

```fly
import fly.os.fs
import fly.os.fs.FsError

handle {
    fs.dirCreate("out", 493)
}
if error {
    if error.code != FsError.ALREADY_EXISTS {
        fail error
    }
}
```

### `dirCreateAll`

```fly
public void dirCreateAll(const string path, const int perm)
```

Create the directory `path` and every parent that is missing, with the permissions `perm`. A
directory that exists is accepted, and so is an empty `path`, which does nothing. Fails when
`path` is not a directory at the end: with `FsError.NOT_A_DIRECTORY` or `ALREADY_EXISTS` when
a file has one of the names, with `ACCESS_DENIED` when a directory cannot be created.

On Windows `\` separates the parents as `/` does. On Linux and macOS it is a character of a
name, so `a\b` is one directory.

### `dirDelete`

```fly
public void dirDelete(const string path)
```

Remove the empty directory `path`. Fails with `FsError.NOT_EMPTY` when it still has entries,
with `NOT_FOUND` when it is missing, with `NOT_A_DIRECTORY` when it is a file.

### `dirDeleteAll`

```fly
public void dirDeleteAll(const string path)
```

Remove the directory `path` with everything in it. A path that does not exist is accepted:
there is nothing to remove. Fails at the first entry that cannot be removed, usually with
`FsError.ACCESS_DENIED`; what was removed before it stays removed. A file fails with
`NOT_A_DIRECTORY`.

**Links are never followed**: a symbolic link, or a junction of Windows, is removed and what it
leads to stays as it is. So it is for the links in the directory, and for `path` itself when it
is one, with or without a final `/`.

### `dirRead`

```fly
public List<DirEntry> dirRead(const string path)
```

The entries of the directory `path`, without `.` and `..`, sorted by name byte by byte (`B.txt`
before `a`, `a` before `a.txt`): the same directory comes back in the same order on every
system. The caller deletes the list. Fails with `FsError.NOT_FOUND` when `path` is missing,
with `NOT_A_DIRECTORY` when it is a file.

```fly
import fly.os.fs
import fly.os.fs.DirEntry
import fly.os.io
import fly.data.List

List<DirEntry> entries = fs.dirRead("src")
for e in entries {
    io.printLn("{e.name} {e.stat.size}")
}
delete entries
```

### `symlinkCreate`

```fly
public void symlinkCreate(const string target, const string link)
```

Create the symbolic link `link` that leads to `target`. `target` is kept as it is written and
need not exist; a relative one starts from the directory of the link. Fails with
`FsError.ALREADY_EXISTS` when the name `link` is taken, with `NOT_FOUND` when a directory of
`link` is missing, with `ACCESS_DENIED` when the system does not allow links.

On Windows links need administrator rights or the Developer Mode, and only links to files are
made: one to a directory cannot be used as a directory.

### `symlinkRead`

```fly
public string symlinkRead(const string path)
```

Where the symbolic link `path` leads, as it was written in the link. Fails with
`FsError.NOT_FOUND` when `path` does not exist, and with `OTHER` when it is not a link. **On
Windows it always fails**, with `OTHER`.

### `tempFile`

```fly
public string, File tempFile(const string dir, const string pattern)
```

Create a file in the directory `dir` with a name of its own that starts with `pattern`, and
open it for writing. Returns its path and the `File`, which the caller deletes; the file stays
until `del` removes it. Only its owner can read or write it (`0600`) on Linux and macOS.

Up to 10 000 names are tried. Fails with `FsError.ALREADY_EXISTS` when every one is taken, and
at once with the system's reason when the file cannot be created: `NOT_FOUND` for a missing
directory, `ACCESS_DENIED` without the permission.

```fly
import fly.os.fs
import fly.os.fs.File

string name = ""
File f = null
name, f = fs.tempFile(".", "report-")           // ./report-164386774654300
delete f
fs.del(name)
```

### `tempDir`

```fly
public string tempDir(const string dir, const string pattern)
```

Create a directory in `dir` with a name of its own that starts with `pattern`, and return its
path. Only its owner can use it (`0700`) on Linux and macOS. The directory stays until
`dirDeleteAll` removes it. Up to 10 000 names are tried, and it fails as `tempFile` does.

### `writeStr`

```fly
public void writeStr(const string path, const string content, const int perm)
```

Write the text `content` to `path`: the file is created with the permissions `perm`, or
emptied first when it exists. Fails as `write` does. On Windows every `\n` is written as
`\r\n`: `writeBytes` writes the exact bytes.

### `writeBytes`

```fly
public void writeBytes(const string path, const string content, const int perm)
```

Write `content` to `path` as it is, with no conversion of line endings on any system: for
anything that is not text. The file is created with the permissions `perm`, or emptied first
when it exists. Fails as `write` does.

### `readBytes`

```fly
public string readBytes(const string path)
```

The whole file at `path` as it is, with no conversion of line endings and no stop at a `0x1A`
byte. An empty file gives `""`. Fails as `readStr` does.

### `readStr`

```fly
public string readStr(const string path)
```

The whole file at `path` as text; `""` for an empty file. Fails with `FsError.NOT_FOUND` when
the file is missing, with `IS_A_DIRECTORY` when `path` is a directory, with `ACCESS_DENIED`
when it cannot be read. On Windows `\r\n` is read as `\n` and a `0x1A` byte ends the text:
`readBytes` gives the exact bytes.

As much is read as the size the system gives when the call starts: a file with no size of its
own, like those of `/proc` on Linux, gives `""`.

### `appendStr`

```fly
public void appendStr(const string path, const string content, const int perm)
```

Write the text `content` at the end of `path`, which is created with the permissions `perm`
when it is missing. Fails as `write` does. On Windows every `\n` is written as `\r\n`.

### `isFile`

```fly
public bool isFile(const string path)
```

Whether `path` exists and is a regular file; a symbolic link is followed. It never fails.

### `isDir`

```fly
public bool isDir(const string path)
```

Whether `path` exists and is a directory; a symbolic link is followed. It never fails.

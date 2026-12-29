+++
aliases = ["/docs/fly-api-os-io/"]
title = "fly.os.io"
description = "The module fly.os.io of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 120

[extra]
api = true
+++

# fly.os.io

Streams of bytes: read them and write them, whole, by line or through a buffer, and print to
the console.

```fly
import fly.os.fs
import fly.os.fs.File
import fly.os.io
import fly.os.io.Reader

void main() {
    File f = fs.open("notes.txt")       // fails with FsError.NOT_FOUND when missing
    Reader r = io.fileReader(f)
    bool more = false
    string line = ""
    more, line = io.readLine(r)
    while more {
        io.printLn(line)
        more, line = io.readLine(r)
    }
    delete r
    delete f
}
```

A `Reader` gives bytes, a `Writer` takes them: the functions here work on any class that
implements one of the two. `fileReader` and `fileWriter` make one of an open `File`; `stdin`,
`stdout` and `stderr` give the streams of the program; `readerNew` and `writerNew` put a buffer
in front of another one, so that many small reads or writes ask the system once per bufferful.

**Failures.** The module has no enum of its own: it fails with the `FsError` of `fly.os.fs`
(`import fly.os.fs.FsError`). A read or a write that the system refuses fails, usually with
`ACCESS_DENIED`, `DISK_FULL` or `OTHER`; the message has the operation and the system's code,
and the path when the stream is a `File`. A function that reads or writes through a `Reader` or
a `Writer` lets its failure through, with nothing left to free. The end of the data is not a
failure: a read gives 0, a line read gives `false`. The `print` functions never fail.

**Closing.** `close` (or `bufClose`, `bufWriterClose`) releases what the stream itself holds,
its buffer. The object goes with `delete`, and a `File` stays open until it is deleted itself.

### `Buf`

```fly
public struct Buf
```

Bytes in memory: what a `Reader` fills and a `Writer` sends.

One that `readAll`, `readExact` or `fs.read` returns owns its bytes: `bufFree` releases them.
One that `peek` returns borrows them, and must not be freed. One made by hand is released by
whoever made it:

```fly
import fly.mem
import fly.os.io
import fly.os.io.Buf
import fly.os.io.Reader

Buf b = new Buf()
b.ptr = mem.alloc(512)
b.cap = 512
Reader r = io.stdin()
long n = r.read(b, 512)         // up to 512 bytes; b.size is n
delete r
io.bufFree(b)
```

- `pointer ptr`: the address of the first byte
- `ulong size`: how many bytes are valid
- `ulong cap`: how many bytes the block at `ptr` can hold

### `Reader`

```fly
public interface Reader
```

Something that gives bytes in order. Only a class can implement it.

#### `Reader.read`

```fly
long read(Buf buf, const ulong n)
```

Put up to `n` bytes in `buf`, which must have room for them, and their number in
`buf.size`. Returns the number: 0 at the end of the data, and fewer than `n` are normal
before it. A read that the system refuses fails with an `FsError`.

#### `Reader.close`

```fly
void close()
```

Release what the reader itself holds, a buffer. The `File` it reads stays open.

### `Writer`

```fly
public interface Writer
```

Something that takes bytes in order. Only a class can implement it.

#### `Writer.write`

```fly
long write(Buf buf, const ulong n)
```

Send the first `n` bytes of `buf`, all of them, and return `n`. A write that the system
refuses fails with an `FsError`, with `DISK_FULL` when nothing more goes in.

#### `Writer.flush`

```fly
void flush()
```

Send on the bytes that are still held.

#### `Writer.close`

```fly
void close()
```

Send on the bytes that are still held, and release what the writer itself holds. The `File`
it writes stays open.

### `FileReader`

```fly
public class FileReader : Reader
```

A `File` as a `Reader`; `fileReader` makes it.

#### `FileReader.read`

```fly
public long read(Buf buf, const ulong n)
```

Read up to `n` bytes of the file into `buf`, as `File.read` does.

#### `FileReader.close`

```fly
public void close()
```

Do nothing: the file stays open until it is deleted.

### `FileWriter`

```fly
public class FileWriter : Writer
```

A `File` as a `Writer`; `fileWriter` makes it.

#### `FileWriter.write`

```fly
public long write(Buf buf, const ulong n)
```

Write the first `n` bytes of `buf` to the file, as `File.write` does.

#### `FileWriter.flush`

```fly
public void flush()
```

Wait until what was written is on the disk, as `File.sync` does: on Windows it does
nothing.

#### `FileWriter.close`

```fly
public void close()
```

Do nothing: the file stays open until it is deleted.

### `BufReader`

```fly
public class BufReader : Reader
```

A `Reader` that reads another one a bufferful at a time, so that many small reads ask the
system once per bufferful. `readerNew` makes it, and the functions of the module use it:
`bufRead`, `bufReadLine`, `peek`, `fill`, `bufAvailable`, `bufClose`.

`close` or `bufClose` releases the buffer and closes the reader inside. `delete` without them
releases the buffer and leaves the reader inside open; it never deletes it.

```fly
import fly.os.fs
import fly.os.fs.File
import fly.os.io
import fly.os.io.BufReader
import fly.os.io.Reader

File f = fs.open("notes.txt")
Reader r = io.fileReader(f)
BufReader b = io.readerNew(r, 0)
bool more = false
string line = ""
more, line = io.bufReadLine(b)
while more {
    io.printLn(line)
    more, line = io.bufReadLine(b)
}
io.bufClose(b)
delete b
delete r
delete f
```

#### `BufReader.refill`

```fly
public long refill()
```

Read one bufferful from the reader inside, in place of what is left: call it when
`available` is 0. Returns how many bytes there are now; 0 is the end of the data.

#### `BufReader.available`

```fly
public pointer available()
```

How many bytes are in the buffer and not yet taken.

#### `BufReader.bufAt`

```fly
public pointer bufAt()
```

The address of the next byte not yet taken, inside the buffer. It is valid until the next
read, `refill` or `close`.

#### `BufReader.takeByte`

```fly
public void takeByte(byte b)
```

Take one byte from the buffer and put it in the variable `b`; 0 when the buffer is empty.
It does not refill: check `available` first.

#### `BufReader.skip`

```fly
public void skip(const pointer n)
```

Take `n` bytes from the buffer without reading them: the bytes at `bufAt` that the caller
has already used. `n` is at most `available`.

#### `BufReader.read`

```fly
public long read(Buf buf, const ulong n)
```

Take up to `n` bytes into `buf`. Returns how many, 0 at the end of the data. What is in the
buffer is given first, and the reader inside is read only when there is nothing: fewer than
`n` are normal.

#### `BufReader.close`

```fly
public void close()
```

Release the buffer, then close the reader inside. A read after it gives 0.

### `BufWriter`

```fly
public class BufWriter : Writer
```

A `Writer` that gathers what it is given and sends it to another one a bufferful at a time.
`writerNew` makes it; `bufWrite`, `bufFlush` and `bufWriterClose` use it, and so do the
functions that take a `Writer`.

One that is deleted, or released at the end of `main`, while it holds bytes sends them and
closes itself: nothing is lost in silence. Delete it before the writer inside, which is not
deleted.

```fly
import fly.os.fs
import fly.os.fs.File
import fly.os.io
import fly.os.io.BufWriter
import fly.os.io.Writer

File f = fs.create("out.txt")
Writer w = io.fileWriter(f)
BufWriter b = io.writerNew(w, 0)
for i in 1..1000 {
    io.writeString(b, "{i}\n")
}
io.bufWriterClose(b)
delete b
delete w
delete f
```

#### `BufWriter.write`

```fly
public long write(Buf buf, const ulong n)
```

Add the first `n` bytes of `buf`, and send the buffer to the writer inside each time it is
full: they may be more than the buffer holds. Returns `n`; after `close` it writes nothing
and returns 0.

#### `BufWriter.flush`

```fly
public void flush()
```

Send the bytes held to the writer inside, then flush that too.

#### `BufWriter.close`

```fly
public void close()
```

Send the bytes held to the writer inside, release the buffer, and close the writer inside.
When the bytes cannot be written it fails, with the buffer released and the writer inside
closed all the same.

### `bufFree`

```fly
public void bufFree(const Buf b)
```

Release the bytes of a `Buf` and empty it, so a second call is harmless. It is for one that
`readAll`, `readExact` or `fs.read` returned, never for one that `peek` did: that borrows the
bytes of its reader.

### `fileReader`

```fly
public Reader fileReader(const File file)
```

A `Reader` of `file`, from where the file is. The caller deletes both: closing or deleting
the reader leaves the file open.

### `fileWriter`

```fly
public Writer fileWriter(const File file)
```

A `Writer` to `file`, from where the file is. The caller deletes both: closing or deleting
the writer leaves the file open.

### `stdin`

```fly
public Reader stdin()
```

The standard input of the program. The caller deletes the result; the stream stays open.

The bytes of `stdin`, `stdout` and `stderr` go through as they are. On Windows the system
would otherwise read `\r\n` as `\n`, stop at a `0x1A` byte and write `\n` as `\r\n`, which
destroys an exact protocol such as one framed by `Content-Length:`. Each fails with
`FsError.OTHER` when the system refuses, as when the program has no such stream.

### `stdout`

```fly
public Writer stdout()
```

The standard output of the program. The caller deletes the result; the stream stays open.
Every write goes to the system at once. After it `print` and `printLn` convert no line
endings either.

### `stderr`

```fly
public Writer stderr()
```

The standard error of the program. The caller deletes the result; the stream stays open.
Every write goes to the system at once. After it `printErr` and `printErrLn` convert no line
endings either.

### `readAll`

```fly
public Buf readAll(const Reader r)
```

Everything left in `r`, up to the end of the data, in a new `Buf` that the caller releases
with `bufFree`. A read that fails fails `readAll`, with nothing left to free.

### `readExact`

```fly
public Buf readExact(const Reader r, const ulong n)
```

Exactly `n` bytes of `r`, in a new `Buf` that the caller releases with `bufFree`. It is the one
for a message of known length on a stream that does not end: `readAll` waits for the end, and
a plain read may give fewer bytes than asked for.

A `size` below `n` means that the data ended first; 0, with `n` above 0, that it had ended
already. A read that fails fails `readExact`, with nothing left to free.

### `readLine`

```fly
public bool, string readLine(const Reader r)
```

The next line of `r`, without its `\n`: `true` and the line, or `false` and `""` when there is
no more. An empty line is `true` and `""`; a last line without `\n` is `true` and its text. A
`\r` before the `\n` stays in the line. A read that fails fails `readLine`.

It reads one byte at a time: for a long file put a buffer in front with `readerNew`, and use
`bufReadLine`.

```fly
import fly.os.io
import fly.os.io.Reader

Reader r = io.stdin()
bool more = false
string line = ""
more, line = io.readLine(r)
delete r
```

### `readLines`

```fly
public List<string> readLines(const Reader r)
```

Every line left in `r`, each as `readLine` gives it. The caller deletes the list. A read that
fails fails `readLines`, with nothing left to delete.

### `writeAll`

```fly
public void writeAll(const Writer w, Buf buf)
```

Write the `buf.size` bytes of `buf` to `w`. A write that fails fails `writeAll`.

### `writeString`

```fly
public void writeString(const Writer w, const string s)
```

Write the bytes of `s` to `w`. A write that fails fails `writeString`.

### `readerNew`

```fly
public BufReader readerNew(const Reader inner, const ulong cap)
```

A `BufReader` that reads `inner` through a buffer of `cap` bytes; a `cap` of 0 is 4 KiB. The
caller closes and deletes it, then deletes `inner`.

### `peek`

```fly
public Buf peek(const BufReader r, const ulong n)
```

The next bytes of `r`, up to `n`, **without taking them**: the next read gives them again. A
short result is normal, since only what is in the buffer is given, and it is refilled only
when it is empty; a `size` of 0 is the end of the data.

The `Buf` borrows the bytes of the reader: it is valid until the next read, `fill` or close,
and must not be freed.

### `fill`

```fly
public void fill(const BufReader r)
```

Read a bufferful from the reader inside when every byte of the buffer has been taken. It does
nothing while some are left.

### `bufReadLine`

```fly
public bool, string bufReadLine(const BufReader r)
```

The next line of `r`, without its `\n`, nor a `\r` before it: `true` and the line, or `false`
and `""` when there is no more. An empty line is `true` and `""`. A line may be longer than
the buffer. A read that fails fails `bufReadLine`.

### `writerNew`

```fly
public BufWriter writerNew(const Writer inner, const ulong cap)
```

A `BufWriter` that writes to `inner` through a buffer of `cap` bytes; a `cap` of 0 is 4 KiB.
The caller closes and deletes it, then deletes `inner`.

### `bufWrite`

```fly
public void bufWrite(const BufWriter w, Buf buf)
```

Add the `buf.size` bytes of `buf` to `w`, which sends them to the writer inside each time its
buffer is full. Fails when the writer inside does.

### `bufFlush`

```fly
public void bufFlush(const BufWriter w)
```

Send the bytes that `w` holds to the writer inside, then flush that too: over a `File`, it
waits for the disk. Fails when the writer inside does.

### `bufRead`

```fly
public long bufRead(const BufReader r, Buf buf, const ulong n)
```

Take up to `n` bytes of `r` into `buf`. Returns how many, 0 at the end of the data; fewer than
`n` are normal. Fails when the reader inside does.

### `bufAvailable`

```fly
public ulong bufAvailable(const BufReader r)
```

How many bytes are in the buffer of `r` and not yet taken.

### `bufClose`

```fly
public void bufClose(const BufReader r)
```

Release the buffer of `r` and close the reader inside. `r` itself goes with `delete`.

### `bufWriterClose`

```fly
public void bufWriterClose(const BufWriter w)
```

Send the bytes that `w` holds to the writer inside, release the buffer and close the writer
inside. When the bytes cannot be written it fails, with the buffer released and the writer
inside closed all the same. `w` itself goes with `delete`.

### `copy`

```fly
public long copy(const Reader src, const Writer dst)
```

Copy everything left in `src` to `dst`, and return how many bytes that was. It closes neither,
and does not flush `dst`. A read or a write that fails fails `copy`; what was written before it
stays written.

### `copyN`

```fly
public long copyN(const Reader src, const Writer dst, const ulong n)
```

Copy at most `n` bytes from `src` to `dst`, and return how many that was: fewer than `n` when
the data ended first. Fails as `copy` does.

### `pipe`

```fly
public long pipe(const Reader pipe_r, const Writer pipe_w)
```

The same as `copy`.

### `writeNL`

```fly
public void writeNL(const Writer w)
```

Write a newline, the byte `0x0A`, to `w`. A write that fails fails `writeNL`.

### `printErr`

```fly
public void printErr(const string s)
```

Write `s` to the standard error. It never fails, as `print`.

### `printErrLn`

```fly
public void printErrLn(const string s)
```

Write `s` and a newline to the standard error. It never fails, as `print`.

### `print`

```fly
public void print(const string s)
```

Write `s` to the standard output. It never fails: an output that is closed or full is
ignored. On Windows `\n` is written as `\r\n`, unless `stdout` was called before.

### `printLn`

```fly
public void printLn(const string s)
```

Write `s` and a newline to the standard output, in one write, so the lines of two threads do
not mix. It never fails, as `print`.

+++
aliases = ["/docs/fly-api-mem/"]
title = "fly.mem"
description = "The module fly.mem of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 113

[extra]
api = true
+++

# fly.mem

Raw memory: blocks of bytes, and typed reads and writes in them. Addresses, sizes and
offsets are all `pointer`, the unsigned integer as wide as an address, never `long`.
Offsets are in bytes.

```fly
import fly.mem

void main() {
    pointer buf = mem.alloc(16)
    mem.zero(buf, 16)
    mem.writeInt(buf, 0, 42)
    mem.writeLong(buf, 8, 7)
    int a = mem.readInt(buf, 0)     // 42
    long b = mem.readLong(buf, 8)   // 7
    mem.free(buf, 16)
}
```

**This module is unsafe by nature**: nothing checks that an address is valid, that an
offset stays inside the block, or that a block is freed once. Prefer the containers of
`fly.data` and `string` in application code. It is also the only raw-memory module a
program may call: from 0.15.0 `fly.llvm` and `fly.runtime` are reserved to the standard
library, so searching a program for `fly.mem` finds all of its unsafe code.

### `copy`

```fly
public void copy(const pointer dst, const pointer src, const pointer size)
```

Copy `size` bytes from `src` to `dst`. The two ranges must not overlap: use `move` when
they may.

### `move`

```fly
public void move(const pointer dst, const pointer src, const pointer size)
```

Copy `size` bytes from `src` to `dst`; the two ranges may overlap.

### `zero`

```fly
public void zero(const pointer dst, const pointer size)
```

Set `size` bytes to zero.

### `alloc`

```fly
public pointer alloc(const pointer size)
```

Allocate `size` bytes and return their address. The bytes are **not** zeroed. A size of 0
gives a block of 1 byte. Release the block with `free`. The address is never null: when the
system has no memory left the program stops with `fatal error: out of memory` and exit code
134.

### `free`

```fly
public void free(const pointer ptr, const pointer size)
```

Release a block given by `alloc` or `realloc`; `size` is the size of the block. The null
address is accepted, and does nothing.

### `isNull`

```fly
public bool isNull(const pointer ptr)
```

`true` when `ptr` is the null address, 0.

### `realloc`

```fly
public pointer realloc(const pointer ptr, const pointer newSize)
```

Change the size of a block given by `alloc`, keeping what it holds up to the smaller of the
two sizes. It returns the address of the block, which may be a new one: the old one is then
no longer valid. Bytes added are not zeroed. The address is never null: like `alloc`, a
block the system cannot give stops the program.

### `compare`

```fly
public int compare(const pointer a, const pointer b, const pointer size)
```

Compare `size` bytes: 0 when they are equal, otherwise a negative or a positive number, as
the first byte that differs is smaller in `a` or in `b`. Bytes compare as numbers from 0 to
255.

### `readByte`

```fly
public byte readByte(const pointer ptr, const pointer offset)
```

Read the byte at `ptr + offset`.

### `readShort`

```fly
public short readShort(const pointer ptr, const pointer offset)
```

Read the `short` (2 bytes) at `ptr + offset`.

### `readInt`

```fly
public int readInt(const pointer ptr, const pointer offset)
```

Read the `int` (4 bytes) at `ptr + offset`.

### `readLong`

```fly
public long readLong(const pointer ptr, const pointer offset)
```

Read the `long` (8 bytes) at `ptr + offset`.

### `writeByte`

```fly
public void writeByte(const pointer ptr, const pointer offset, const byte val)
```

Write a byte at `ptr + offset`.

### `writeShort`

```fly
public void writeShort(const pointer ptr, const pointer offset, const short val)
```

Write a `short` (2 bytes) at `ptr + offset`.

### `writeInt`

```fly
public void writeInt(const pointer ptr, const pointer offset, const int val)
```

Write an `int` (4 bytes) at `ptr + offset`.

### `writeLong`

```fly
public void writeLong(const pointer ptr, const pointer offset, const long val)
```

Write a `long` (8 bytes) at `ptr + offset`.

### `readPtr`

```fly
public pointer readPtr(const pointer ptr, const pointer offset)
```

Read the address stored at `ptr + offset`, in 8 bytes. An address kept in a block stays a
`pointer` this way, and never becomes a `long`.

### `writePtr`

```fly
public void writePtr(const pointer ptr, const pointer offset, const pointer val)
```

Write an address at `ptr + offset`, in 8 bytes.

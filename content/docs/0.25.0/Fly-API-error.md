+++
aliases = ["/docs/fly-api-error/"]
title = "fly.error"
description = "The module fly.error of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 107

[extra]
api = true
+++

# fly.error

The failures the language raises by itself, when one of its checks does not hold: an index out of
range, a null reference and the others. After a `handle`, `error.code` compared with a constant
of `RuntimeError` tells which one it was.

```fly
import fly.error.RuntimeError
import fly.os.io

int at(const int[] xs, const int i) {
    int v = 0
    handle {
        v = xs[i]
    }
    if error.code == RuntimeError.INDEX {
        return -1
    }
    return v
}

void main() {
    int[] xs = {10, 20}
    io.printLn("{at(xs, 1)} {at(xs, 5)}")       // 20 -1
}
```

A failure that nobody handles ends the program and is reported with its name:

```text
error RuntimeError.INDEX (2989): index out of range at main.fly:4:9
```

Compared with an integer, `error.code` is the number alone: `error.code == 2989`.

An error that stops the program, such as an integer overflow, a division by zero or memory that
ran out, is not a failure and has no constant here.

The library raises two of these itself (from 0.21.0): `INDEX` and `CONTAINER_CHANGED`. Its other
failures have the enum of their module, such as `FsError` of `fly.os.fs`.

### `RuntimeError`

```fly
public enum RuntimeError
```

The failures of the checks of the language: `error.code` after one of them.

- `CONTAINER_CHANGED = 2988`: a container of `fly.data` changed while a `for … in` walked it
- `INDEX = 2989`: an index out of range, of an array, a container or a string; in the library also an empty
  range or a negative count (`math.randInt`, `crypto.randomBytes`)
- `SHIFT = 2990`: a shift count below 0, or not less than the width of the type
- `CONVERSION = 2991`: a floating-point value, or NaN, cast to an integer type that cannot hold it
- `ARRAY_SIZE = 2992`: an array declared with a negative size
- `NULL = 2993`: a method call or a field access on a null reference

+++
aliases = ["/docs/fly-api-assert/"]
title = "fly.assert"
description = "The module fly.assert of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 101

[extra]
api = true
+++

# fly.assert

Checks for tests.

```fly
import fly.assert
import fly.str

void main() {
    int n = str.len("hello")
    assert.assertEqI(n, 5, 1)        // passes
    assert.assertTrue(n > 0, 2)      // passes
}
```

A check that holds does nothing. One that does not hold fails with the `code` of its last
parameter, and a message that names the check and the values:
`assertEqI: got 4, expected 5`.

The failure is like any other: it goes up to the enclosing `handle`, or to the end of the
`case` of a `suite`, or to `main`. Nothing after the check runs, so the failure reported is
the first one. In a suite the runner reports the case and goes on with the next; in a plain
program the failure ends the program with its code.

### `errExit`

```fly
public void errExit(const int code)
```

Fail with `code`, unconditionally.

### `assertEqI`

```fly
public void assertEqI(const int got, const int exp, const int code)
```

Check that two `int` are equal.

### `assertEqL`

```fly
public void assertEqL(const long got, const long exp, const int code)
```

Check that two `long` are equal.

### `assertStr`

```fly
public void assertStr(const string got, const string exp, const int code)
```

Check that two strings are equal, byte by byte.

### `assertNotEmpty`

```fly
public void assertNotEmpty(const string s, const int code)
```

Check that a string is not empty.

### `assertTrue`

```fly
public void assertTrue(const bool b, const int code)
```

Check that a condition is true.

### `assertFalse`

```fly
public void assertFalse(const bool b, const int code)
```

Check that a condition is false.

### `assertGtI`

```fly
public void assertGtI(const int got, const int threshold, const int code)
```

Check that `got > threshold`.

### `assertNeI`

```fly
public void assertNeI(const int got, const int notExp, const int code)
```

Check that two `int` differ.

### `assertNeL`

```fly
public void assertNeL(const long got, const long notExp, const int code)
```

Check that two `long` differ.

### `assertEqP`

```fly
public void assertEqP(const pointer got, const pointer exp, const int code)
```

Check that two `pointer` are equal: the sizes of containers, or addresses. The message does
not give the values.

### `assertNeP`

```fly
public void assertNeP(const pointer got, const pointer notExp, const int code)
```

Check that two `pointer` differ. The message does not give the values.

### `assertNull`

```fly
public void assertNull(const pointer p, const int code)
```

Check that `p` is the null address.

### `assertNotNull`

```fly
public void assertNotNull(const pointer p, const int code)
```

Check that `p` is not the null address.

### `assertStrNe`

```fly
public void assertStrNe(const string got, const string notExp, const int code)
```

Check that two strings differ.

### `assertEmpty`

```fly
public void assertEmpty(const string s, const int code)
```

Check that a string is empty.

### `assertApprox`

```fly
public void assertApprox(const double got, const double exp, const int code)
```

Check that two `double` differ by at most `1e-9`. The message does not give the values. An
infinity is equal to itself; NaN fails against everything, NaN too: to expect one, write
`assertTrue(math.isNaN(x), code)`.

### `assertApproxEps`

```fly
public void assertApproxEps(const double got, const double exp, const double eps, const int code)
```

Check that two `double` differ by at most `eps`. The message does not give the values. The
infinities and NaN are as in `assertApprox`.

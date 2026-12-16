+++
aliases = ["/docs/fly-api/"]
title = "Fly API"
description = "Reference for the Fly standard library — fly.str, fly.unicode, fly.math, fly.mem, fly.os, fly.sync, fly.data, fly.json, fly.codec, fly.hash, fly.crypto, fly.uuid, fly.csv, fly.regex, fly.args, fly.net, fly.targz, fly.log, fly.meta, fly.error, fly.assert, fly.bridge.c — with the conventions every module follows."
template = "docs-page.html"
weight = 4
+++

The Fly standard library is organised in namespaces. Import a namespace with `import`, then call its functions through the namespace's last segment (`import fly.str` → `str.len(...)`). `const` parameters are read-only inputs; the return value is assigned directly at the call site.

This reference documents the library shipped with Fly **0.23.0**. Every public function of `std/lib` is listed with the signature it has in the source.

## Conventions and guarantees

**Calling style.** Import the namespace and use the short prefix. Classes, structs and enums are imported by name (`import fly.data.List`). A fully qualified call such as `fly.str.len(...)` is not the convention.

**Reporting failure.** From 0.21.0 the whole library reports failure in one way:

- An operation that does not succeed **fails**, with a constant of its module's error enum and a message: `fail FsError.NOT_FOUND, "cannot open 'conf' (os error 2)"`. There is no `errOut` parameter, no result that means "it did not work" (`-1`, `""`, `0`, a null handle) and no `bool` result that means "it worked".
- A question "is it there?" has a `find` form that answers `bool, V`: `found, at = str.find(s, ":")`, `found, v = m.find(key)`, `set, v = env.find("HOME")`. The `get` form of the same question fails when the answer is no.
- The end of the data is not a failure. A read returns `0` bytes or `""` at the end; a line read returns `bool, string`, and the `bool` is `false` at the end.
- `print*` and `fly.log` never fail.

Each module has one error enum, with written numbers; they are listed in [Error codes](#error-codes). An index out of range, in a string or a container, is `RuntimeError.INDEX`, as in an array. After a `handle`, `error.code` compared with a constant tells which failure it was. The comparison matches the enum and the number, so the `1` of one module is never taken for the `1` of another (see [Handle Statement](@/docs/0.23.0/Fly-Language-Reference.md#9-7-4-handle-statement)):

```fly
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

The message says what went wrong. Files, network and processes name the operation, the path or the host and port, and the system's own code: `cannot write 'out/report.txt' (os error 3)`. Conversions and containers use a fixed text, without the value: `not a number`.

A failure that nobody handles ends the program with its code, its enum constant, its message and its trace.

Code written for 0.20.0 is brought over with the table in [From 0.20 to 0.21](#from-0-20-to-0-21).

**Ownership.** A returned `string` is yours and is released automatically. A returned struct is a value. A returned class instance is yours too, and `delete` releases it, unless its section says that it belongs to another object.

**Open things are objects.** From 0.21.0 an open file, a socket, a TLS connection, a process, an archive or a JSON value is an instance of a class: `delete` closes it, and the compiler refuses to pass one where another is expected. Up to 0.20.0 they were opaque `pointer` or `long` handles with a `free` or `close` function each.

**Text.** A `string` is a sequence of bytes. Lengths, indices and case conversion are byte-oriented and ASCII-only; UTF-8 text passes through unchanged but is not interpreted.

**Thread safety.** Unless a section says otherwise, nothing in the library is safe to share between threads without a `fly.sync` lock.

See [Conformance](@/docs/0.23.0/Fly-Conformance.md) for the security-relevant limits of individual modules.

---

## fly.str

String utilities. Transform functions return a heap-allocated string — the caller is responsible for freeing it.

```fly
import fly.str
```

The error enum of the module is `StrError`: the conversions from text fail with
`NOT_A_NUMBER` or `OUT_OF_RANGE`, a base or a format that is not valid with
`BAD_BASE` or `BAD_FORMAT`. An index out of range fails with
`RuntimeError.INDEX`, as in an array (see [Error codes](#error-codes)).

```fly
public enum StrError {
    NOT_A_NUMBER = 1,   // the text does not spell a number
    OUT_OF_RANGE = 2,   // the number, or the length of the result, does not fit its type
    BAD_BASE = 3,       // the base of a number is not 2 to 36
    BAD_FORMAT = 4      // the format is not one `format` can write the value with
}
```

### A value as text

A value is written as text by a string literal, with no function: `"{n}"`
([Language Reference](@/docs/0.23.0/Fly-Language-Reference.md), strings). The text of a
`double` is the shortest that reads back (`toDouble`) as the same value: `0.1`, `1.0`,
`1e+16`, `1.5e-05`, `inf`, `-inf`, `nan`.

#### `format`

```fly
public string format(const string format, const int value)
```

The text of **one** value, written with a format of `printf`. There is one function for
each integer type, `float`, `double`, `bool` and `string`. (From 0.21.0.)

```fly
str.format("%08d", 42)          // 00000042
str.format("%.2f", 12.5)        // 12.50
str.format("%-10s|", "Ada")     // "Ada       |"
str.format("%x", -1)            // ffffffff
str.format("%d %%", 5)          // 5 %
```

| Mark | Value | Notes |
|---|---|---|
| `%d` | an integer | |
| `%x`, `%X`, `%b` | an integer | base 16 and 2; a negative number shows the bits of its type |
| `%f` | `float`, `double` | 6 decimals without a precision, as in C |
| `%s` | every accepted type | the text that `"{x}"` gives |
| `%%` | none | a percent sign |

Between `%` and the letter: `0` (zeros after the sign) or `-` (to the left), the width in
characters, from 1 to 1000, and for `%f` a point and the decimals, from 0 to 100. `0` and
`-` need a width, and `%s` takes no `0`. Without `-` every value goes to the right, as in C.

The format has exactly one mark that takes a value, and any text around it. Anything
else fails with `StrError.BAD_FORMAT`: another mark, a second or a missing one, a mark
that does not fit the type. A format that comes from outside the program is safe.

**When the format is known while the program is written, use the braces**: `"{n:08}"` gives
the same text in about half the time, because the compiler has read the format already.
Several values: `"{name}: {str.format("%08d", n)}"`.

---

### Query

#### `len`
```fly
public int len(const string src)
```
Returns the number of characters in `src`.

#### `isEmpty`
```fly
public bool isEmpty(const string src)
```
Returns `true` if `src` has zero length.

#### `equals`
```fly
public bool equals(const string a, const string b)
```
Returns `true` if `a` and `b` are identical.

#### `equalsIgnoreCase`
```fly
public bool equalsIgnoreCase(const string a, const string b)
```
Returns `true` if `a` and `b` are equal ignoring case.

#### `contains`
```fly
public bool contains(const string src, const string sub)
```
Returns `true` if `sub` appears anywhere in `src`.

#### `startsWith`
```fly
public bool startsWith(const string src, const string prefix)
```
Returns `true` if `src` begins with `prefix`.

#### `endsWith`
```fly
public bool endsWith(const string src, const string suffix)
```
Returns `true` if `src` ends with `suffix`.

#### `find`
```fly
public bool, int find(const string src, const string sub)
```
Says whether `sub` is in `src`, and the byte index of its first occurrence. When
`sub` is not there the answer is `false` and the index is `0`. The empty string is
found at `0`. It never fails. (From 0.21.0; it replaces `indexOf`, which returned `-1`.)

```fly
bool found = false
int at = 0
found, at = str.find("key=value", "=")   // true, 3
found, at = str.find("key", "=")         // false, 0
```

#### `findLast`
```fly
public bool, int findLast(const string src, const string sub)
```
As `find`, for the last occurrence of `sub`. The empty string is found at the
end: the index is `len(src)`. (From 0.21.0; it replaces `lastIndexOf`.)

#### `count`
```fly
public int count(const string src, const string sub)
```
Returns the number of non-overlapping occurrences of `sub` in `src`.

**Example:**

```fly
import fly.str

void main() {
    string msg = "Hello, Fly!"
    int length = str.len(msg)              // length = 11
    bool empty = str.isEmpty(msg)          // empty  = false
    bool found = str.contains(msg, "Fly")  // found  = true
}
```

---

### Bytes

#### `byteAt`
```fly
public byte byteAt(const string s, const int i)
```
The `i`-th byte of `s`. The public way to read string bytes without calling `fly.llvm` directly.
An index outside `0 <= i < len(s)` fails with `RuntimeError.INDEX` (code 2989), like an array
index (0.16; before, it read outside the string).

```fly
byte b = str.byteAt("abc", 1)   // b = 98 ('b')
```

#### `fromBytes`
```fly
public string fromBytes(const pointer ptr, const int size)
```
A string holding a **copy** of the `size` bytes at `ptr`. The caller keeps its memory and may free or reuse it right after; a size of 0 or less gives the empty string. (Up to 0.16.0 `fromBytes` took the buffer over and the caller had to leave it alone — fly-lang/fly#368.)

```fly
pointer buf = mem.alloc(n)
// … write n bytes …
string s = str.fromBytes(buf, n)
mem.free(buf, n)
```

---

### Characters

Fly has no character type: a character is a **string of one character**. A
string is a sequence of bytes (`len`, `byteAt`, `substring`, `find` count
bytes); its text is UTF-8, and these functions count **characters** — Unicode
code points, 1 to 4 bytes each — from 0.15.0. A byte that does not start a valid
UTF-8 sequence (a stray continuation byte, an overlong form, a surrogate, a value
past `10FFFF`, a truncated sequence) is one character of one byte, read as U+FFFD.

```fly
public int          charCount(const string s)             // number of characters
public string       charAt(const string s, const int i)   // character i as a string
public List<string> chars(const string s)                 // every character, in order
public int          charCode(const string s, const int i) // code point of character i
public int, int     nextCode(const string s, const int at) // code point at byte `at`, and where the next one starts
public string       fromCharCode(const int cp)            // the character with that code point
public bool         isUtf8(const string s)                // every byte part of a valid sequence?
public string       reverse(const string s)               // characters in reverse order
public string       padLeft(const string s, const int width, const string fill)
public string       padRight(const string s, const int width, const string fill)
```

`charAt` and `charCode` fail with `RuntimeError.INDEX` when `s` has no character
`i` (`i < 0` or `i >= charCount(s)`); up to 0.20.0 they returned `""` and `-1`.
They scan the string from the start (UTF-8 has no fixed
width): to visit every character, iterate over `chars(s)`. `padLeft` and
`padRight` count characters: `str.padLeft("7", 3, "0")` is `"007"`; a fill of
several characters is repeated and cut to the width; an empty fill changes
nothing. With spaces, or zeros in front of a number, the format of an
interpolated value is shorter and makes no temporary string: `"{n:08}"`,
`"{name:>10}"` (from 0.20.0).

```fly
List<string> cs = str.chars("caf\u{E9}")   // "c", "a", "f", "é"
for string c in cs {
    print(c)
}
```

`nextCode` visits the characters with no allocation, in a time that grows with the text
(from 0.21.0). It takes a **byte** offset. A byte that starts no valid sequence is U+FFFD
and moves the offset by one; an offset outside the string fails with `RuntimeError.INDEX`.

```fly
int at = 0
int code = 0
while at < str.len(s) {
    code, at = str.nextCode(s, at)      // 'é' = 233
}
```

### Split, join, compare, search

```fly
public List<string> split(const string s, const string sep)
public string       join(const List<string> parts, const string sep)
public int          compare(const string a, const string b)
public bool, int    findFrom(const string src, const string sub, const int from)
public string       replaceFirst(const string src, const string from, const string to)
```

- `split` keeps empty parts (`"a,,b"` → `"a"`, `""`, `"b"`; `""` → one empty
  part); an empty `sep` splits into characters.
- `join` puts `sep` between each two parts.
- `compare` returns `-1`, `0` or `1`, byte by byte — for UTF-8 text, the order of
  the code points; a prefix sorts first.
- `findFrom` is `find` for the first occurrence at or after byte `from`; a
  negative `from` counts as `0`. An empty `sub` is found at `from`, when that is
  inside the string or at its end. (From 0.21.0; it replaces `indexOfFrom`.)
- `replaceFirst` replaces only the first occurrence (`replace` replaces all).

### Parsing

```fly
public int   toInt(const string s)
public int   toInt(const string s, const int base)
public long  toLong(const string s)
public long  toLong(const string s, const int base)
public uint  toUInt(const string s)
public uint  toUInt(const string s, const int base)
public ulong toULong(const string s)
public ulong toULong(const string s, const int base)
```

The integer `s` spells: an optional sign, then digits, nothing else (no blanks). The base is
10, or the second argument, from 2 to 36; the digits past 9 are letters in either case. A
prefix such as `0x` is not accepted, and neither is a `-` for the unsigned types.

They fail with `StrError.NOT_A_NUMBER` when `s` is anything else, with
`StrError.OUT_OF_RANGE` when the number is beyond the type, and with `StrError.BAD_BASE` for
a base out of 2 to 36. (The base and the unsigned functions: from 0.21.0. Up to 0.20.0
`toInt` and `toLong` took an `int errOut` parameter.)

```fly
int port = str.toInt("8080")                         // 8080
int size = str.toInt("fF", 16)                       // 255
ulong top = str.toULong("18446744073709551615")
```

```fly
handle {
    port = str.toInt("80a")
}
if error {
    port = 80                                        // error.code == StrError.NOT_A_NUMBER
}
```

```fly
public double toDouble(const string s)
```

The decimal number `s` spells: an optional sign, digits with an optional
fraction (`1.5`, `.5`, `5.`) and an optional exponent (`1e-3`, `2E+8`), nothing
else (no blanks, no `inf` or `nan`). The result is the nearest `double`,
correctly rounded. Fails with `StrError.NOT_A_NUMBER` when `s` is anything else,
and with `StrError.OUT_OF_RANGE` when the number is beyond the range of a
`double` (about `1.8e308`). A value nearer to zero than the smallest `double`
reads as `0.0`.

```fly
double d = str.toDouble("2.5e-1")     // 0.25
d = str.toDouble("1e999")             // fails with StrError.OUT_OF_RANGE
```

---

### Transform

#### `toUpper`
```fly
public string toUpper(const string src)
```
Returns an upper-case copy of `src`. Only the letters A to Z change; for the text of
people, in any script, see [fly.unicode](#fly-unicode).

#### `toLower`
```fly
public string toLower(const string src)
```
Returns a lower-case copy of `src`. Only the letters A to Z change; for the text of
people, in any script, see [fly.unicode](#fly-unicode).

#### `trim`
```fly
public string trim(const string src)
```
Returns a copy of `src` with leading and trailing whitespace removed. Whitespace
is the six ASCII bytes space, tab, LF, VT, FF and CR, here and in `trimLeft` and
`trimRight` (before 0.16.0 VT and FF were kept).

#### `trimLeft`
```fly
public string trimLeft(const string src)
```
Returns a copy of `src` with leading whitespace removed.

#### `trimRight`
```fly
public string trimRight(const string src)
```
Returns a copy of `src` with trailing whitespace removed.

#### `substring`
```fly
public string substring(const string src, const int start, const int end)
```
Returns the bytes of `src` from index `start` (inclusive) to `end` (exclusive).
Fails with `RuntimeError.INDEX` when the range is not inside the string:
`start < 0`, `end > len(src)` or `start > end`. (Up to 0.20.0 the range was cut
to the string.)

```fly
string s = str.substring("hello", 1, 3)   // "el"
```

#### `replace`
```fly
public string replace(const string src, const string from, const string to)
```
Returns a copy of `src` with all occurrences of `from` replaced by `to`.

#### `repeat`
```fly
public string repeat(const string src, const int count)
```
Returns `src` repeated `count` times; `""` when `count` is `0` or less. Fails
with `StrError.OUT_OF_RANGE` when the result is too long for a string.

#### `concat`
```fly
public string concat(const string a, const string b)
```
Returns the concatenation of `a` and `b`.

**Example:**

```fly
import fly.str

void main() {
    string result = str.concat("Hello, ", "Fly!")   // result = "Hello, Fly!"
    result = str.toUpper(result)                    // result = "HELLO, FLY!"
}
```

---

## fly.unicode

Upper and lower case in every script (from 0.21.0).

```fly
import fly.unicode

unicode.toUpper("perché straße")              // PERCHÉ STRASSE
unicode.toLower("È")                          // è
unicode.equalsIgnoreCase("straße", "STRASSE") // true
```

```fly
public string toUpper(const string s)
public string toLower(const string s)
public bool   equalsIgnoreCase(const string a, const string b)
```

- The mappings are those of Unicode 18.0.0 that hold for every language. Some make a text
  longer: `ß` gives `SS`.
- `equalsIgnoreCase` uses the case folding of Unicode and allocates nothing.
- Nothing fails. A byte that is part of no character is copied as it is, and is equal only
  to itself.
- Only a program that uses the module carries its tables: about 21 KB on Windows.
- Text made of A to Z does not touch the tables.

**Which one to use.** Text that people write: `fly.unicode`. Names of headers, options and
extensions: `fly.str`. In Unicode the Kelvin sign `K` becomes a plain `k`, so two different
names would become equal.

Not covered: the rules of a single language (the Turkish `i`), rules that depend on the place
in a word (the final sigma), normalization, classes of characters such as "is a letter".

---

## fly.math

Mathematical functions and a random-number generator (xoshiro256**). The
generator is predictable: for keys, tokens and salts use `fly.crypto`.

```fly
import fly.math
```

### Types

```fly
public struct fly_rng {
    ulong s0
    ulong s1
    ulong s2
    ulong s3
}
```
State for the xoshiro256** PRNG. Initialise with `randSeed` before use.

---

### Base

#### `absI` / `absF`
```fly
public long   absI(const long x)
public double absF(const double x)
```
Absolute value for integers and floats.

#### `sign`
```fly
public int sign(const double x)
```
Returns `1` if `x > 0`, `-1` if `x < 0`, `0` if `x == 0`.

#### `minI` / `minF`
```fly
public long   minI(const long a, const long b)
public double minF(const double a, const double b)
```
Returns the smaller of `a` and `b`.

#### `maxI` / `maxF`
```fly
public long   maxI(const long a, const long b)
public double maxF(const double a, const double b)
```
Returns the larger of `a` and `b`.

#### `clampI` / `clampF`
```fly
public long   clampI(const long x, const long lo, const long hi)
public double clampF(const double x, const double lo, const double hi)
```
Clamps `x` to the range `[lo, hi]`.

#### `gcd`
```fly
public long gcd(const long a, const long b)
```
Greatest common divisor of `|a|` and `|b|`; `gcd(0, 0)` is `0`. Exact for every `long` (0.16:
`gcd(LONG_MIN, 6)` is `2`); only a result of 2^63 (`gcd(LONG_MIN, 0)`) does not fit and stops the
program with an integer overflow.

#### `lcm`
```fly
public long lcm(const long a, const long b)
```
Least common multiple of `a` and `b`.

#### `divmod`
```fly
public long, long divmod(const long a, const long b)
```
Returns the quotient and the remainder of `a / b`, in that order. The quotient is truncated
toward zero and the remainder takes the sign of `a`, as `/` and `%` do; `b == 0` stops the
program with a division by zero.

```fly
long q = 0
long r = 0
q, r = math.divmod(17, 5)     // q is 3, r is 2
q, _ = math.divmod(17, 5)     // only the quotient
```

From 0.19.0 (fly-lang/fly#393). Up to 0.18.0 the function returned nothing and wrote its results
into two more parameters: `public void divmod(const long a, const long b, long out_q, long out_r)`,
called as `math.divmod(17, 5, q, r)`.

---

### Wrapping arithmetic

From 0.15.0 an integer `+`, `-` or `*` whose result does not fit its type stops the
program (see the Language Reference §8.3.1). Code that **wants** two's-complement
wrapping — hashes, checksums, pseudo-random generators — asks for it with these
functions: the result is the exact one reduced modulo 2^bits.

```fly
public int   wrapAdd(const int a, const int b)        // also wrapSub, wrapMul
public uint  wrapAddU(const uint a, const uint b)     // also wrapSubU, wrapMulU
public long  wrapAddL(const long a, const long b)     // also wrapSubL, wrapMulL
public ulong wrapAddUL(const ulong a, const ulong b)  // also wrapSubUL, wrapMulUL
```

```fly
int r = math.wrapAdd(2147483647, 1)           // -2147483648
h = math.wrapMulL(h ^ c, 1099511628211)       // FNV-1a step
```

---
### Trigonometry

```fly
public double sin(const double x)
public double cos(const double x)
public double tan(const double x)
public double asin(const double x)
public double acos(const double x)
public double atan(const double x)
public double atan2(const double y, const double x)
public double sinh(const double x)
public double cosh(const double x)
public double tanh(const double x)
public double hypot(const double a, const double b)
```

#### `toRadians` / `toDegrees`
```fly
public double toRadians(const double x)
public double toDegrees(const double x)
```
Convert between degrees and radians.

---

### Exponential & Logarithms

```fly
public double sqrt(const double x)
public double cbrt(const double x)
public double pow(const double base, const double exp)
public double exp(const double x)
public double exp2(const double x)
public double log(const double x)
public double log2(const double x)
public double log10(const double x)
public double logN(const double x, const double n)
```

`logN` computes log base `n` of `x`. `cbrt` of a perfect cube is exact:
`cbrt(64.0)` is `4.0` (before 0.16.0 it was `3.9999999999999996`).

---

### Rounding

```fly
public double floor(const double x)
public double ceil(const double x)
public double round(const double x)
public double trunc(const double x)
public double roundTo(const double x, const int n)
```

`roundTo(x, n)` rounds `x` to `n` decimal places (negative `n` rounds to tens, hundreds, …).
A number with nothing to round at that place comes back as it is: `math.roundTo(1e300, 10)` is `1e300`
(`inf` up to 0.19.0, fly-lang/fly#464). The result is a `double`: to write two decimals, use the format
of an interpolated value, `"{x:.2}"`.

---

### Classification

#### `isNaN` / `isInf` / `isFinite`
```fly
public bool isNaN(const double x)
public bool isInf(const double x)
public bool isFinite(const double x)
```

#### `approxEqual`
```fly
public bool approxEqual(const double a, const double b, const double epsilon)
```
Returns `true` if `|a − b| ≤ epsilon`.

#### `copySign`
```fly
public double copySign(const double x, const double y)
```
Returns `x` with the sign of `y`.

---

### Bitwise

```fly
public bool isPow2(const long n)
public long nextPow2(const long n)
public int  popcount(const long n)
public int  leadingZeros(const long n)
public int  trailingZeros(const long n)
```

---

### Random (xoshiro256**)

#### `randSeed`
```fly
public void randSeed(fly_rng rng, const ulong seed)
```
Seeds the RNG state from `seed` using SplitMix64. Up to 0.15.x the SplitMix64
constants were miscompiled (fly-lang/fly#332): from 0.16.0 a given seed gives a
different stream than in 0.15.x.

#### `rngNext`
```fly
public ulong rngNext(fly_rng rng)
```
Advances the RNG and returns the next raw 64-bit value (also updates `rng`).

#### `randFloat`
```fly
public double randFloat(fly_rng rng)
```
Returns a uniformly distributed `double` in `[0, 1)`.

#### `randInt`
```fly
public long randInt(const fly_rng rng, const long a, const long b)
```
Returns an integer in `[a, b]`, both included. Fails with `RuntimeError.INDEX` when the range
is empty (`a > b`); up to 0.20.0 it returned `a`. Any range works, up to every `long`
(`randInt(rng, LONG_MIN, LONG_MAX)`): from 0.16 the span is counted in `ulong`, where it used to
overflow.

#### `randNormal`
```fly
public double randNormal(fly_rng rng, const double mu, const double sigma)
```
Returns a sample from the normal distribution N(μ, σ) using Box-Muller.

---

### Special functions

```fly
public double fma(const double a, const double b, const double c)
public double lerp(const double a, const double b, const double t)
public double saturate(const double x)
public long   factorialI(const int n)
public double factorialF(const int n)
public long   comb(const long n, const long k)
public long   perm(const long n, const long k)
public double erf(const double x)
public double erfc(const double x)
public double gamma(const double x)
public double asinh(const double x)
public double acosh(const double x)
public double atanh(const double x)
```

`fma(a, b, c)` = `a*b + c` (fused multiply-add).  
`lerp(a, b, t)` = `a*(1−t) + b*t`.  
`saturate(x)` clamps `x` to `[0, 1]`.

**Example:**

```fly
import fly.math

void main() {
    fly_rng rng = new fly_rng()
    math.randSeed(rng, 42)
    double v = math.randFloat(rng)       // v in [0, 1)
    long n   = math.randInt(rng, 1, 10)  // n in [1, 10]
    double s = math.sqrt(2.0)            // s ≈ 1.4142
}
```

---

## fly.mem

Raw memory operations and typed read/write primitives. Addresses, sizes and
offsets are all `pointer` — the pointer-width unsigned integer — never `long`.

```fly
import fly.mem
```

> `fly.mem` is **unsafe by nature**: nothing checks that an address is valid,
> that an offset stays inside the block, or that a block is freed once. Prefer
> the `fly.data` containers and `string` in application code. It is also the
> **only** raw-memory module user code may call: from 0.15.0 `fly.llvm` and
> `fly.runtime` are reserved to the standard library (Language Reference §10.4),
> so searching a program for `fly.mem` finds all of its unsafe code.

### Allocation

#### `alloc`
```fly
public pointer alloc(const pointer size)
```
Allocates `size` bytes and returns the address. The memory is **not** zeroed. A `size` of 0 gives a 1-byte block.

Never returns the null address: when the system cannot give the block, the program stops with `fatal error: out of memory` on stderr and exit code 134 (Language Reference §6.6, [Out of memory](@/docs/0.23.0/Fly-Language-Reference.md#out-of-memory); fly-lang/fly#359). Up to 0.16.0 it returned the null address, and the first access through it ended the program on an invalid memory access.

#### `realloc`
```fly
public pointer realloc(const pointer ptr, const pointer newSize)
```
Resizes the block at `ptr` to `newSize` bytes and returns its (possibly new) address. Like `alloc`, it never returns the null address: a block the system cannot give stops the program as out of memory.

#### `free`
```fly
public void free(const pointer ptr, const pointer size)
```
Releases a block obtained from `alloc` or `realloc`. `size` is the size of the block.

#### `isNull`
```fly
public bool isNull(const pointer ptr)
```
Returns `true` when `ptr` is the null address.

---

### Bulk operations

```fly
public void copy(const pointer dst, const pointer src, const pointer size)
public void move(const pointer dst, const pointer src, const pointer size)
public void zero(const pointer dst, const pointer size)
public int compare(const pointer a, const pointer b, const pointer size)
```

- `copy` — copies `size` bytes; the ranges must not overlap (`memcpy`).
- `move` — copies `size` bytes; the ranges may overlap (`memmove`).
- `zero` — sets `size` bytes to zero.
- `compare` — compares `size` bytes; returns `0` when equal, otherwise a negative
  or positive value according to the first differing byte (`memcmp`).

---

### Typed reads

```fly
public byte readByte(const pointer ptr, const pointer offset)
public short readShort(const pointer ptr, const pointer offset)
public int readInt(const pointer ptr, const pointer offset)
public long readLong(const pointer ptr, const pointer offset)
public pointer readPtr(const pointer ptr, const pointer offset)
```
Read a value at `ptr + offset`. Offsets are in bytes. `readPtr` reads a
pointer-sized address, so an address stored in a buffer stays typed `pointer`
end to end.

### Typed writes

```fly
public void writeByte(const pointer ptr, const pointer offset, const byte val)
public void writeShort(const pointer ptr, const pointer offset, const short val)
public void writeInt(const pointer ptr, const pointer offset, const int val)
public void writeLong(const pointer ptr, const pointer offset, const long val)
public void writePtr(const pointer ptr, const pointer offset, const pointer val)
```

**Example:**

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

---

## fly.os.env

Process environment, command-line arguments, working directory, and process control.

```fly
import fly.os.env
```

The error enum of the module is `EnvError`. The functions that only describe the
host (`hostname`, `arch`, `kernel`, `kernelVersion`, `exePath`) do not fail: they
return an empty string when the system gives no answer.

### Types

```fly
public enum EnvError {
    NOT_SET = 1,   // get of a variable that is not set
    OTHER = 2      // the system refused: the message has its code
}
```

---

### Environment variables

#### `get`
```fly
public string get(const string key)
```
Returns the value of environment variable `key`. Fails with `EnvError.NOT_SET`
when the variable is not set (up to 0.20.0 it returned an empty string). Use
`find` when the variable may be missing.

#### `find`
```fly
public bool, string find(const string key)
```
Says whether environment variable `key` is set, and its value; `false` and `""`
when it is not. It never fails. (From 0.21.0.)

```fly
bool set = false
string home = ""
set, home = env.find("HOME")
if set == false {
    home = "/tmp"
}
```

#### `set`
```fly
public void set(const string key, const string value)
```
Sets `key` to `value`, overwriting any existing value. Fails with
`EnvError.OTHER` when the system refuses (an empty name, for instance).

#### `del`
```fly
public void del(const string key)
```
Removes `key` from the environment. No-op if not present: it does not fail. Named `del` from 0.15.0
(it was `delete`, a keyword from 0.15.0).

#### `all`
```fly
public List<string> all()
```
Returns all environment variables as `"KEY=VALUE"` strings. The caller deletes the list (up to 0.20.0 a `StringArray`, as for every list of strings of the library).

#### `allCount`
```fly
public pointer allCount()
```
Returns the number of environment variables currently set.

#### `expand`
```fly
public string expand(const string s)
```
Replaces `$VAR` and `${VAR}` references in `s` with their values. Unknown variables expand to an empty string. The result grows as needed, and a variable name may be of any length.

---

### Working directory

#### `cwdGet`
```fly
public string cwdGet()
```
Returns the current working directory path. Fails with `EnvError.OTHER` when the
system cannot give it (the directory was removed, for instance).

#### `cwdSet`
```fly
public void cwdSet(const string path)
```
Changes the current working directory to `path`. Fails with `EnvError.OTHER`
when the system refuses: `path` does not exist, is not a directory, or cannot
be entered. The message has the path and the system's code.

---

### Arguments & system info

#### `argsGet`
```fly
public List<string> argsGet()
```
Returns all command-line arguments (`args[0]` is the executable path), in UTF-8.
On Windows they are read from the process's command line as the Microsoft C
runtime splits it: spaces and tabs separate them outside quotes, a quoted span
keeps them, `\"` is a quote (from 0.16.0; up to 0.15.x a quote counted only at the
start of an argument and the text was read in the ANSI code page). The caller
deletes the list.

#### `argsCount`
```fly
public pointer argsCount()
```
Returns the number of command-line arguments (including `argv[0]`).

#### `hostname`
```fly
public string hostname()
```
Returns the system hostname, or an empty string on failure.

#### `osname`
```fly
public string osname()
```
Returns the OS name, e.g. `"linux"` or `"darwin"`.

#### `arch`
```fly
public string arch()
```
Returns the host CPU architecture, e.g. `"x86_64"` or `"aarch64"`. Empty string on failure.

#### `kernel` · `kernelVersion`
```fly
public string kernel()
public string kernelVersion()
```
`kernel` returns the kernel release (e.g. `"7.0.0-22-generic"`); `kernelVersion` returns the kernel's version banner. Empty string on failure.

#### `endianness`
```fly
public string endianness()
```
Returns `"little"` or `"big"`, the byte order of the host, determined at run time.

#### `platform`
```fly
public string platform()
```
Returns one line describing the host — OS, architecture, kernel release and version, hostname and byte order — as space-separated `key=value` fields. Built on the functions above.

#### `exePath`
```fly
public string exePath()
```
Returns the absolute path of the running executable, resolved independently of `argv[0]`. Empty string on failure. Since 0.22.0 it is the file itself on every system, not the link or junction the program was started through, and it stays the same if the link changes while the program runs; before, only Linux answered so. Prefer it to `argsGet()` index 0, which is the raw `argv[0]` and may be a bare name.

#### `exit`
```fly
public void exit(const int code)
```
Terminates the process with the given exit code. Never returns.

---

## fly.os.fs

File system operations.

```fly
import fly.os.fs
```

The error enum of the module is `FsError`, the same on every system: a missing
file is `NOT_FOUND` on Windows, Linux and macOS. An operation that cannot do its
work fails with the constant for the system's reason, and a message that names
the operation, the path and the system's own code:
`cannot write 'out/report.txt' (os error 3)`. Each entry below names the
constants a caller usually tells apart; any operation on a path can also fail
with `ACCESS_DENIED`, with `NOT_A_DIRECTORY` when a part of the path is a file,
and with `OTHER`. The questions `exists`, `isFile` and `isDir` answer a `bool`
and never fail.

```fly
handle {
    fs.dirCreate("out", 493)
}
if error {
    if error.code != FsError.ALREADY_EXISTS {
        fail error
    }
}
```

### Types

```fly
public enum FsError {
    NOT_FOUND = 1,         // no file or directory with that name, or one of its directories is missing
    ACCESS_DENIED = 2,     // the system does not allow it: permissions, a read-only file, a file in use
    ALREADY_EXISTS = 3,    // the name is already taken
    NOT_A_DIRECTORY = 4,   // a file where a directory is needed
    IS_A_DIRECTORY = 5,    // a directory where a file is needed
    NOT_EMPTY = 6,         // a directory that still has entries
    DISK_FULL = 7,         // no room left on the device
    OTHER = 8              // any other reason: the message has the system's code
}
```
`fly.os.io` fails with the same enum.

```fly
public class File {
    public long read(Buf buf, const ulong n)
    public long write(Buf buf, const ulong n)
    public long seekTo(const long offset, const int whence)
    public long seekPos()
    public void sync()
}
```
An open file, from `open`, `create`, `openOpts` or `tempFile`. **`delete` closes it.** `io.fileReader` and `io.fileWriter` make a `Reader` or a `Writer` of it.

Its bytes are the same on every system. Up to 0.20.0 a `File` was a struct with a descriptor, closed by `fs.close`, and on Windows its line endings were converted.

```fly
public struct Stat {
    ulong size
    ulong mtime_sec
    ulong mtime_nsec
    uint  mode
    int   is_file
    int   is_dir
    int   is_symlink
}
```
File metadata. Times are Unix epoch seconds/nanoseconds.

```fly
public struct DirEntry {
    string name
    Stat   stat
}
```
A single directory entry with its basename and metadata.

---

### Open

#### `open`
```fly
public File open(const string path)
```
Opens `path` for reading (`O_RDONLY`). Fails with `FsError.NOT_FOUND` when there
is no such file, with `ACCESS_DENIED` when the system does not allow it.

```fly
File f = fs.open("data.bin")
Reader r = io.fileReader(f)
// … read …
delete r
delete f
```

#### `create`
```fly
public File create(const string path)
```
Creates or truncates `path` for writing (`O_WRONLY|O_CREAT|O_TRUNC`, mode 0644).
Fails with `FsError.NOT_FOUND` when a directory of the path is missing, with
`ACCESS_DENIED` when the file cannot be written, with `IS_A_DIRECTORY` when
`path` is a directory.

#### `openOpts`
```fly
public File openOpts(const string path, const int flags, const int perm)
```
Opens `path` with explicit `flags` and permission bits (follow `open(2)` conventions).
Fails with an `FsError` as `open` and `create` do; with `ALREADY_EXISTS` when
the flags ask for a new file and the name is taken.

#### `read` · `write` · `sync`
```fly
public long read(Buf buf, const ulong n)      // methods of File
public long write(Buf buf, const ulong n)
public void sync()
```
`read` puts up to `n` bytes into `buf` and returns how many, `0` at the end of the
file. `write` sends the `n` bytes of `buf`, all of them, and returns `n`. `sync`
waits until what was written is on the disk. A failure is an `FsError` whose
message names the file: `cannot read 'data.bin' (os error 5)`.

---

### Read / write (path-based)

#### `read`
```fly
public fly.os.io.Buf read(const string path)
```
Reads the entire file at `path` into a heap-allocated `Buf`, which the caller
frees with `io.bufFree`. An empty file gives a `Buf` of size 0. Fails with
`FsError.NOT_FOUND` when the file is missing (up to 0.20.0 a missing file gave an
empty `Buf`), with `ACCESS_DENIED` when it cannot be read.

#### `readStr`
```fly
public string readStr(const string path)
```
Reads the entire file at `path` and returns its contents as a string; `""` for
an empty file. Fails with `FsError.NOT_FOUND` when the file is missing (up to
0.20.0 it returned `""`), with `IS_A_DIRECTORY` when `path` is a directory, with
`ACCESS_DENIED` when it cannot be read.

```fly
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

#### `write`
```fly
public void write(const string path, const fly.os.io.Buf data, const int perm)
```
Writes `data` to `path`, creating or truncating the file. Every byte is written,
or the call fails: with `FsError.NOT_FOUND` when a directory of the path is
missing, with `ACCESS_DENIED` when the file cannot be written, with `DISK_FULL`
when there is no room left. Up to 0.20.0 a refused or short write was silent.

#### `writeStr`
```fly
public void writeStr(const string path, const string content, const int perm)
```
Writes string `content` to `path`, creating or truncating the file. Fails as
`write` does.

#### `append`
```fly
public void append(const string path, const fly.os.io.Buf data, const int perm)
```
Appends `data` to `path`, creating the file if needed. Fails as `write` does.

#### `appendStr`
```fly
public void appendStr(const string path, const string content, const int perm)
```
Appends string `content` to `path`, creating the file if needed. Fails as
`write` does.

---

### Binary read / write

`readStr` and `writeStr` go through the platform CRT in **text mode**. On
Windows that means a read collapses `\r\n` into `\n` and stops at a `0x1A`
byte, and a write expands every `\n` into `\r\n`. For source text that is
harmless; for a tarball, an image or any other byte-exact payload it is silent
corruption. These two switch the descriptor to binary mode before a single byte
moves, and are ordinary text I/O on POSIX, where nothing is translated.

#### `readBytes`
```fly
public string readBytes(const string path)
```
Reads the whole file **verbatim** — no newline translation, no early stop at
`0x1A`. Empty when the file is empty. Fails with `FsError.NOT_FOUND` when the
file is missing (up to 0.20.0 it returned `""`).

#### `writeBytes`
```fly
public void writeBytes(const string path, const string content, const int perm)
```
Writes `content` verbatim, with no newline translation. Use this for any
payload that is not source text. Fails as `write` does.

---

### Seek

#### `seekTo`
```fly
public long seekTo(const long offset, const int whence)      // a method of File
```
Moves the file offset. `whence`: `0`=`SEEK_SET`, `1`=`SEEK_CUR`, `2`=`SEEK_END`. Returns the new offset.
Fails with an `FsError` when the system cannot move in the file (a pipe, an offset
before the start).

#### `seekPos`
```fly
public long seekPos()      // a method of File
```
Returns the current file offset (`SEEK_CUR` with offset 0).

---

### Metadata

#### `stat` / `lstat`
```fly
public Stat stat(const string path)
public Stat lstat(const string path)
```
`stat` follows symlinks; `lstat` reports the symlink itself. Both fail with
`FsError.NOT_FOUND` when `path` does not exist (up to 0.20.0 they returned a
`Stat` of zeros). To ask whether a path exists, use `exists`, `isFile` or `isDir`.

#### `size`
```fly
public ulong size(const string path)
```
Returns the byte size of the file. Fails with `FsError.NOT_FOUND` when the file
does not exist (up to 0.20.0 it returned `0`).

#### `exists`
```fly
public bool exists(const string path)
```
Returns `true` if `path` exists (any file type). It never fails.

#### `isFile` / `isDir`
```fly
public bool isFile(const string path)
public bool isDir(const string path)
```
`true` if `path` exists and is a regular file, or a directory (symlinks are
followed). They never fail: a path that does not exist is `false`.

---

### File operations

#### `truncate`
```fly
public void truncate(const string path, const long size)
```
Truncates the file to exactly `size` bytes (extends with null bytes if shorter).
Fails with `FsError.NOT_FOUND` when the file is missing, with `ACCESS_DENIED`
when it cannot be written.

#### `chmod`
```fly
public void chmod(const string path, const int mode)
```
Changes the permission bits of `path` (e.g. `0644` = `420`). Fails with
`FsError.NOT_FOUND` when `path` does not exist, with `ACCESS_DENIED` when the
system does not allow the change.

#### `del`
```fly
public void del(const string path)
```
Removes the file at `path`. Fails with `FsError.NOT_FOUND` when the file is
missing (up to 0.20.0 that was silent), with `IS_A_DIRECTORY` when `path` is a
directory (`dirDelete` removes one), with `ACCESS_DENIED` when the system does
not allow it. Named `del` from 0.15.0 (it was `delete`, a keyword from 0.15.0).

```fly
if fs.exists("build.lock") {
    fs.del("build.lock")
}
```

#### `copy`
```fly
public void copy(const string src, const string dst)
```
Copies the file at `src` to `dst` verbatim (creates or truncates `dst`, mode
0644). Fails with `FsError.NOT_FOUND` when `src` is missing or a directory of
`dst` is, and as `write` does for `dst`.

#### `move` / `rename`
```fly
public void move(const string src, const string dst)
public void rename(const string src, const string dst)
```
Renames `src` to `dst` (aliases for `rename(2)`). Fail with `FsError.NOT_FOUND`
when `src` is missing or a directory of `dst` is, with `ACCESS_DENIED` when the
system does not allow it. The message names `src`.

---

### Directory operations

#### `dirCreate`
```fly
public void dirCreate(const string path, const int perm)
```
Creates a single directory. Fails with `FsError.ALREADY_EXISTS` when the
directory is there already (up to 0.20.0 that was silent), with `NOT_FOUND` when
a parent is missing. `dirCreateAll` accepts the first and creates the second.

#### `dirCreateAll`
```fly
public void dirCreateAll(const string path, const int perm)
```
Creates `path` and all missing parent directories (`mkdir -p`). A directory
that exists is accepted. Fails with an `FsError` when `path` is not a directory
at the end: `NOT_A_DIRECTORY` or `ALREADY_EXISTS` when a file has one of the
names, `ACCESS_DENIED` when a directory cannot be created.

#### `dirDelete`
```fly
public void dirDelete(const string path)
```
Removes an empty directory. Fails with `FsError.NOT_EMPTY` when the directory
still has entries, with `NOT_FOUND` when it is missing.

#### `dirDeleteAll`
```fly
public void dirDeleteAll(const string path)
```
Removes `path` and all its contents recursively (`rm -rf`). A path that does
not exist is accepted: there is nothing to remove. Fails with an `FsError`
(usually `ACCESS_DENIED`) at the first entry that cannot be removed; what was
removed before it stays removed.

#### `dirRead`
```fly
public List<DirEntry> dirRead(const string path)
```
Returns all entries in the directory at `path`, without `.` and `..`, sorted by name byte by byte (`B.txt` before `a`, `a` before `a.txt`): the same directory comes back in the same order on every operating system. Up to 0.15.x the order was the one the operating system gave, which is not promised and could change from one run to the next. Fails with `FsError.NOT_FOUND` when `path` is missing (up to 0.20.0 it returned no entry), with `NOT_A_DIRECTORY` when it is a file.

The caller deletes the list:

```fly
List<DirEntry> entries = fs.dirRead("src")
for e in entries {
    io.printLn("{e.name} {e.stat.size}")
}
delete entries
```

---

### Symlinks & temporary files

#### `symlinkCreate`
```fly
public void symlinkCreate(const string target, const string link)
```
Creates a symbolic link `link` pointing to `target`. Fails with
`FsError.ALREADY_EXISTS` when the name `link` is taken, with `NOT_FOUND` when a
directory of `link` is missing, with `ACCESS_DENIED` when the system does not
allow links.

#### `symlinkRead`
```fly
public string symlinkRead(const string path)
```
Returns the target of the symbolic link at `path`. Fails with
`FsError.NOT_FOUND` when `path` does not exist, and with an `FsError` when it is
not a link.

#### `tempFile`
```fly
public string, File tempFile(const string dir, const string pattern)
```
Creates a temporary file in `dir` whose name begins with `pattern`. Returns the
path and an open `File`. It tries up to 10 000 names. Fails with
`FsError.ALREADY_EXISTS` when every one is taken, and at once with the system's
reason when the file cannot be created: `NOT_FOUND` for a missing directory,
`ACCESS_DENIED` without the permission. (Up to 0.20.0 it returned `""`.)

```fly
string name = ""
File f = null
name, f = fs.tempFile("/tmp", "report-")
delete f
```

#### `tempDir`
```fly
public string tempDir(const string dir, const string pattern)
```
Creates a temporary directory in `dir` whose name begins with `pattern`.
Returns its path. Fails as `tempFile` does.

---

## fly.os.io

Byte-stream I/O interfaces and utilities.

```fly
import fly.os.io
```

The module has no enum of its own: it fails with the `FsError` of `fly.os.fs`
(`import fly.os.fs.FsError`). A read or a write that the system refuses fails,
usually with `ACCESS_DENIED`, `DISK_FULL` or `OTHER`; the message has the
operation and the system's code, and the path when the `Reader` or the `Writer` is
over a `File`. The end of the data is not a failure: a read
returns `0`, and a line read returns `false`. The `print*` functions never fail.

### Types

```fly
public struct Buf {
    long  ptr
    ulong size
    ulong cap
}
```
A heap-allocated byte buffer. `ptr` points to the first byte; `size` is the number of valid bytes; `cap` is the total allocated capacity.

```fly
public interface Reader {
    long read(Buf buf, const ulong n)
    void close()
}
```
Sequential byte-stream source. `read` fills `buf` with up to `n` bytes and returns the count read; returns `0` at the end of the data. A read that the system refuses fails with an `FsError` (up to 0.20.0 it returned a negative count).

```fly
public interface Writer {
    long write(Buf buf, const ulong n)
    void flush()
    void close()
}
```
Sequential byte-stream sink. `write` sends the `n` bytes of `buf` and returns `n`. A write that the system refuses fails with an `FsError`; a `FileWriter` loops over short writes, and fails with `FsError.DISK_FULL` when a write makes no progress (up to 0.20.0 it returned `-1`).

```fly
public class FileReader : Reader { ... }
public class FileWriter : Writer { ... }
public class BufReader  : Reader { ... }
public class BufWriter  : Writer { ... }
```

---

### Constructor helpers

#### `fileReader` · `fileWriter`
```fly
public Reader fileReader(const File file)
public Writer fileWriter(const File file)
```
A `Reader` of `file`, or a `Writer` to it, from where the file is. The file stays
the caller's: `close` and `delete` of the reader leave it open, `delete` of the
file closes it. Delete both. Up to 0.20.0 they took a descriptor, and `close`
closed it.

#### `stdin` · `stdout` · `stderr`
```fly
public Reader stdin()
public Writer stdout()
public Writer stderr()
```
The three standard streams of the program (from 0.21.0). Delete the result; the
stream itself stays open. Their bytes go through as they are: on Windows the system
would otherwise read `\r\n` as `\n`, stop at a `0x1A` byte and write `\n` as `\r\n`,
which destroys a byte-exact protocol such as a `Content-Length:` framed stream.
After `stdout()` or `stderr()` the same holds for `print` and `printErr`. They take
the place of `setBinaryMode` and of the descriptors `0`, `1` and `2`.

#### `readerNew`
```fly
public BufReader readerNew(const Reader inner, const ulong cap)
```
Wraps `inner` in a `BufReader` with a `cap`-byte internal buffer (a `cap` of `0` is 4 KiB).

#### `writerNew`
```fly
public BufWriter writerNew(const Writer inner, const ulong cap)
```
Wraps `inner` in a `BufWriter` with a `cap`-byte internal buffer (a `cap` of `0` is 4 KiB).

---

### Buffered I/O

A `BufReader` / `BufWriter` is driven through the **free functions** below.

> Call these functions, not the methods of `BufReader`/`BufWriter` (`available()`, `refill()`, `bufAt()`, `takeByte()`, `flush()` …). Outside `fly.os.io`, a direct method call on these classes reads the wrong state; the functions, and calls through the `Reader`/`Writer` interfaces, are correct.

#### `bufRead`
```fly
public long bufRead(const BufReader r, Buf buf, const ulong n)
```
Reads up to `n` bytes from `r` into `buf`. Returns the number of bytes read, `0` at end of input. Fails with an `FsError` when the inner reader fails.

#### `bufReadLine`
```fly
public bool, string bufReadLine(const BufReader r)
```
Reads one line: `true` and the line **without** the trailing LF; a trailing CR is dropped too, so CRLF input works. `false` and `""` when there is no more line. An empty line is `true` and `""`, so the two are told apart (up to 0.20.0 the result was a `string`, `""` at the end). A line may be longer than the buffer. Fails with an `FsError` when a read fails.

```fly
bool more = false
string line = ""
more, line = io.bufReadLine(r)
while more {
    io.printLn(line)
    more, line = io.bufReadLine(r)
}
```

#### `peek`
```fly
public Buf peek(const BufReader r, const ulong n)
```
Returns up to `n` buffered bytes **without consuming them**. The returned `Buf` borrows the reader's storage: it is valid only until the next read, `fill` or close, and must not be freed. A short result is normal; size `0` means end of input.

#### `fill`
```fly
public void fill(const BufReader r)
```
Refills the internal buffer from the inner reader once every buffered byte has been consumed. Does nothing while data is still pending.

#### `bufAvailable`
```fly
public ulong bufAvailable(const BufReader r)
```
Returns the number of bytes buffered and not yet consumed.

#### `bufClose`
```fly
public void bufClose(const BufReader r)
```
Releases the read-ahead buffer and closes the inner reader.

#### `bufWrite`
```fly
public void bufWrite(const BufWriter w, Buf buf)
```
Writes the valid bytes of `buf` into `w`, flushing to the inner writer as the internal buffer fills. Fails with an `FsError` when the inner writer fails.

#### `bufFlush`
```fly
public void bufFlush(const BufWriter w)
```
Drains the internal buffer into the inner writer. Fails with an `FsError` when the inner writer fails.

#### `bufWriterClose`
```fly
public void bufWriterClose(const BufWriter w)
```
Flushes anything pending, releases the buffer and closes the inner writer. When the pending bytes cannot be written it fails with an `FsError`; the buffer is released and the inner writer closed all the same. From 0.16.0 a `BufWriter` that is deleted — or released at the end of `main` because nobody deleted it — still holding bytes does the same (its destructor closes it); up to 0.15.x those bytes were lost.

#### `writeNL`
```fly
public void writeNL(const Writer w)
```
Writes a single newline byte (`0x0A`) to `w`. From 0.15.0 a string literal can hold it too (`"\n"`); up to 0.14.x literals were raw and this function was the only way.

---

### Read utilities

#### `readAll`
```fly
public Buf readAll(const Reader r)
```
Reads from `r` until EOF and returns all data in a freshly allocated `Buf`. A read that fails fails `readAll` with the same `FsError`, and there is nothing left to free (up to 0.20.0 a failed read ended the loop like EOF did).

#### `bufFree`
```fly
public void bufFree(const Buf b)
```
Releases a `Buf`'s memory and empties it, so a second call is harmless. Every `Buf` returned by `readAll`, `readExact`, `peek` or `fs.read` owns its bytes.

`close` (or `bufClose` / `bufWriterClose`) gives back the internal buffer and the descriptor; the `Reader`, `Writer`, `BufReader` or `BufWriter` **object** itself goes with `delete` (from 0.15.0), and one never deleted is reported and released at the end of `main` (from 0.16.0).

#### `readLine`
```fly
public bool, string readLine(const Reader r)
```
Reads bytes until `'\n'` or the end of the data: `true` and the line (without
the trailing newline), or `false` and `""` when there is no more line. An empty
line is `true` and `""`; a last line without a newline is `true` and its text.
Up to 0.20.0 the result was a `string`, and `""` meant both an empty line and
the end. Fails with an `FsError` when a read fails.

```fly
bool more = false
string line = ""
more, line = io.readLine(r)
```

#### `readExact`
```fly
public Buf readExact(const Reader r, const ulong n)
```
Reads **exactly** `n` bytes, looping over short reads.

Neither `readAll` nor a bare read can frame a length-delimited message on a
stream that never ends: `readAll` waits for EOF, and a read is allowed to return
fewer bytes than asked for. The returned `Buf`'s `size` tells whether the data
ended first: a size below `n` means the end arrived before `n` bytes, and a size
of `0` with `n > 0` means the stream was already finished. A read that fails
fails `readExact` with the same `FsError`, and there is nothing left to free.

#### `readLines`
```fly
public List<string> readLines(const Reader r)
```
Reads all lines from `r` until EOF, without the trailing newlines. The caller
deletes the list. A read that fails fails `readLines` with the same
`FsError`, and there is nothing left to free.

---

### Write utilities

#### `writeAll`
```fly
public void writeAll(const Writer w, Buf buf)
```
Writes all bytes of `buf` to `w`. A write that fails fails `writeAll` with the
same `FsError` (up to 0.20.0 it returned a `bool`).

#### `writeString`
```fly
public void writeString(const Writer w, const string s)
```
Writes the bytes of string `s` to `w`. A write that fails fails `writeString`
with the same `FsError` (up to 0.20.0 it returned a `bool`).

---

### Copy utilities

#### `copy`
```fly
public long copy(const Reader src, const Writer dst)
```
Copies all bytes from `src` to `dst` until EOF. Returns the total byte count.
A read or a write that fails fails `copy` with the same `FsError` (up to 0.20.0
the copy stopped there and returned the count so far).

#### `copyN`
```fly
public long copyN(const Reader src, const Writer dst, const ulong n)
```
Copies at most `n` bytes from `src` to `dst`. Returns the actual count. Fails as
`copy` does.

#### `pipe`
```fly
public long pipe(const Reader pipe_r, const Writer pipe_w)
```
Alias for `copy`.

---

### Console output

#### `print` / `printLn`
```fly
public void print(const string s)
public void printLn(const string s)
```
Write `s` to stdout. `printLn` appends a newline. They never fail: a closed or
full stdout is ignored.

#### `printErr` / `printErrLn`
```fly
public void printErr(const string s)
public void printErrLn(const string s)
```
Write `s` to stderr. `printErrLn` appends a newline. They never fail.

**Example:**

```fly
import fly.os.fs
import fly.os.fs.File
import fly.os.io
import fly.os.io.Reader

void main() {
    File f = fs.open("notes.txt")   // fails with FsError.NOT_FOUND when missing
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

---

## fly.os.path

Path manipulation utilities.

```fly
import fly.os.path
```

**Separators.** Every function writes the paths it returns with `/`, on every
system. On Windows it also reads `\` as a separator, so a path the system gives
(`C:\proj\app`) and one a program writes (`../greet`) are handled alike, and a
drive (`C:/`) or a network path (`//server/share`) is a root that `..` does not
climb above. On Linux and macOS `\` is an ordinary character of a name: `a\b`
is one file name. Windows accepts `/` in every path.

| On Windows | Gives |
|---|---|
| `absolute("../greet")`, working directory `C:\proj\app` | `C:/proj/greet` |
| `normalize("C:\proj\app\..\greet")` | `C:/proj/greet` |
| `basename("C:\proj\app")` | `app` |
| `dirname("C:\x")` | `C:/` |
| `rel("C:\proj", "C:\proj\app")` | `app` |

Before 0.16.0 only `dirname` and `isAbsolute` read `\`, and the other functions
took a whole `C:\proj\app` as one component.

The error enum of the module is `PathError`. Only `rel` fails with it; the other
functions work on the strings and do not fail.

```fly
public enum PathError {
    NO_RELATIVE_PATH = 1   // rel of two paths with no relative path between them
}
```

### Composition

#### `join`
```fly
public string join(const string base, const string comp)
```
Joins `base` and `comp` with exactly one `/` separator: every trailing `/` of
`base` and leading `/` of `comp` is dropped, so `join("a/", "/b")` is `"a/b"`
(before 0.16.0 it was `"a//b"`). An empty `base` gives `comp`.

#### `joinN`
```fly
public string joinN(const List<string> parts)
```
Joins the segments of `parts` left to right with `join`: `joinN` of `{"a", "b", "c"}` is `join(join("a", "b"), "c")`. An empty list gives `""`.

#### `absolute`
```fly
public string absolute(const string path)
```
Returns the absolute form of `path` (resolves relative to the current working directory).

#### `normalize`
```fly
public string normalize(const string path)
```
Resolves `.` and `..` components and removes duplicate separators. A `..` a RELATIVE path cannot resolve is kept (`"../a"` stays `"../a"`, `"a/../../b"` becomes `"../b"`); at the root of an absolute path it is dropped (`"/../a"` is `"/a"`).

#### `normalizeInPlace`
```fly
public void normalizeInPlace(string path)
```
Normalizes `path` in place (modifies the string directly).

#### `rel`
```fly
public string rel(const string base, const string target)
```
Returns the relative path from `base` to `target`. Both are normalized first, and `"."` counts as the empty relative path, so `rel(".", "a")` is `"a"`.

Where the strings alone cannot give the answer, `rel` fails with
`PathError.NO_RELATIVE_PATH` (up to 0.20.0 the code was a bare `1`): the
two paths have different roots (an absolute and a relative path, or two Windows
drives: `rel("C:/a", "D:/b")`), or reaching `target` climbs out of a `..` of
`base` (`rel("../a", "b")` would need the name of the directory `..` is). A `..`
both share is fine: `rel("../a", "../b")` is `"../b"`. Before 0.16.0 these gave
`"../../D:/b"` and `"../../b"`.

```fly
string r = ""
handle {
    r = path.rel(base, target)
}
if error {
    if error.code == PathError.NO_RELATIVE_PATH {
        r = path.absolute(target)
    } else {
        fail error
    }
}
```

---

### Decomposition

#### `basename`
```fly
public string basename(const string path)
```
Returns the last path component (filename with extension).

#### `dirname`
```fly
public string dirname(const string path)
```
Returns all but the last path component.

#### `ext`
```fly
public string ext(const string path)
```
Returns the file extension including the leading dot, or an empty string. A dot that STARTS the basename marks a hidden file rather than an extension, so `ext(".bashrc")` is empty and `stem(".bashrc")` is `".bashrc"`.

#### `stem`
```fly
public string stem(const string path)
```
Returns the filename without extension.

#### `split`
```fly
public string, string split(const string path)
```
Returns `(dirname, basename)` as two values.

#### `splitExt`
```fly
public string, string splitExt(const string path)
```
Returns `(stem, ext)` as two values.

#### `comp`
```fly
public List<string> comp(const string path)
```
Returns all path components: a leading `/` is skipped, consecutive ones count as one. The caller deletes the list.

#### `compCount`
```fly
public int compCount(const string path)
```
Returns the number of path components.

#### `sep`
```fly
public byte sep()
```
Returns the separator the functions of `fly.os.path` write: `/`, on every system.

---

### Predicates

#### `isAbsolute` / `isRelative`
```fly
public bool isAbsolute(const string path)
public bool isRelative(const string path)
```
A path is absolute when it starts with `/` or with a drive (`C:`, `C:/...`),
and on Windows also with `\`.

#### `isFile` / `isDir` / `isSym`
```fly
public bool isFile(const string path)
public bool isDir(const string path)
public bool isSym(const string path)
```

---

### Glob & pattern matching

#### `glob`
```fly
public List<string> glob(const string pattern)
```
Returns all paths matching the glob `pattern`. The caller deletes the list.

#### `globCount`
```fly
public int globCount(const string pattern)
```
Returns the count of paths matching `pattern`.

#### `match`
```fly
public bool match(const string pattern, const string name)
```
Returns `true` if `name` matches the glob `pattern`.

---

## fly.os.proc

Run other programs.

```fly
import fly.os.proc
```

```fly
int code = proc.run("git", {"fetch"})
Output o = proc.capture("git", {"status", "-s"})     // o.code, o.out, o.err
```

**No shell is involved**: each argument reaches the program as it is given, on
every system, and needs no quoting. On Windows the program and the arguments make
one command line, at most 32767 characters.

From 0.21.0 (fly-lang/fly#484) the arguments are strings and what a program writes
is kept in memory. Up to 0.20.0 they were a hand-made list and a file: see
[From 0.20 to 0.21](#from-0-20-to-0-21).

A program that cannot be started is a failure, `ProcError.NOT_STARTED`; the exit
code of a program that ran is a result, whatever it is.

```fly
public enum ProcError {
    NOT_STARTED = 1,   // no such program, not a program, a directory or a file that cannot be used, the system refused
    OTHER = 2,         // any other reason
    TIMED_OUT = 3,     // the time given to it ran out: it was stopped
    TOO_LARGE = 4      // it wrote more than maxOutput: it was stopped
}
```

**Which program starts** (from 0.20.0, the same on every system): a name with a
directory part (`./tool`, `bin/tool`, `/usr/bin/git`) is that file. A **bare name**
is searched in the directories of `PATH`, in order, and **only there**:

```fly
proc.run("git")            // the git that PATH holds
proc.run("hello")          // fails with ProcError.NOT_STARTED, even with a hello in the current directory
proc.run("./hello")        // the hello of the current directory
```

So a `git` left in the current directory never starts in place of the installed
one. On Windows the search adds `.exe` to the name. On Linux and macOS a file
without an execute permission is skipped, and an empty `PATH` is `/usr/bin:/bin`.

### Running to the end

#### `run`
```fly
public int run(const string program)
public int run(const string program, const string[] args)
public int run(const string program, const List<string> args)
public int run(const Command c)
```
Runs a program and waits for it. It reads the input and writes to the output of
this one. Returns its exit code: 0 to 255 on Linux and macOS, `128 + signal` when a
signal ended it; on Windows any number, the code of the exception for a crash.

#### `capture`
```fly
public Output capture(const string program)
public Output capture(const string program, const string[] args)
public Output capture(const string program, const List<string> args)
public Output capture(const Command c)
```
```fly
public struct Output {
    int code
    string out
    string err
}
```
Runs a program, waits for it, and gives what it wrote. Its output and its errors
are read together, so a program that fills both never stops.

It ends when the output does: a program left behind in the background, that still
holds the output, is waited for.

#### `Command`
```fly
public struct Command {
    string program
    List<string> args            // null for none
    string cwd                   // the directory it runs in; "" for the one of this program
    Map<string, string> env      // variables to add or change; null for none
    bool clearEnv                // only the variables of `env`
    string input                 // what it reads; "" leaves it the input of this program
    string outFile               // its output goes to this file, created or emptied
    string errFile               // its errors; the same file as outFile keeps the order
    int timeoutMs                // past it the program is stopped; 0 for no limit
    int maxOutput = 67108864     // the most that is kept of what it writes
}
```
A program and how to run it. It is only data: the list and the map stay yours to
delete. `program`, `outFile` and `errFile` are found from the directory of **this**
program, not from `cwd`.

Past `timeoutMs` the program is stopped, with every program it started, and the
call fails with `ProcError.TIMED_OUT`; past `maxOutput`, with
`ProcError.TOO_LARGE`. On Linux and macOS a program that cut itself off from its
parent, as a daemon does, is not found and goes on.

```fly
import fly.data.List
import fly.os.io
import fly.os.proc
import fly.os.proc.Command
import fly.os.proc.Output

void main() {
    Command c = {program = "git", cwd = "/srv/repo", timeoutMs = 10000}
    c.args = new List<string>()
    c.args.add("gc")
    handle {
        Output o = proc.capture(c)
        io.printLn("{o.code}: {o.err}")
    }
    if error {
        io.printErrLn(error.message)      // 'git' did not end in 10000 ms
    }
    delete c.args
}
```

### A program that runs meanwhile

#### `Process`
```fly
public class Process

public Process(const Command c)
public Process(const string program, const string[] args)
public void write(const string text)
public void closeInput()
public bool, string readLine()
public bool, string readErrLine()
public int wait()
public void kill()
public void detach()
```
Starts a program and goes on. Its input is written here, and its output and its
errors are read here, unless the `Command` gives them a file.

- `write` gives it text to read, `closeInput` says there is no more. `write` fails
  when the program reads no more.
- `readLine` waits for the next line and gives it without the line break; `false`
  when none is left. `readErrLine` does the same for the errors. What is not read
  is kept, at most `maxOutput` bytes.
- `wait` closes the input, waits for the end and gives the exit code. What the
  program wrote can still be read.
- `kill` stops it at once, with every program it started.
- `delete` does the same if it still runs. After `detach` it leaves it running:
  give it files for what it writes, since its pipes are closed.
- `timeoutMs` counts from the start.

```fly
import fly.os.io
import fly.os.proc.Process

void main() {
    string[] args = {"-l"}
    Process bc = new Process("bc", args)
    bc.write("2^64\n")
    string answer = ""
    _, answer = bc.readLine()
    io.printLn(answer)          // 18446744073709551616
    delete bc
}
```

#### `waitAny`
```fly
public pointer waitAny(const List<Process> processes)
```
Waits for the first of these programs to end, and gives its index in the list:
`wait()` of it then gives its code. Take it out of the list before the next call.
Only these are waited for; an empty list fails with `ProcError.OTHER`.

#### `cpuCount`
```fly
public int cpuCount()
```
The processors this process may run on, at least 1 (from 0.19.0): on Linux
those of its affinity mask (`taskset`, a container's CPU set), on macOS those
online, on Windows those of every processor group.

---

## fly.os.time

Wall clock, monotonic clock, durations, and date formatting.

```fly
import fly.os.time
```

### Types

```fly
public struct Time {
    long sec
    long nsec
}
```
An absolute point in time (seconds + nanoseconds since the Unix epoch). Negative values represent times before 1970.

```fly
public struct Duration {
    long nsec
}
```
An elapsed time interval stored as a nanosecond count.

```fly
public enum TimeError {
    BAD_FORMAT = 1,  // parse of a text that does not match its pattern
    NO_ZONE = 2      // a time zone that does not exist, or a system without the data of the zones
}
```
The error enum of the module.

---

### Current time

#### `now`
```fly
public Time now()
```
Returns the current wall-clock time (UTC, Unix epoch).

#### `monotonic`
```fly
public Time monotonic()
```
Returns the current monotonic clock value. Use for measuring elapsed time.

#### `nowSec`
```fly
public long nowSec()
```
Returns the current Unix timestamp in seconds.

---

### Arithmetic

#### `since`
```fly
public Duration since(Time t)
```
Returns the `Duration` elapsed since `t` (i.e., `now − t`).

#### `diff`
```fly
public Duration diff(Time a, Time b)
```
Returns `b − a`. Negative if `b` is before `a`.

#### `add`
```fly
public Time add(Time t, Duration d)
```
Returns `t` advanced by duration `d`.

#### `compare`
```fly
public int compare(Time a, Time b)
```
Returns `-1` if `a < b`, `0` if equal, `1` if `a > b`.

---

### Conversions

#### `unix` / `unixNano`
```fly
public long unix(Time t)
public long unixNano(Time t)
```
Returns the Unix timestamp in seconds or nanoseconds.

#### `fromUnix` / `fromUnixNano`
```fly
public Time fromUnix(const long sec)
public Time fromUnixNano(const long nsec)
```
Constructs a `Time` from a Unix timestamp.

---

### Duration helpers

#### `durationSecs` / `durationMillis` / `durationMicros`
```fly
public long durationSecs(Duration d)
public long durationMillis(Duration d)
public long durationMicros(Duration d)
```
Returns the duration as seconds, milliseconds, or microseconds.

#### `durationFormat`
```fly
public string durationFormat(Duration d)
```
Returns a human-readable string such as `"1h2m3s"`.

#### `durationFormatNsec`
```fly
public string durationFormatNsec(const long nsec)
```
Same as `durationFormat` but takes a raw nanosecond count.

---

### Formatting & parsing

A pattern writes the reference time, Mon Jan 2 2006 15:04:05 -07:00, as the text
should be:

| Token | Meaning |
|---|---|
| `2006` | 4-digit year |
| `01` | month (zero-padded) |
| `02` | day (zero-padded) |
| `15` | hour (24 h) |
| `04` | minute |
| `05` | second |
| `-07:00` | the offset from UTC, `+02:00` (from 0.21.0) |

Everything else stands for itself.

#### `format`
```fly
public string format(const Time t, const string pattern)
public string format(const Time t, const string pattern, const Zone zone)
public string formatSec(const long sec, const string pattern)
```
Writes a time in UTC, or on the clocks of a time zone. `formatSec` takes the seconds
since 1970. Times before 1970 are right from 0.21.0; up to 0.20.0 they were not.

#### `parse`
```fly
public Time parse(const string s, const string pattern)
public Time parse(const string s, const string pattern, const Zone zone)
public long parseToSec(const string s, const string pattern)
```
Reads a time in UTC, or on the clocks of a time zone. A field the pattern does not
have is that of 1970-01-01 00:00:00. With `-07:00` in the pattern the offset is the
one in the text.

Fails with `TimeError.BAD_FORMAT` unless `s` is what `pattern` describes: digits
where the pattern has a token, the pattern's own character everywhere else, and
nothing after it. From 0.23.0 the date must also exist: a month from 1 to 12, a day
of that month, an hour up to 23, minutes and seconds up to 59, an offset up to
23:59; `2026-02-30` used to be read as 2 March (fly-lang/fly#491).

```fly
Time t = time.parse("2026-03-09 14:05:00", "2006-01-02 15:04:05")
t = time.parse("09/03/2026", "2006-01-02")   // fails with TimeError.BAD_FORMAT
```

A time zone has two special hours a year. One the clocks show twice, when they go
back, is the first of the two; one they skip, when they go forward, moves forward as
they do: in Rome 02:30 of 29 March 2026 is 03:30.

---

### Time zones

From 0.21.0 (fly-lang/fly#485). The rules are those of the system, which keeps them
up to date: `/usr/share/zoneinfo` on Linux and macOS, `icu.dll` on Windows 10
version 1903 and later. Two systems with a different version of the database can
differ on the years to come.

```fly
import fly.os.io
import fly.os.time
import fly.os.time.Time
import fly.os.time.Zone

void main() {
    Zone rome = time.zone("Europe/Rome")
    Time t = time.parse("2026-07-01 09:00", "2006-01-02 15:04", rome)
    io.printLn(time.format(t, "2006-01-02 15:04 -07:00"))           // 2026-07-01 07:00 +00:00
    io.printLn(time.format(t, "15:04", time.zone("Asia/Tokyo")))    // 16:00
    io.printLn(time.format(time.now(), "15:04", time.localZone()))
}
```

#### `zone` · `localZone` · `utc`
```fly
public Zone zone(const string name)
public Zone localZone()
public Zone utc()
```
`zone` gives the zone with a name of the IANA database, `localZone` the one this
system is set to. On Linux and macOS the variable `TZ` comes first, a name or a rule
(`CET-1CEST,M3.5.0,M10.5.0/3`), and a system that is set to none is on UTC. `utc`
needs no data. A name that does not exist, and a system without data, fail with
`TimeError.NO_ZONE`. So do, from 0.23.0, a rule with an offset past 24 hours or the
time of a change past 167 hours, and a zone file whose changes go back in time:
their table would give wrong offsets (fly-lang/fly#491).

A `Zone` is a struct: only data, nothing to delete. `zone.name` is its name. Making
one reads the rules: keep it, rather than asking for it at each use.

#### `offset`
```fly
public int offset(const Zone zone, const Time t)
```
How many seconds the clocks of the zone are ahead of UTC at that instant: 7200 in
Rome in summer, -18000 in New York in winter.

---

### Sleep

#### `sleep`
```fly
public void sleep(Duration d)
```
Suspends execution for at least the duration `d`. Returns immediately if `d ≤ 0`.

**Example:**

```fly
import fly.os.time

void main() {
    Time t0 = time.now()
    Duration ms100 = new Duration()
    ms100.nsec = 100000000
    time.sleep(ms100)
    Duration elapsed = time.since(t0)
    string s = time.durationFormat(elapsed)   // e.g. "100ms"
}
```

---

## fly.sync

Threads and what they share: `spawn` and `Thread`, `Group`, `Mutex`, `RWMutex`, `Channel<T>`, `Once`, `Semaphore`, `Condition`, `AtomicInt` and `AtomicLong` (0.19.0, fly-lang/fly#208). Up to 0.18.0 the module had `spawnThread`, which took the address of a C function, and structs used through free functions (`newMutex`, `mutexLock`, `wgAdd`…): all removed.

```fly
import fly.sync
```

The error enum of the module is `SyncError` (from 0.21.0; up to 0.20.0 these failures had the bare code `1`). The failure of a thread's body is not a `SyncError`: `join` and `wait` fail with the body's own failure.

```fly
public enum SyncError {
    NOT_STARTED = 1,     // the system could not start a thread
    CLOSED = 2,          // send on a closed channel
    BAD_ARGUMENT = 3,    // a value that cannot be: a negative capacity, a negative count
    THREAD_FAILED = 4,   // the body of a thread failed, and its own failure could not be carried over
    NOT_SUPPORTED = 5    // the system does not have what was asked for
}
```

**What a thread may touch.** Anything can be passed to a thread, by capturing it in the body. Strings, arrays and closures are safe to share: their reference counts become atomic when the program starts its first thread, and stay plain before, so a program with one thread pays nothing. Everything else is the program's to protect: two threads that write the same object, array element or container without a lock are a data race, and the language does not check it. **No std type locks itself** (`List`, `Map`, `Deque`, readers and writers, a `string` variable that two threads assign): share them under a `Mutex` or an `RWMutex`, or pass values through a `Channel`. The types of this module are the exception: every method of `Mutex`, `RWMutex`, `Channel`, `Once`, `Semaphore`, `Condition`, `AtomicInt` and `AtomicLong` may be called by any thread at any time. A `Thread` and a `Group` belong to the thread that uses them.

### spawn and Thread

```fly
public Thread spawn(const (void)() body)
public Thread spawn(const (void)() body, const ulong stack)

public class Thread {
    public void join()
}
```

`spawn` starts `body` in a new thread and returns at once. The thread's stack reserves 8 MiB, the main thread's stack on every platform, or `stack` bytes rounded up to a multiple of 64 KiB; the memory is taken as the thread uses it. `spawn` fails with `SyncError.NOT_STARTED` when the system cannot start a thread.

```fly
sync.Thread t = sync.spawn(() {
    io.printLn("in a thread")
})
t.join()
delete t
```

- **`join()`** waits until the body has returned. A failure of the body becomes the failure of `join`: its code, its message and what was attached to it. Only when that failure cannot be carried over does `join` fail with `SyncError.THREAD_FAILED`. A second `join` returns at once.
- **A `Thread` deleted without `join`** leaves its thread running. If that thread's body then fails, the program stops with the failure, as a failure nobody handles stops `main`: a failure is never lost.
- **The end of `main`** waits for every thread still running, then releases the objects. A function marked [`wait`](@/docs/0.23.0/Fly-Language-Reference.md#functions-that-wait-for-their-threads-wait) does the same for the threads started during one call.
- A thread started inside a `wipe` call does not belong to it (see the Language Reference).

---

### Group

```fly
public class Group {
    public Group()
    public void spawn(const (void)() body)
    public void spawn(const (void)() body, const ulong stack)
    public void wait()
}
```

Threads started together and waited for together. `wait()` returns when every thread of the group has ended; when bodies failed it fails with the first failure, in the order the threads were started, and the others are attached to it (`  also: error …` when `main` reports them). `Group.spawn` fails with `SyncError.NOT_STARTED` as `spawn` does. After `wait` the group is empty and can start threads again. A group deleted with threads nobody waited for leaves them running, as a `Thread` deleted without `join`.

```fly
sync.Group g = new sync.Group()
for i in 0..3 {
    g.spawn(() {
        work(i)
    })
}
g.wait()
delete g
```

---

### Mutex

```fly
public class Mutex {
    public Mutex()
    public void lock()
    public void unlock()
    public bool tryLock()
    public void with(const (void)() body)
}
```

A lock: one thread holds it at a time. It protects nothing by itself; the program takes it around the data several threads use. `tryLock` is false when another thread holds the mutex. `with` runs `body` holding the mutex and gives it back when the body returns and when it fails; a failure of the body then goes on as the failure of `with`.

```fly
m.with(() {
    total.n = total.n + 1
})
```

---

### RWMutex

```fly
public class RWMutex {
    public RWMutex()
    public void readLock()
    public void readUnlock()
    public void writeLock()
    public void writeUnlock()
    public void withRead(const (void)() body)
    public void withWrite(const (void)() body)
}
```

A lock with two ways in: any number of readers together, or one writer alone. For data read often and written seldom; a `Mutex` is enough otherwise. `withRead` and `withWrite` give the lock back when the body fails, as `Mutex.with`.

---

### Channel

```fly
public class Channel<T> : Iterable<T> {
    public Channel(const long capacity)
    public void send(const T v)
    public bool, T receive()
    public void close()
    public Iterator<T> iterator()
}
```

A queue between threads, of any `T`. The capacity is always given: `send` waits while the channel holds `capacity` values, `receive` waits while it is empty. Capacity 0 is a rendezvous: `send` returns when a receiver has taken the value. There is no channel without a limit. A negative capacity fails with `SyncError.BAD_ARGUMENT`.

- `send` fails with `SyncError.CLOSED` on a closed channel.
- `receive` gives `true` and the oldest value, or `false` and the zero value of `T` once the channel is closed and empty. The end of a channel is not a failure.
- `close` lets the values still inside be received and wakes every waiting thread.
- `for v in ch` receives until the channel is closed and empty.

```fly
sync.Channel<int> ch = new sync.Channel<int>(8)
sync.Thread producer = sync.spawn(() {
    for i in 1..100 {
        ch.send(i)
    }
    ch.close()
})
for v in ch {
    io.printLn("{v}")
}
producer.join()
```

---

### Once

```fly
public class Once {
    public Once()
    public void run(const (void)() body)
}
```

`run` runs `body` if no call has run it to its end yet; a thread that arrives while it runs waits for it. A body that fails is the failure of that call and does not count as done: the next call runs it again.

---

### Semaphore

```fly
public class Semaphore {
    public Semaphore(const int permits)
    public void acquire()
    public void release()
    public bool tryAcquire()
    public void with(const (void)() body)
}
```

A count of permits. `acquire` takes one, waiting while there is none; `release` gives one back; `tryAcquire` is false when there is none. `with` holds a permit around `body` and gives it back when the body fails too. A negative count of permits fails with `SyncError.BAD_ARGUMENT`.

---

### Condition

```fly
public class Condition {
    public Condition(const Mutex m)
    public void wait()
    public void signal()
    public void broadcast()
}
```

A place to sleep until another thread says the data changed. It belongs to the `Mutex` that protects that data. `wait` is called holding the mutex: it gives the mutex back, sleeps until a `signal` (one waiting thread wakes) or a `broadcast` (all of them), and takes the mutex again. Call it in a loop that tests the data again, since a thread may wake with nothing changed. Deleting a `Condition` leaves its mutex.

```fly
m.lock()
while queue.isEmpty() {
    ready.wait()
}
Job j = queue.dequeue()
m.unlock()
```

---

### AtomicInt and AtomicLong

```fly
public class AtomicInt {
    public AtomicInt(const int value)
    public int  get()
    public void set(const int value)
    public int  add(const int delta)
    public bool compareAndSet(const int expected, const int desired)
}
```

A number several threads read and change with no lock: every operation happens whole. `add` returns the new value; `compareAndSet` puts `desired` only if the value is `expected` and says whether it did. `AtomicLong` is the same over `long`.

---

## fly.data

Generic containers. Every container is a generic **class**: it lives on the
heap and is released with `delete`, whose destructor releases its elements and
its storage. Up to 0.16.0 a container also had a `free()` method; it is gone:
`clear()` empties a container, `delete` releases it.

```fly
import fly.data.List     // one class by name …
import fly.data.Map
import fly.data.*        // … or all of them
```

The error enum of the module is `DataError` (`import fly.data.DataError`). An
index out of range is `RuntimeError.INDEX`, as in an array, and a container
changed while it is walked is `RuntimeError.CONTAINER_CHANGED`.

```fly
public enum DataError {
    NO_KEY = 1,   // get of a key that is not in a Map or a Tree
    EMPTY = 2     // pop, dequeue or peek on an empty container
}
```

| Class | Structure | Complexity |
|---|---|---|
| `List<T>` | growable contiguous array | append O(1) amortised, index O(1), insert/remove/has O(n), sort O(n log n) |
| `Stack<T>` | growable array, LIFO | push/pop O(1) amortised |
| `Queue<T>` | ring buffer, FIFO | enqueue/dequeue O(1) amortised |
| `Deque<T>` | ring buffer, both ends | push/pop at either end O(1) amortised, has O(n) |
| `Set<T>` | hash set, open addressing | add/has/remove O(1) average |
| `Map<K, V>` | hash map, open addressing | put/get/has/find/remove O(1) average |
| `Tree<K, V>` | AVL tree, ordered by key | put/get/has/find/remove O(log n) |
| `Wrapper<T>` | single-value holder | — |

### Rules common to all containers

**Ownership.** What a container does with an element depends on the element type:

| Element type | On insert | On remove / `clear` / `delete` |
|---|---|---|
| `string` | the container stores one more **reference** to the string (a copy up to 0.16.0); `get` and the like hand out one more reference | the reference is released |
| numbers, `bool`, enums | copied by value | nothing to release |
| structs | the container stores its **own copy**, member by member (strings and arrays one more reference); `get` and the like hand out a copy (from 0.16.0) | the copy's members are released |
| arrays | one more **reference** to the array (from 0.16.0, fly-lang/fly#343: `List<int[]>`, `Map<string, int[]>`); `get` and the like hand out one more reference | the reference is released |
| class instances | the **reference** is stored | nothing — the object stays yours to `delete` |

**Sizes and indices are `pointer`**, the pointer-width unsigned integer. A
negative index cannot exist.

**A missing element is a failure (from 0.21.0).** Up to 0.20.0 these cases
returned the zero value of the element type, or did nothing.

| Operation | Fails with | Message |
|---|---|---|
| `List.get`, `set`, `remove` with an index that is not below `size()`; `List.insert` with an index above `size()` | `RuntimeError.INDEX` | `index out of range` |
| `Map.get`, `Tree.get` of a key that is not there | `DataError.NO_KEY` | `no such key` |
| `Stack.pop`, `peek`; `Queue.dequeue`, `peek`; `Deque.popFront`, `popBack`, `peekFront`, `peekBack` on an empty container | `DataError.EMPTY` | `empty container` |

Test with `size()`, `isEmpty()` or `has()` before the call when the element may
be missing; on a `Map` or a `Tree`, `find` answers "is it there?" and gives the
value in one lookup, and never fails. `remove` of a key that is not in a `Map`,
a `Set` or a `Tree` does nothing. The messages are fixed: they do not hold the
index or the key.

```fly
if stack.isEmpty() == false {
    int top = stack.pop()
}
```

**Keys.** The key of a `Map` and the element of a `Set` implement
[`Hashable`](#equatable-comparable-hashable); the key of a `Tree` implements
[`Comparable`](#equatable-comparable-hashable). Numbers, `bool`, `pointer`,
`string`, enums and structs of them do so on their own; a class does when it
implements the interface. `Map<int[], string>` or a `Set` of a class that does
not implement `Hashable` is an error where it is written:
`'Sock' does not implement 'Hashable<Sock>'` (from 0.19.0, fly-lang/fly#387).

**The natural order.** `sort()` of `List` and `Deque`, the order of `Tree` and the equality of
`has` compare elements the same way: integers by value (signed types as signed,
`byte`, `ushort`, `uint`, `ulong` and `pointer` as unsigned), `float` and `double`
by value (`-0.0` equals `0.0`; every NaN equals every other and comes after every
number), `bool` with `false` first, enums by their position, strings byte by byte
(a prefix first, `"Z"` before `"a"`), structs member by member in declaration
order (the first member that differs decides). A class compares as its own
`equals`, `compare` and `hash` say, when it implements the interfaces; an array
implements none. Up to 0.18.0 arrays and class instances compared by their
address (the same object, not equal contents). Up to 0.16.0 unsigned
integers compared as signed (`3000000000` came before `1` as a `Tree<uint, …>`
key), and `float`/`double` or struct elements could not be compared.

**Iteration.** Every container but `Wrapper` is an [`Iterable`](#iterable-iterator)
(from 0.18.0, fly-lang/fly#395): `for x in c` walks it with no copy of its elements.

| Container | `for x in c` gives | Order |
|---|---|---|
| `List<T>` | `T` | by index, from 0 |
| `Stack<T>` | `T` | the top first, as `pop()` |
| `Queue<T>` | `T` | the front first, as `dequeue()` |
| `Deque<T>` | `T` | from the front to the back |
| `Set<T>` | `T` | unspecified (the order of `values()`) |
| `Map<K, V>` | `Entry<K, V>` | unspecified (the order of `keys()`) |
| `Tree<K, V>` | `Entry<K, V>` | ascending keys |

`Entry<K, V>` is a struct with the fields `key` and `value`; the loop's item is a
copy, so writing its fields does not change the container:

```fly
for e in ages {                       // Map<string, int>
    io.printLn("{e.key} {e.value}")
}
```

**A container changed while it is walked fails.** Each container counts its
structural changes — an element added or removed, `clear()`, `sort()` and `sort(cmp)`; not
`List.set()`, nor a `put` or `add` of a key or element already there. An iterator
keeps the count it was made with, and its `hasNext()` and `next()` **fail** with
`RuntimeError.CONTAINER_CHANGED` (code `2988`), `container changed during iteration`, when the count is another:
a `handle` catches it, like an index out of range. A new loop after the change is
fine. Up to 0.17.0 a `List` changed inside its `for … in` skipped or repeated
elements silently.

```fly
for x in xs {
    xs.remove(0)                      // error 2988: container changed during iteration
}
```

`keys()` and `values()` still give a new `List`, for a copy to keep or to sort.

**Thread safety.** None. Guard a shared container with a `fly.sync` mutex.

**After `clear()`** a container is empty and may be filled again: `List` keeps its storage for the next elements, the other containers give it back as a new container has none.

### Equatable, Comparable, Hashable

Three generic interfaces the compiler knows, for the constraints of a type
parameter (from 0.18.0, fly-lang/fly#382; [Language Reference 6.7.5](@/docs/0.23.0/Fly-Language-Reference.md#6-7-5-constraints)):

```fly
public interface Equatable<T>  { bool equals(const T o) }
public interface Comparable<T> { int compare(const T o) }   // < 0, 0, > 0
public interface Hashable<T> : Equatable<T> { int hash() }   // equal values, equal hashes

T maxOf<T : Comparable<T>>(const T a, const T b) { … }
int bucket<K : Hashable<K>>(const K key, const int n) { … }
```

Numbers, `bool`, `pointer`, `string`, enums, and structs whose every member
does, satisfy all three on their own, in the natural order above (`n.compare(7)`
is `-1` for `int n = 3`, `"a".equals("a")` is `true`; the hash is seeded per process). A class
satisfies one only by implementing it.

The containers use them (from 0.19.0, fly-lang/fly#387). `has` of `List` and
`Deque` needs an `Equatable` element, `sort()` a `Comparable` one, and only
where it is called: a `List<Sock>` holds any class, and `socks.sort()` is the
error, `'sort' needs 'Sock' to implement 'Comparable<Sock>'`. The keys of
`Map` and `Set` are `Hashable`, those of `Tree` `Comparable`, on the class
itself. A class element or key is compared by its `equals` and `compare` and
hashed by its `hash`; up to 0.18.0 the containers compared it by its address.

```fly
class Score : Comparable<Score>, Equatable<Score> {
    int points

    Score(const int points) {
        this.points = points
    }

    public int compare(const Score o) {
        return this.points - o.points
    }

    public bool equals(const Score o) {
        return this.points == o.points
    }
}

List<Score> scores = …
scores.sort()                  // by points
Score seven = new Score(7)
bool there = scores.has(seven) // an equal score, not the same object
delete seven
```

---

### Iterable, Iterator

What `for … in` walks (from 0.18.0, fly-lang/fly#394;
[Language Reference 9.5.3](@/docs/0.23.0/Fly-Language-Reference.md#9-5-3-for-in-loop)):

```fly
public interface Iterator<T> {
    bool hasNext()          // true while next() has an element to give
    T next()                // the next element, and moves past it
}

public interface Iterable<T> {
    Iterator<T> iterator()  // a new iterator at the first element
}
```

`for x in c` accepts a class that implements `Iterable<T>`: it takes
`c.iterator()`, calls `hasNext()` and `next()`, and deletes the iterator when the
loop ends, by a `break`, a `return` or a failure too. An iterator taken by hand
(`Iterator<int> it = c.iterator()`) is deleted by whoever took it. Call `next()`
only after `hasNext()` answered `true`: past the end it fails with
`DataError.EMPTY`. Every container of `fly.data`
implements it (see [Iteration](#rules-common-to-all-containers)).

```fly
class Countdown : Iterable<int> {
    int from

    Countdown(const int from) {
        this.from = from
    }

    public Iterator<int> iterator() {
        return new CountIter(this.from)
    }
}

class CountIter : Iterator<int> {
    int left

    CountIter(const int from) {
        this.left = from
    }

    public bool hasNext() {
        return this.left > 0
    }

    public int next() {
        int x = this.left
        this.left = this.left - 1
        return x
    }
}

// for x in new Countdown(3) gives 3, 2, 1
```

---

### List

```fly
public class List<T> : Iterable<T> {
    public List()
    public void add(const T val)
    public T get(const pointer idx)
    public void set(const pointer idx, const T val)
    public Iterator<T> iterator()
    public pointer size()
    public void remove(const pointer idx)
    public void insert(const pointer idx, const T val)
    public bool has<T : Equatable<T>>(const T val)
    public void sort<T : Comparable<T>>()
    public void sort(const (int)(const T, const T) cmp)
    public List<R> map<R>(const (R)(const T) f)
    public List<T> filter(const (bool)(const T) keep)
    public void clear()
    delete()
}
```

`insert`, `has` and `sort()` are in 0.17.0 (fly-lang/fly#213), `sort(cmp)` in
0.19.0 (fly-lang/fly#380):

- `get(idx)` returns the element at `idx`, `set(idx, val)` replaces it, and
  `remove(idx)` takes it out, the elements after it moving down by one. An
  index that is not below `size()` **fails** with `RuntimeError.INDEX`
  (`index out of range`), as an array index does; the list is unchanged. Up to
  0.20.0 `get` returned the zero value and `set` and `remove` did nothing.
- `insert(idx, val)` makes `val` the element at `idx`, and the elements from
  `idx` on move up by one. `insert(size(), val)` appends. An index past `size()`
  **fails** with `RuntimeError.INDEX` (code 2989, `index out of range`), as an
  array index does; the list is unchanged.
- `has(val)` tells whether an element equal to `val` is in the list, in the
  natural order above: a string by its content, a struct member by member. It
  walks the list from the start: O(n).
- `sort()` puts the elements in their natural order, in place. It is not stable
  (equal elements may change places, which only shows for elements that compare
  equal without being the same, such as `-0.0` and `0.0`) and uses no memory
  beyond one element: an introsort, that is a quicksort on the median of three
  elements, a heapsort when the quicksort goes deeper than 2·log2(n) levels (so
  O(n log n) whatever the input), and an insertion sort under 17 elements.
- `sort(cmp)` puts the elements in the order of the function `cmp`: `cmp(a, b)`
  is negative when `a` comes first, `0` when the two are equal, positive when
  `a` comes after, as `compare` of [`Comparable`](#equatable-comparable-hashable). The same
  introsort, in place and not stable, and it allocates nothing while it runs.
  `cmp` may be a lambda, a closure or a named function. If `cmp` fails, `sort`
  fails with the same failure; every element is still in the list, in an order
  between the old one and the sorted one.
- `map(f)` (from 0.19.0, fly-lang/fly#387) returns a **new `List`**, the
  caller's to delete, of `f` applied to each element in order:
  `xs.map<string>((const int x) { return "{x}" })`. The element type
  of the new list is given at the call when `f` is a lambda.
- `filter(keep)` (from 0.19.0) returns a **new `List`**, the caller's, of the
  elements `keep` is `true` for, in order.
- If `f` or `keep` fails, `map` or `filter` fails with the same failure, and
  the list built so far is deleted: there is nothing for the caller to release
  (from 0.21.0; up to 0.20.0 that list leaked).

```fly
import fly.data.List

void main() {
    List<int> xs = new List<int>()
    xs.add(30)
    xs.add(10)
    xs.insert(1, 20)          // 30, 20, 10
    xs.sort()                 // 10, 20, 30
    xs.sort((const int a, const int b) {
        return b - a
    })                        // 30, 20, 10
    bool there = xs.has(20)   // true
    xs.insert(9, 40)          // fails with RuntimeError.INDEX: index out of range
    delete xs
}
```

A `List` is an `Iterable<T>` (its `iterator()` walks it by index, from 0), so
`for … in` walks it:

```fly
import fly.os.io
import fly.data.List

void main() {
    List<string> names = new List<string>()
    names.add("apple")
    names.add("banana")
    names.set(1, "cherry")

    for name in names {
        io.printLn(name)
    }

    string first = names.get(0)   // "apple"
    names.remove(0)               // "cherry" is now at index 0
    delete names
}
```

---

### Stack

```fly
public class Stack<T> : Iterable<T> {
    public Stack()
    public void push(const T val)
    public T pop()
    public T peek()
    public bool isEmpty()
    public Iterator<T> iterator()
    public pointer size()
    public void clear()
    delete()
}
```

`pop()` takes the top element off and returns it; `peek()` returns it and
leaves it on. Both fail with `DataError.EMPTY` on an empty stack (up to 0.20.0
they returned the zero value).

```fly
Stack<int> s = new Stack<int>()
s.push(1)
s.push(2)
int top = s.pop()        // 2
top = s.pop()            // 1
top = s.pop()            // fails with DataError.EMPTY: empty container
```

---

### Queue

```fly
public class Queue<T> : Iterable<T> {
    public Queue()
    public void enqueue(const T val)
    public T dequeue()
    public T peek()
    public bool isEmpty()
    public Iterator<T> iterator()
    public pointer size()
    public void clear()
    delete()
}
```

`dequeue()` takes the front element out and returns it; `peek()` returns it and
leaves it in. Both fail with `DataError.EMPTY` on an empty queue (up to 0.20.0
they returned the zero value).

```fly
while jobs.isEmpty() == false {
    Job j = jobs.dequeue()
    run(j)
}
```

---

### Deque

```fly
public class Deque<T> : Iterable<T> {
    public Deque()
    public void pushBack(const T val)
    public void pushFront(const T val)
    public T popFront()
    public T popBack()
    public T peekFront()
    public T peekBack()
    public bool has<T : Equatable<T>>(const T val)
    public void sort<T : Comparable<T>>()
    public void sort(const (int)(const T, const T) cmp)
    public bool isEmpty()
    public Iterator<T> iterator()
    public pointer size()
    public void clear()
    delete()
}
```

`popFront()` and `popBack()` take the element at that end out and return it;
`peekFront()` and `peekBack()` return it and leave it in. All four fail with
`DataError.EMPTY` on an empty deque (up to 0.20.0 they returned the zero value).

`has(val)` (since 0.17.0, fly-lang/fly#213) tells whether an element equal
to `val` is in the deque, in the natural order above; it walks from the front.

`sort()` and `sort(cmp)` (since 0.19.0, fly-lang/fly#380) sort the elements from
the front to the back, as those of `List`: after them `popFront()` returns the
first in the order. A deque whose elements wrap around its buffer is laid out
again from the start first, in a new buffer.

---

### Set

```fly
public class Set<T : Hashable<T>> : Iterable<T> {
    public Set()
    public void add(const T key)
    public bool has(const T key)
    public void remove(const T key)
    public Iterator<T> iterator()
    public pointer size()
    public List<T> values()
    public void clear()
    delete()
}
```

Adding a key that is already present leaves the set unchanged. `values()` (since
0.17.0, fly-lang/fly#213) returns the elements in a **new `List`** that
the caller deletes, in an unspecified order (see Map).

---

### Map

```fly
public class Map<K : Hashable<K>, V> : Iterable<Entry<K, V>> {
    public Map()
    public void put(const K key, const V val)
    public V get(const K key)
    public bool has(const K key)
    public bool, V find(const K key)
    public void remove(const K key)
    public Iterator<Entry<K, V>> iterator()
    public pointer size()
    public List<K> keys()
    public List<V> values()
    public void clear()
    delete()
}
```

`put` on an existing key replaces its value. The table grows when it is three
quarters full.

**`get(key)`** returns the value of `key`. A key that is not in the map fails
with `DataError.NO_KEY`, `no such key` (from 0.21.0; up to 0.20.0 it returned
the zero value of `V`). Use `get` for a key that must be there, `find` for one
that may be missing. `remove` of a key that is not there does nothing.

**`find(key)`** (from 0.18.0, fly-lang/fly#388) answers "is it there?" and gives
the value in one lookup; it never fails.
It returns two values: `true` and the value when the key is present, `false` and
the zero value of `V` when it is not. A stored zero comes back with `true`, so it
is told apart from a missing key, and the key is
hashed and compared once where `has` followed by `get` does it twice. Fly has no
`Option<T>`: "no value" is a `bool` next to the value. The receivers are
variables declared before the call; `_` discards a value that is not needed.

```fly
Map<string, int> stock = new Map<string, int>()
stock.put("nails", 0)

bool found = false
int n = 0
found, n = stock.find("nails")     // true, 0: in the map, none left
found, n = stock.find("screws")    // false, 0: not in the map
```

**The hash is seeded (from 0.16.0).** Keys are hashed with a keyed
multiply-and-fold hash in the manner of wyhash: a string 8 bytes at a time, an
integer or a pointer over its 64 bits. The key is drawn once per process from the
system's random source (`getrandom` on Linux, `getentropy` on macOS,
`BCryptGenRandom` on Windows) before `main` runs. Where a key lands cannot be
predicted from outside the process, so keys chosen to collide (a HashDoS attack)
spread like any others, and so do keys spaced by a power of two, which the
earlier hash (the integer's low 32 bits, or unseeded FNV-1a for a string) piled
into a few buckets. Every hash ends with a second multiply-and-fold round, so
keys that differ in only a few bits (consecutive integers, multiples of 1024,
short decimal strings) spread like random keys whatever key is drawn: over 10,000
drawn keys, 1000 such keys in a `Map` never sat more than 51 buckets past their
own, as with an ideal random hash. `Set` uses the same hash. The cost is one call
per hash, and the final round adds one 64-bit multiplication to each hash.

**Every key type is hashed by value (from 0.18.0, fly-lang/fly#373).** Two keys
that compare equal in the natural order hash alike, so `get`, `has` and `remove`
find a key equal to the stored one wherever it was built. A `float` or `double`
is hashed by its value: `-0.0` and `0.0` are one key, and so is every NaN. A
struct is hashed member by member in declaration order (base members first, a
struct member by its own members, a string by its bytes, an array by its
reference, as it is compared). Up to 0.17.0 a `Map<double, V>` or `Set<float>`
did not compile, and a struct key was hashed by the address of its storage, so an
equal key built elsewhere was never found.

```fly
Map<double, string> m = new Map<double, string>()
double zero = 0.0
m.put(zero, "zero")
m.put(-zero, "minus zero")      // the same key: replaces the value
// m.size() == 1, m.get(0.0) == "minus zero"
```

**The order of the keys is unspecified.** It changes from one run to the next. No
program may rely on it, including when `Map` and `Set` become iterable; use `Tree`
for an order.

**`keys()` and `values()`** (since 0.17.0, fly-lang/fly#213) return the keys
and the values in a **new `List`** that the caller deletes: a copy, which stays
valid when the map changes or is deleted. Their order is unspecified, but it is
the same for both: while the map does not change, the value at index `i` of
`values()` belongs to the key at index `i` of `keys()`. Sort the keys for a
stable output.

```fly
import fly.data.List
import fly.data.Map

void main() {
    Map<string, int> ages = new Map<string, int>()
    ages.put("ada", 36)
    ages.put("ada", 37)            // replaces
    ages.put("alan", 41)
    if ages.has("ada") {
        int a = ages.get("ada")    // 37
    }
    bool found = false
    int bob = 0
    found, bob = ages.find("bob")  // false, 0 — one lookup, and the bool tells
    // ages.get("bob") fails with DataError.NO_KEY

    List<string> names = ages.keys()
    names.sort()                   // "ada", "alan"
    for name in names {
        int age = ages.get(name)
    }
    delete names
    delete ages
}
```

---

### Tree

An ordered map: keys are kept in sorted order.

```fly
public class Tree<K : Comparable<K>, V> : Iterable<Entry<K, V>> {
    public Tree()
    public void put(const K key, const V val)
    public V get(const K key)
    public bool has(const K key)
    public bool, V find(const K key)
    public void remove(const K key)
    public Iterator<Entry<K, V>> iterator()
    public pointer size()
    public List<K> keys()
    public List<V> values()
    public void clear()
    delete()
}
```

`keys()` returns the keys in ascending order and `values()` the values in the
order of their keys, each in a **new `List`** the caller deletes (since
0.17.0, fly-lang/fly#213). Keys are ordered in the natural order above.

**`get(key)`** returns the value of `key`, and fails with `DataError.NO_KEY`
when the key is not in the tree (from 0.21.0; up to 0.20.0 it returned the zero
value of `V`). `remove` of a key that is not there does nothing.

**`find(key)`** (from 0.18.0, fly-lang/fly#388) is `has` and `get` in one walk
down the tree, as on [`Map`](#map): `true` and the value when the key is present,
`false` and the zero value of `V` when it is not. It never fails.

```fly
Tree<int, string> names = new Tree<int, string>()
names.put(7, "")

bool found = false
string name = ""
found, name = names.find(7)        // true, "": stored, and empty
found, name = names.find(8)        // false, "": not in the tree
```

The tree is an **AVL tree** (from 0.16.0): the two subtrees of every node differ
in height by at most one level, so `n` keys take at most about 1.44·log2(n)
levels whatever order they arrive in, and `put`, `get`, `has`, `find` and
`remove` are O(log n). Up to 0.15.x it did not balance itself: keys inserted in sorted order
made every operation linear.

---

### Wrapper\<T\>

A single-value holder — a mutable box for one `T`.

```fly
public class Wrapper<T> {
    public Wrapper(T v)
    public T get()
    public void set(T v)
}
```

```fly
import fly.data.Wrapper

void main() {
    Wrapper<int> counter = new Wrapper<int>(42)
    counter.set(counter.get() + 1)
    int n = counter.get()   // 43
}
```

---

### Not yet available

A comparator
for `sort`, `indexOf`, and slicing. See the [roadmap](@/docs/0.23.0/Fly-Roadmap.md).

---

## fly.codec

Text encodings. Pure Fly, no FFI. The encoders never fail. Every decoder fails
with a constant of `CodecError`, the error enum of the module, when its input
is not valid; decoding an empty input gives `""`. Up to 0.20.0 the decoders
took an `int errOut` parameter.

```fly
import fly.codec
```

```fly
public enum CodecError {
    BAD_CHARACTER = 1,      // a character outside the alphabet
    BAD_LENGTH = 2,         // a length that cannot be valid
    BAD_PADDING = 3,        // bad padding (Base64 only)
    TRUNCATED_ESCAPE = 4    // a percent escape cut by the end of the text
}
```

```fly
string raw = ""
handle {
    raw = codec.base64Decode(text)
}
if error {
    io.printErrLn("not Base64: {error.message}")
}
```

### Base64

#### `base64Encode`
```fly
public string base64Encode(const string s)
```
RFC 4648 §4: the `+/` alphabet, `=` padded. Returns `""` only for empty input.

#### `base64Decode`
```fly
public string base64Decode(const string s)
```
Accepts **either** alphabet and optional padding. Fails with
`CodecError.BAD_CHARACTER` for a character outside the alphabet (whitespace
included), with `BAD_LENGTH` for a length no Base64 text has, and with
`BAD_PADDING` for bad padding or non-zero leftover bits. Padding, when present,
completes the last group of four characters and nothing more: `Zg==` and `Zm8=`
decode, `Zg=`, `Zg====`, `====` and `=` are `BAD_PADDING` (before 0.16.0 they
decoded).

```fly
string s = codec.base64Decode("Zm9v")   // "foo"
s = codec.base64Decode("Zm 9v")         // fails with CodecError.BAD_CHARACTER
```

#### `base64UrlEncode`
```fly
public string base64UrlEncode(const string s)
```
RFC 4648 §5: the `-_` alphabet, **no padding** — safe in a URL path, a query
value or a JWT segment.

#### `base64UrlDecode`
```fly
public string base64UrlDecode(const string s)
```
The inverse; identical to `base64Decode`, which already accepts both alphabets,
and fails with the same constants.

---

### Percent-encoding

#### `percentEncode`
```fly
public string percentEncode(const string s)
```
Escapes everything outside the RFC 3986 unreserved set **except** the URL
structure characters (`/ : ? # [ ] @ ! $ & ' ( ) * + , ; =`), so a whole path or
URL passes through intact. Never fails.

#### `percentEncodeComponent`
```fly
public string percentEncodeComponent(const string s)
```
Escapes the reserved characters too, leaving only `A-Za-z0-9` and `- . _ ~`.
This is what a single query **value** or path **segment** needs: a `/` or `&`
inside one must not be read as structure. Never fails.

#### `percentDecode`
```fly
public string percentDecode(const string s)
```
The inverse of both encoders, accepting hex escapes in either case. Fails with
`CodecError.TRUNCATED_ESCAPE` for an escape cut by the end of the text (`"a%4"`),
and with `BAD_CHARACTER` for a `%` not followed by two hex digits (`"%zz"`).

A `+` is left **alone** rather than turned into a space: that substitution
belongs to `application/x-www-form-urlencoded`, not to percent-encoding, and
applying it here would corrupt any path or JSON body containing a plus.

---

### Hex

#### `hexEncode`
```fly
public string hexEncode(const string s)
```
Two **lowercase** hex characters per byte. Never fails.

#### `hexDecode`
```fly
public string hexDecode(const string s)
```
The inverse, accepting either case. Fails with `CodecError.BAD_LENGTH` for an
odd length, and with `BAD_CHARACTER` for a character that is not a hexadecimal
digit.

---

## fly.hash

SHA-256, SHA-512, HMAC and CRC-32, in pure Fly. A digest comes in two forms:
hex (`…Hex`) and the raw bytes (`…Bytes`), for keys and for feeding another
hash; `codec.hexEncode` turns the second into the first. SHA-512, HMAC and the
byte forms are in 0.17.0 (fly-lang/fly#216). Compare a MAC you
received with `crypto.equalsConstantTime`, never with `str.equals`.

```fly
import fly.hash
```

#### `sha256Hex`
```fly
public string sha256Hex(const string data)
```
The bare 64-character lowercase hex digest of a string's bytes.

#### `sha256String`
```fly
public string sha256String(const string data)
```
`"sha256:<hex>"` — the prefixed form the lockfile and the registry protocol use.

#### `sha256File`
```fly
public string sha256File(const string path)
```
`"sha256:<hex>"` of a file's contents. Reads the file in binary mode, so the digest
is the same on every platform. Fails with an `FsError` when the file cannot be
read, `NOT_FOUND` when it is missing (up to 0.20.0 it returned `""`).

#### `sha256Verify`
```fly
public bool sha256Verify(const string path, const string expected)
```
`true` when the file hashes to `expected` (`"sha256:<hex>"`). It
fails as `sha256File` does: a missing file is no wrong checksum (up to 0.20.0 the
answer was `false`).

#### `sha256Bytes`
```fly
public string sha256Bytes(const string data)
```
The 32 bytes of the SHA-256 digest.

#### `sha512Hex`
```fly
public string sha512Hex(const string data)
```
The 128-character lowercase hex SHA-512 digest (FIPS 180-4) of a string's bytes.

#### `sha512Bytes`
```fly
public string sha512Bytes(const string data)
```
The 64 bytes of the SHA-512 digest.

#### `hmacSha256Hex` / `hmacSha256Bytes`
```fly
public string hmacSha256Hex(const string key, const string data)
public string hmacSha256Bytes(const string key, const string data)
```
HMAC-SHA-256 (RFC 2104) of `data` under `key`: 64 hex characters, or 32 bytes.
Any key length: a key longer than the 64-byte block is hashed first.

#### `hmacSha512Hex` / `hmacSha512Bytes`
```fly
public string hmacSha512Hex(const string key, const string data)
public string hmacSha512Bytes(const string key, const string data)
```
HMAC-SHA-512: 128 hex characters, or 64 bytes. A key longer than the 128-byte
block is hashed first.

```fly
import fly.hash
import fly.crypto

bool signed(const string secret, const string body, const string received) {
    return crypto.equalsConstantTime(hash.hmacSha256Hex(secret, body), received)
}
```

#### `crc32`
```fly
public uint crc32(const string data)
```
The CRC-32 of a string's bytes. Empty input is `0`.

#### `crc32Hex`
```fly
public string crc32Hex(const string data)
```
The CRC-32 as 8 lowercase hex characters.

---

## fly.crypto

Random bytes for secrets and the comparison of secrets (since 0.17.0,
fly-lang/fly#216), encryption and signatures (since 0.21.0). The digests and HMAC are in `fly.hash`.

```fly
import fly.crypto
```

The bytes come from the operating system's generator, never from a seed the
program chose: `getrandom` on Linux, `getentropy` on macOS, `BCryptGenRandom` on
Windows (since 0.18.0; `RtlGenRandom` before). Use them for keys, tokens, salts
and nonces; the `fly.math` generator is fast and reproducible, and therefore
predictable.

If the system gives no random bytes (only a broken system does: Linux waits
until its generator is seeded, Windows and macOS do not fail), the program stops
with `fatal error: no random bytes from the system` and exit code 134, like a
program out of memory. It is not a failure: `handle` cannot catch it, and a
program never goes on with weaker bytes.

#### `randomBytes`
```fly
public string randomBytes(const int n)
```
`n` random bytes, as a string of length `n`; `""` when `n` is `0`. Fails with
`RuntimeError.INDEX` when `n` is negative (up to 0.20.0 it returned `""`).

#### `randomLong`
```fly
public long randomLong(const long a, const long b)
```
A random value in `[a, b]`, both included, every value equally likely. Fails
with `RuntimeError.INDEX` when the range is empty (`a > b`); up to 0.20.0 it
returned `a`. Any range works, `randomLong(-9223372036854775807 - 1, 9223372036854775807)`
included.

#### `equalsConstantTime`
```fly
public bool equalsConstantTime(const string a, const string b)
```
`true` when `a` and `b` hold the same bytes. The time it takes depends on the
length alone, not on where the first difference is: use it for MACs, tokens and
password hashes. `str.equals` stops at the first difference, and an attacker who
times it can guess a secret one byte at a time. Strings of different lengths are
unequal at once: the length is not the secret.

```fly
import fly.codec
import fly.crypto

string token = codec.base64UrlEncode(crypto.randomBytes(32))   // 256 bits
long die = crypto.randomLong(1, 6)
```

### Encryption

Since 0.21.0 (fly-lang/fly#473, fly-lang/fly#474). A `SecretKey` hides a message
and protects it: `seal` encrypts, and `open` gives the message back, or fails when
anything in it was changed.

```fly
import fly.crypto
import fly.crypto.CryptoError

crypto.SecretKey key = new crypto.SecretKey()       // random
string box = key.seal(text, "backup-12.box")
string back = key.open(box, "backup-12.box")
delete key                                          // clears the key in memory
```

The algorithm is AES-256-GCM. Fly does not implement it: it comes from the library
of each system.

| System | Library | What the program needs |
|---|---|---|
| Windows | CNG | nothing |
| macOS | CryptoKit | nothing |
| Linux | OpenSSL | to be built with [`--tls`](@/docs/0.23.0/Fly-CLI.md); without it creating a key fails with `CryptoError.NOT_AVAILABLE` |

**The context**, the second argument, is protected but not hidden. It is not in the
result, and `open` needs the same one: with the name of the file as the context, two
sealed files cannot be swapped. Leaving it out is the same as `""`.

**The sealed message** is 28 bytes longer than the text: the nonce (12 bytes), the
encrypted text, the tag (16 bytes), with nothing of Fly's own. It is the same on
every system, and other languages can read it.

**What is protected, and what is not:**

- `seal` draws a random nonce for each message. One key is good for about 4 billion
  messages (2^32); after that the chance of drawing the same nonce twice, which
  would give the protection away, is no longer small enough. Make a new key before.
- The length of the text is not hidden.
- A key is 32 random bytes, not a password: a password is too easy to guess. A plain
  SHA-256 of it is no better, and is no way to store passwords either.
- `delete` clears the key. The text, the result of `open` and the one of `bytes()` are
  ordinary strings: their memory is not cleared when they are released.
- A message is held in memory whole: there is no encryption in pieces.

Any number of threads may use one key at the same time. Delete it when they are all
done.

#### `SecretKey`
```fly
public SecretKey()
public SecretKey(const string bytes)
public string bytes()
public string seal(const string text)
public string seal(const string text, const string context)
public string open(const string box)
public string open(const string box, const string context)
```
`new SecretKey()` makes a random key; `new SecretKey(bytes)` reads back the 32 bytes
`bytes()` gave, and fails with `CryptoError.BAD_KEY` for another length. Whoever has
those bytes can read every message sealed with the key.

`open` fails with `CryptoError.NOT_AUTHENTIC` when the message was changed or cut, or
when the key or the context is another one: the library cannot tell which. It gives
nothing of the text then.

### Signatures

Since 0.21.0 (fly-lang/fly#472). A `SigningKey` signs a message; whoever holds its
public key checks with a `VerifyKey` that the message is the one that was signed.

```fly
import fly.crypto
import fly.crypto.CryptoError

crypto.SigningKey key = new crypto.SigningKey()     // random
string sig = key.sign(file)
string pub = key.publicKey()                        // to give to everybody
delete key                                          // clears the secret in memory

crypto.VerifyKey author = new crypto.VerifyKey(pub)
handle {
    author.verify(file, sig)
}
if error.code == CryptoError.BAD_SIGNATURE {
    // not the file the author signed
}
delete author
```

The algorithm is ECDSA on the curve P-256, with SHA-256 of the message. Fly does
not implement it: it comes from the library of each system.

| System | Library | What the program needs |
|---|---|---|
| Windows | CNG | nothing |
| macOS | the Security framework | nothing |
| Linux | OpenSSL | to be built with [`--tls`](@/docs/0.23.0/Fly-CLI.md); without it creating a key fails with `CryptoError.NOT_AVAILABLE` |

Keys and signatures are plain bytes, the same on every system, so what is signed
on one verifies on the others. `codec.base64Encode` makes them text.

| | Bytes | Contents |
|---|---|---|
| signature | 64 | `r`, then `s` |
| public key | 65 | `4`, then the `x` and the `y` of a point of the curve |
| secret key | 97 | the public key, then the secret number (32 bytes) |

**Threads.** A key does not change once made: any number of threads may use one at
the same time. Delete it when they are all done.

**Secrets in memory.** `delete` clears the secret of a `SigningKey`. The string
`bytes()` returns is an ordinary string: its memory is not cleared when it is
released. A [`wipe`](@/docs/0.23.0/Fly-Language-Reference.md) function runs the destructors
of the objects it made, also when it fails, and so clears their keys.

```fly
public enum CryptoError {
    NOT_AVAILABLE = 1,    // no library to sign or encrypt with: on Linux, a program built without --tls
    BAD_KEY = 2,          // the bytes of a key have the wrong length, or are not a valid key
    BAD_SIGNATURE = 3,    // the signature is not the one of this message by this key
    OTHER = 4,            // another failure of the system, with its number in the message
    NOT_AUTHENTIC = 5     // a sealed message was changed or cut, or the key or the context is another one
}
```

#### `SigningKey`
```fly
public SigningKey()
public SigningKey(const string bytes)
public string bytes()
public string publicKey()
public string sign(const string message)
```
`new SigningKey()` makes a random key; `new SigningKey(bytes)` reads back the 97
bytes `bytes()` gave, and fails with `CryptoError.BAD_KEY` when they are not a key
or when the public key in them is not the one of the secret. Whoever has those
bytes can sign: keep them secret. `publicKey` gives the 65 bytes for a
`VerifyKey`, `sign` the 64 bytes of the signature. Two signatures of the same
message differ, and both are valid.

#### `VerifyKey`
```fly
public VerifyKey(const string bytes)
public void verify(const string message, const string signature)
```
`new VerifyKey(bytes)` fails with `CryptoError.BAD_KEY` when the bytes are not a
point of the curve. `verify` returns when the signature is valid and **fails** with
`CryptoError.BAD_SIGNATURE` when it is not, whatever is wrong with it: there is no
answer to forget to look at.

---

## fly.uuid

Unique identifiers, the UUIDs of RFC 9562 (from 0.21.0, fly-lang/fly#461).

```fly
import fly.uuid

string a = uuid.v4()         // all random
string b = uuid.v7()         // starts with the time
bool ok = uuid.isValid(a)
```

An identifier is 36 characters in lower case: `919108f7-52d1-4320-9bac-f847db4148a8`.
The random bits come from the operating system, as in `fly.crypto`. Nothing in
this module fails.

**An identifier is not a secret.** It ends up in logs and addresses, and a `v7`
shows when it was made. For a key or a token use `crypto.randomBytes`.

#### `v4`
```fly
public string v4()
```
An identifier of 122 random bits.

#### `v7`
```fly
public string v7()
```
An identifier that starts with the milliseconds of the system's clock, followed
by 74 random bits: in a database index the new ones stay last. Two made in the
same millisecond have no order, and a clock moved back gives smaller ones.

#### `isValid`
```fly
public bool isValid(const string s)
```
`true` when `s` is written as an identifier: 36 characters, hex digits in either
case, hyphens in their places. Any version is accepted.

---

## fly.csv

Tables of text by the rules of RFC 4180 (from 0.21.0, fly-lang/fly#462).

```fly
import fly.csv
import fly.csv.CsvReader
import fly.data.List

CsvReader r = new CsvReader(text, ",")
List<string> row = new List<string>()
while r.next(row) {
    io.printLn(row.get(0))              // Rossi, Ada
}
string line = csv.line(row, ",")        // quotes where they are needed
delete row
delete r
```

- A field that holds the separator, a quote or a line break stands between
  quotes, and a quote inside it is doubled: `"Rossi, ""Ada"""`. Spaces belong to
  the field. A quote in a field that does not start with one is text: `5" disk`.
- A row ends with LF or CRLF; the last one may end with the text.
- **An empty line is a row of one empty field**, so no row is lost.
- The mark that some programs (Excel) write before UTF-8 text is skipped, at the
  start only.
- The separator is one character: `","`, `";"`, `"\t"`. A byte that does not start a
  whole UTF-8 character is none (from 0.23.0, fly-lang/fly#491).
- Every field is a string. The whole text is in memory.

The module fails with the constants of `CsvError` (see [Error codes](#error-codes)).

#### `CsvReader`
```fly
public CsvReader(const string text, const string sep)
public bool next(const List<string> row)
```
`next` empties `row` and fills it with the fields of the next row, so no list is
made per row; `false` when there are no more rows. After a `BAD_QUOTE` failure
`row` is empty and the reader has not moved. The constructor fails with
`BAD_SEPARATOR`.

#### `line`
```fly
public string line(const List<string> row, const string sep)
```
The text of a row, without the line break, with quotes only where they are
needed. `CsvReader` reads back the same fields. Fails with `BAD_SEPARATOR`.

---

## fly.regex

Regular expressions whose time grows with the text, never without a limit (planned for
0.22.0, fly-lang/fly#463).

```fly
import fly.regex.Match
import fly.regex.Regex

Regex r = new Regex("([a-z]+)=([0-9]+)")
bool found = false
Match m
found, m = r.find("port=80")                  // m.groups[2] is "80"
string t = r.replace("port=80", "$1: $2")     // port: 80
delete r
```

- **No text makes it wait for hours.** The time of every method grows with the length of
  the text times the size of the expression, so an expression may read a text that comes
  from outside. `(a+)+$`, which blocks other engines on thirty characters, reads 800 KB in
  a fraction of a second. A loop of your own around `find(text, from)` has no such
  promise: use `findAll`.
- A character is a code point. A byte that is part of no character counts as U+FFFD.
- The match is the one of Perl, Go, Java and Python: the first place of the text, then the
  first way of `|`, and `*` as long as it can.
- A `Regex` is read once and used on any number of texts; threads may share it.
- Only a program that imports the module carries it: about 149 KB on Windows.

The module fails with the constants of `RegexError` (see [Error codes](#error-codes)).

### What is accepted

| Written | Is |
|---|---|
| `a` | the character itself |
| `.` | any character but the line feed |
| `[a-z_]` `[^a-z_]` | a character of the class, or any other one (the line feed too) |
| `\d` `\w` `\s` | a digit `0`–`9`; a letter `A`–`Z` `a`–`z`, a digit or `_`; a space, a tab, a line break or a form feed. ASCII only; they also go in a class |
| `\D` `\W` `\S` | any character that is not one of those |
| `\n` `\t` `\r` `\xHH` `\u{…}` | a line feed, a tab, a carriage return, a code point in hex |
| `\.` `\*` `\\` … | the sign itself; `\` goes before any ASCII sign |
| `^` `$` | the start and the end of the text, and nothing else: `^[0-9]+$` refuses `"12\n"` |
| `\b` `\B` | the edge of a word of `\w`, and any other place |
| `(…)` | a group, numbered from 1 by its `(` |
| `(?:…)` | a group without a number |
| `x\|y` | `x` or, if it does not lead to a match, `y` |
| `x*` `x+` `x?` | any number of times, at least once, at most once |
| `x{n}` `x{n,}` `x{n,m}` | `n` times, at least `n`, from `n` to `m` |
| `x*?` `x+?` `x??` `x{n,m}?` | the same, as few times as they can |

Write an expression with `\` or `{` in a raw literal: `"""\d{4}"""`.

**Not accepted**, with a `BAD_PATTERN` that says so: references to a group (`\1`) and
conditions around the match (`(?=…)`, `(?!…)`, `(?<=…)`, `(?<!…)`), which are what makes the
time grow without a limit; names for groups, options such as `(?i)`, `[:alpha:]`; a `\`
before a letter that means nothing; a repetition of a repetition (`a**`).

**Limits**, with `TOO_LARGE`: a count up to 1000, 200 groups one inside the other, and
10,000 steps in all. A character, a class or a condition is a step, and a counted part
takes its steps as many times as it is counted: `[a-z]{100}` is 100.

#### `Regex`
```fly
public Regex(const string pattern)
public bool matches(const string text)
public bool, Match find(const string text)
public bool, Match find(const string text, const int from)
public List<Match> findAll(const string text)
public string replace(const string text, const string to)
public List<string> split(const string text)
```
- The constructor fails with `BAD_PATTERN` or `TOO_LARGE`.
- `matches` asks for the whole text; the others look for the expression in it.
- `find` gives the first match, or the first one that starts at byte `from` or after. `^`
  is still the start of the text, and `\b` sees the character before `from`.
- `findAll` gives every match, in order; none overlaps another. An empty match right after
  another match is not one: `a*` in `"baac"` is found at 0, at 1–3 and at 4.
- `replace` puts `to` in place of every match. In `to`, `$1` or `${1}` is the text of a
  group, `$0` the whole match, `$$` a plain `$`. A group that the expression does not have,
  or any other `$`, fails with `BAD_REPLACEMENT`.
- `split` gives the parts between the matches. Empty parts are kept, as in `str.split`; an
  empty match cuts between two characters, never at the start or at the end.

#### `Match`
```fly
public struct Match {
    int start
    int end
    string[] groups
}
```
The bytes from `start` up to `end`, not included, and the text of each group; the whole
match is `groups[0]`. A group that took no part in the match is empty. A group that is
repeated holds its last turn.

---

## fly.args

The options of a program (from 0.21.0, fly-lang/fly#460).

```fly
import fly.args.Args

Args a = new Args("fly-registry", "Serves Fly packages")
a.option("port", "p", "5000", "TCP port")
a.flag("once", "", "serve one request and stop")
a.parse()
int port = str.toInt(a.get("port"))
bool once = a.has("once")
io.printLn(a.help())
delete a
```

- Accepted: `--port 80`, `--port=80`, `-p 80`. When an option comes twice, the
  last one counts. After `--`, everything is an argument.
- The argument after an option is its value unless it starts with `-`:
  `--port --once` is a missing value. A value that starts with `-` is written
  `--offset=-5`. A lone `-` is an ordinary value or argument.
- Short names are not joined: no `-abc`, no `-p80`. There are no subcommands.

The module fails with the constants of `ArgsError` (see [Error codes](#error-codes)). A message names the option and never its value.

#### `Args`
```fly
public Args(const string name, const string about)
public void option(const string name, const string shortName, const string defaultValue, const string help)
public void flag(const string name, const string shortName, const string help)
public void parse()
public void parse(const List<string> args)
public string get(const string name)
public bool has(const string name)
public List<string> rest()
public string help()
```
`option` takes a value, `flag` does not; the short name may be `""`. `parse()`
reads the arguments of the program, `parse(args)` a list (without the program's
name), for tests. `get` gives the value or the default; `has` says whether the
option was on the command line; `rest` gives the arguments that are not options,
in a list that belongs to the `Args` (do not delete it). `help` returns the
text, and the program decides when to print it:

```text
fly-registry - Serves Fly packages

  -p, --port <value>  TCP port (default: 5000)
      --once          serve one request and stop
```

A program that wants its own message handles the failure:

```fly
handle {
    a.parse()
}
if error {
    io.printErrLn("error: {error.message}")
    env.exit(1)
}
```

---

## fly.json

A JSON reader and writer.

```fly
import fly.json
```

A value is a `JsonValue`, of any kind (from 0.21.0; up to 0.20.0 it was an untyped
`pointer`). The value that `parse` gives, or one of the `new…` functions, is the
**root** of a tree: `delete` it, and everything below it goes too. A value put into
an array or an object **belongs to it**. `get`, `at` and `find` hand out values that
stay in the tree; `delete` of one of them takes it out of its parent.

The error enum of the module is `JsonError`. `parse` fails with one of the
constants `301`–`314` when the text is not JSON; the functions that read or
change a value fail with `WRONG_KIND` when the value is not of the kind they
need, and `get` with `NO_MEMBER` when the object has no such member. An index
out of range, in `at` and `keyAt`, is `RuntimeError.INDEX`. Up to 0.20.0 `parse`
took an `int errOut` parameter and returned a partially-built tree to free, and
the readers returned `false`, `""` or `0`.

```fly
public enum JsonError {
    BAD_LITERAL = 301,            // a word that is not true, false or null
    UNEXPECTED_CHARACTER = 302,   // a byte that starts no value
    UNTERMINATED_STRING = 303,    // a string without its closing quote
    BAD_ESCAPE = 304,             // a backslash followed by none of the escapes
    BAD_ARRAY = 305,              // an array element followed by neither ',' nor ']'
    MISSING_KEY = 306,            // an object member that does not start with a string
    MISSING_COLON = 307,          // a key without its ':'
    BAD_OBJECT = 308,             // an object member followed by neither ',' nor '}'
    BAD_UNICODE_ESCAPE = 309,     // a \u escape without four hexadecimal digits
    UNPAIRED_SURROGATE = 310,     // half of a surrogate pair
    EXTRA_TEXT = 311,             // more text after the value
    BAD_NUMBER = 312,             // a number that JSON does not write that way
    CONTROL_CHARACTER = 313,      // a control byte that is not escaped, inside a string
    TOO_DEEP = 314,               // arrays and objects nested past the limit
    WRONG_KIND = 315,             // the value is not of the kind that was asked for
    NO_MEMBER = 316,              // the object has no member with that name
    HAS_PARENT = 317,             // add or put of a value that already belongs to another one
    CYCLE = 318                   // add or put of a value into itself, or into something it holds
}
```

`parse` reads RFC 8259 strictly (from 0.16.0): only whitespace may follow the
root value (`[1] x`, `1 2`, `truex` are `EXTRA_TEXT`); a number is an optional `-`,
then `0` or a digit `1`–`9` and more digits, then optionally `.` and digits,
then optionally `e`/`E`, a sign and digits (`-`, `01`, `1.`, `1e` are `BAD_NUMBER`); a
byte below `0x20` inside a string must be escaped (`CONTROL_CHARACTER`).

**Nesting limit** (from 0.16.0). The reader recurses once per nested array or
object, so a hostile document of a few hundred bytes of `[` used to exhaust the
stack and kill the process. `parse` accepts **512** levels of arrays and objects
(the root counts as one); deeper is `TOO_DEEP`, reported before the stack grows.
`parseDepth` takes another limit.

> Numbers keep their **raw source text**: `asNumber` converts it to a `double`
> (`str.toDouble`), `asInt` reads the integral part, `asString` the literal.

### Reading

#### `parse`
```fly
public JsonValue parse(const string src)
```
JSON text → the root value, which the caller deletes. A text
that is not JSON fails with a `JsonError` (`BAD_LITERAL` to `CONTROL_CHARACTER`,
see the enum) and leaves nothing to release. Arrays and objects nest at most 512
levels deep; deeper fails with `JsonError.TOO_DEEP`.

```fly
JsonValue doc = null
handle {
    doc = json.parse(text)
}
if error {
    io.printErrLn("bad configuration: {error.message}")
    return
}
// … use doc …
delete doc
```

#### `parseDepth`
```fly
public JsonValue parseDepth(const string src, const int maxDepth)
```
`parse` with another nesting limit: `maxDepth` arrays/objects may enclose one
another (the root counts as one), deeper fails with `JsonError.TOO_DEEP`. A
`maxDepth` below `1` accepts no array or object.
Raise it only as far as the stack of the parsing thread allows — every level
costs a few hundred bytes of stack.

---

### `JsonValue`

The functions below are methods of `JsonValue`.

#### `kind` and the predicates
```fly
public enum JsonKind { NULL, BOOL, NUMBER, STRING, ARRAY, OBJECT }

public JsonKind kind()
public bool isNull()
public bool isBool()
public bool isNumber()
public bool isString()
public bool isArray()
public bool isObject()
```

#### `asBool` · `asString` · `asInt` · `asLong` · `asNumber`
```fly
public bool asBool()
public string asString()
public int asInt()
public long asLong()
public double asNumber()
```
`asString` also returns a **number's raw literal text**. `asInt` and `asLong` take
the integral part of that literal (a leading `-` is honoured, a fraction or exponent
ignored). `asNumber` is the literal's value as the nearest `double`.

Each fails with `JsonError.WRONG_KIND` when the value is of another kind, and the
three that give a number with `StrError.OUT_OF_RANGE` when it does not fit. Ask the
kind first when the document may hold another.

#### `size` · `at`
```fly
public int size()
public JsonValue at(const int i)
```
Array length, and element `i`. `size` is `0` for a value that is not an array.
`at` fails with `JsonError.WRONG_KIND` when the value is not an array, and with
`RuntimeError.INDEX` when `i` is out of range.

#### `keyCount` · `keyAt` · `has` · `get` · `find`
```fly
public int keyCount()
public string keyAt(const int i)
public bool has(const string key)
public JsonValue get(const string key)
public bool, JsonValue find(const string key)
```
Object members, in **insertion order**. `keyCount` is `0` and `has` is `false`
for a value that is not an object.

- `keyAt` fails with `JsonError.WRONG_KIND` when the value is not an object, and
  with `RuntimeError.INDEX` when `i` is out of range.
- `get` fails with `JsonError.WRONG_KIND` when the value is not an object, and with
  `JsonError.NO_MEMBER` when the object has no such member.
- `find` says whether there is a member `key`, and gives it: `false` and `null` when
  there is none, or when the value is not an object. It never fails.

```fly
bool found = false
JsonValue port = null
found, port = doc.find("port")
int n = 8080
if found {
    n = port.asInt()
}
```

#### `add` · `put`
```fly
public void add(x)                       // append to an array
public void put(const string key, x)     // set a member of an object
```
`x` is a `string`, a number, a `bool` or a `JsonValue`. `put` of a key that is
already there keeps its position and deletes the old value.

They fail with `JsonError.WRONG_KIND` when the value is not an array (an object),
with `HAS_PARENT` when `x` already belongs to another value, and with `CYCLE` when
`x` holds the value it would go into. Nothing changes then, and `x` is still the
caller's.

#### `write` · `writePretty`
```fly
public string write()
public string writePretty(const int indent)
```
`write` is the compact form. `writePretty` puts `indent` spaces per nesting level
and one value per line; `indent <= 0` behaves exactly like `write`.

---

### Building

#### `newObject` · `newArray` · `newNull` · `newValue` · `newNumber`
```fly
public JsonValue newObject()
public JsonValue newArray()
public JsonValue newNull()
public JsonValue newValue(x)                         // a string, a number, a bool
public JsonValue newNumber(const string literal)
```
`newValue` makes a value of its own: `add` and `put` take `x` as it is. A
floating-point number is written as the shortest text that reads back as it; `inf`
and `nan` have no JSON spelling and become `null`. A string is kept **raw**, and
escaped when it is written. `newNumber` takes the literal text verbatim.

---

### Escaping

#### `escape` · `unescape`
```fly
public string escape(const string s)
public string unescape(const string s)
```
The JSON-escaped **body** of a string, without the surrounding quotes, and its
inverse. `escape` never fails. `unescape` decodes the full escape set including
`\uXXXX` and surrogate pairs (UTF-8 encoded); it fails with
`JsonError.BAD_ESCAPE`, `BAD_UNICODE_ESCAPE` or `UNPAIRED_SURROGATE`.

```fly
import fly.json
import fly.json.JsonValue
import fly.os.io

void main() {
    JsonValue root = json.newObject()
    root.put("name", "fly")

    JsonValue tags = json.newArray()
    tags.add("lang")
    root.put("tags", tags)                // tags belongs to root

    string text = root.write()            // {"name":"fly","tags":["lang"]}
    io.printLn(text)

    JsonValue back = json.parse(text)     // fails with a JsonError on bad text
    io.printLn(back.get("name").asString())   // fly

    delete back
    delete root                           // tags too
}
```

> A JSON document can be written as a Fly string literal: `"{\"a\":1}"` is the
> text `{"a":1}`. A raw literal keeps its backslashes as written, so
> `"""{"s":"a\nb"}"""` holds the JSON escape `\n`.

---

## fly.net

TCP connections, UDP datagrams and poll sets, over IPv6 and IPv4.

```fly
import fly.net
```

From 0.21.0 (fly-lang/fly#481) a socket is an object of one of four classes, and
`delete` closes it. An address is an `Address`, a struct. Up to 0.20.0 every
socket was a `long`, an address an `int`, and only IPv4 worked: see
[From 0.20 to 0.21](#from-0-20-to-0-21).

| | |
|---|---|
| `Connection` | a TCP connection: sends and receives bytes |
| `Listener` | waits for TCP connections on a port |
| `UdpSocket` | sends and receives datagrams |
| `PollSet` | watches many sockets from one thread |

```fly
import fly.net
import fly.net.Connection
import fly.os.io

void main() {
    Connection c = new Connection("example.org", 80, 5000)
    c.sendStr("HEAD / HTTP/1.1\r\nHost: example.org\r\nConnection: close\r\n\r\n")
    io.printLn(c.recvAll())
    delete c
}
```

**An operation that does not succeed fails with a `NetError`**, the same constant
on Windows, Linux and macOS. The end of the data is not a failure: a receive
returns `0`, or `""`. The message has the operation, the host or address and the
port where there is one, and the system's code, `cannot connect to 'example.org'
port 80 (os error 111)`; it never holds what was sent. `WOULD_BLOCK` has a fixed
message.

```fly
public enum NetError {
    NO_HOST = 1,          // no address for the host name
    REFUSED = 2,          // nobody listens on that port
    ADDRESS_IN_USE = 3,   // the port is taken
    TIMED_OUT = 4,        // the time given to the operation ran out
    WOULD_BLOCK = 5,      // a non-blocking socket has nothing to give, or no room, right now
    CLOSED = 6,           // the connection is gone: reset, closed by the peer, never made
    OTHER = 7,            // any other reason: the message has the system's code
    BAD_ADDRESS = 8,      // parseAddress() of a text that is no address
    NOT_WATCHED = 9       // a socket that is not in the poll set
}
```

Any operation on a socket can fail with `NetError.CLOSED` or `OTHER`; the entries
below name the other constants.

### Address

```fly
public struct Address
```
The address of a machine, IPv4 or IPv6, without a port. It is only data: nothing
to delete, and it is copied like any struct.

#### `parseAddress` · `formatAddress`
```fly
public Address parseAddress(const string s)
public string formatAddress(const Address a)
```
From text and to text. `parseAddress` takes `"192.168.1.7"` and the IPv6 forms of
RFC 4291: `"2001:db8::1"`, `"::ffff:1.2.3.4"`, `"fe80::1%3"` with the number of
the interface. Anything else, a host name too, fails with
`NetError.BAD_ADDRESS`. `formatAddress` writes IPv6 as RFC 5952 asks: lower case,
no leading zeros, the longest run of zeros as `::`.

#### `ipv4` · `loopback` · `anyAddress`
```fly
public Address ipv4(const int a, const int b, const int c, const int d)
public Address loopback()
public Address anyAddress()
```
`ipv4(192, 168, 1, 7)`; `loopback()` is `127.0.0.1`, this machine alone;
`anyAddress()` is every address of this machine, IPv6 and IPv4 both, for a
`Listener` or a `UdpSocket`. A server that need not be reached from the network
listens on `loopback()`.

#### `resolve` · `reverseDns`
```fly
public List<Address> resolve(const string host)
public string reverseDns(const Address a)
```
`resolve` gives every address of a name, at most 32, in the order the system
prefers them; the caller deletes the list. An address written as text gives
itself. A name with no address fails with `NetError.NO_HOST`. `reverseDns` gives
the name registered for an address, `""` when there is none.

### Socket

```fly
public abstract class Socket
```
What a `Connection`, a `Listener` and a `UdpSocket` have in common.

| Method | |
|---|---|
| `int localPort()` · `Address localAddress()` | this end; the port the system chose when `0` was asked |
| `void setRecvTimeout(const int ms)` | a receive, or an `accept`, that waits longer fails with `NetError.TIMED_OUT`; `0` waits for ever |
| `void setSendTimeout(const int ms)` | the same for a send |
| `void setNonBlocking(const bool on)` | an operation that would wait fails at once with `NetError.WOULD_BLOCK` |
| `void setNoDelay(const bool on)` | a small write goes at once (`TCP_NODELAY`) |
| `void setKeepAlive(const bool on)` | the system probes an idle connection |
| `void setBroadcast(const bool on)` | a `UdpSocket` may send to a broadcast address |
| `void setLinger(const bool on, const int sec)` | on: `delete` waits up to `sec` seconds for the data not yet sent, and with `0` drops it |
| `void setRecvBuf(const int bytes)` · `void setSendBuf(const int bytes)` | the size of the system's buffers |
| `int sockError()` | the pending error, the system's own code; `0` when there is none |

### Connection

#### Constructors
```fly
public Connection(const string host, const int port)
public Connection(const string host, const int port, const int timeoutMs)
public Connection(const Address address, const int port)
public Connection(const Address address, const int port, const int timeoutMs)
```
Connect to a host by its name or address. Every address of the name is tried,
IPv6 and IPv4 in turn: when one has not answered after 250 ms the next starts
too, and the first to connect wins (RFC 8305). It fails with `NetError.NO_HOST`
for an unknown name, and as the first address failed when none answers.
`timeoutMs` bounds the whole attempt, and then each wait of a receive or a send.

#### Sending and receiving
```fly
public void sendStr(const string data)
public void sendAll(const pointer buf, const int n)
public long send(const pointer buf, const int n)
public string recvStr(const int max)
public string recvAll()
public string recvUpTo(const int limit)
public long recvExact(const pointer buf, const int n)
public long recv(const pointer buf, const int n)
```
- `sendStr` and `sendAll` send everything. `send` makes one attempt and returns
  how many bytes went.
- `recvStr` and `recv` make one receive: what has come, up to the size given;
  `""` and `0` when the peer has closed.
- `recvAll` receives until the peer closes, at most 64 MiB; `recvUpTo` the same
  with a limit of yours.
- `recvExact` receives `n` bytes over as many receives as it takes, and returns
  how many came: fewer when the peer closed first.

#### `peerAddress` · `peerPort` · `shutdownWrite` · `shutdownBoth`
```fly
public Address peerAddress()
public int peerPort()
public void shutdownWrite()
public void shutdownBoth()
```
Who is at the other end. `shutdownWrite` says nothing more will be sent, and this
side can still receive; `shutdownBoth` also ends a receive that waits in another
thread.

### Listener

```fly
public Listener(const Address address, const int port)
public Listener(const Address address, const int port, const int backlog)
public Connection accept()
```
Waits for connections on a port of this machine; port `0` asks for a free one,
which `localPort()` tells. `backlog` connections may wait for `accept`, 128 when
it is not given. A port that is taken fails with `NetError.ADDRESS_IN_USE`.
`accept` waits for a connection, which the caller deletes; `setRecvTimeout`
bounds the wait.

```fly
import fly.net
import fly.net.Connection
import fly.net.Listener
import fly.os.io

void main() {
    Listener l = new Listener(net.loopback(), 0)
    Connection client = new Connection(net.loopback(), l.localPort())
    client.sendStr("ping")

    Connection c = l.accept()
    io.printLn(c.recvStr(64))      // ping

    delete c
    delete client
    delete l
}
```

### UdpSocket

```fly
public UdpSocket(const Address address, const int port)
public void sendTo(const pointer buf, const int n, const Address to, const int port)
public void sendStrTo(const string data, const Address to, const int port)
public long, Address, int recvFrom(const pointer buf, const int n)
public string, Address, int recvStrFrom(const int max)
```
`new UdpSocket(net.anyAddress(), 0)` sends anywhere and receives from anywhere. A
receive gives the datagram, and the address and port it came from.

- A datagram may be lost, and two may come in another order: use
  `setRecvTimeout`.
- One longer than the buffer loses its tail: Linux and macOS give the part that
  fits, Windows fails.
- An empty datagram is a message like another: `0` bytes are not an end.
- There is no connection: sending to a port nobody listens on succeeds.

### PollSet

```fly
public PollSet()
public void add(const Socket s, const int events)
public void set(const Socket s, const int events)
public void remove(const Socket s)
public int wait(const int timeoutMs)
public bool isReady(const Socket s, const int events)
public int count()
public Socket socketAt(const int i)
public int happened(const int i)
```
Watches many sockets from one thread. The events are `PollSet.READ` and
`PollSet.WRITE`, together with `|`; `PollSet.ERROR` and `PollSet.HANGUP` are told
without being asked. With `0` a socket stays in the set and is not watched.

- `wait` returns to how many sockets something happened, `0` when the time ran
  out; `0` does not wait, a negative time waits for ever.
- `isReady` asks about one socket; `socketAt` and `happened` go through a large
  set once.
- The sockets stay yours: take one out of the set before deleting it. `set`,
  `remove` and `isReady` of a socket that is not there fail with
  `NetError.NOT_WATCHED`.
- A closed peer is `READ` on Linux and macOS, and the receive gives `0`; on
  Windows it is `HANGUP` alone. Wait for `READ`, and try the receive when `READ`,
  `HANGUP` or `ERROR` happened.

```fly
import fly.net
import fly.net.PollSet
import fly.net.UdpSocket
import fly.os.io

void main() {
    UdpSocket a = new UdpSocket(net.loopback(), 0)
    UdpSocket b = new UdpSocket(net.loopback(), 0)
    PollSet set = new PollSet()
    set.add(a, PollSet.READ)
    set.add(b, PollSet.READ)

    a.sendStrTo("hi", net.loopback(), b.localPort())
    set.wait(1000)
    if set.isReady(b, PollSet.READ) {
        string text = ""
        text, _, _ = b.recvStrFrom(100)
        io.printLn(text)           // hi
    }
    delete set
    delete a
    delete b
}
```

---

## fly.net.tls

TLS over a connection of `fly.net`.

```fly
import fly.net.tls
```

| Platform | Backend | |
|---|---|---|
| Windows | Schannel | always there, from 0.21.0 (fly-lang/fly#482); TLS 1.3 on Windows 11 and Server 2022 |
| Linux | OpenSSL 3 | in a program built with [`--tls`](@/docs/0.23.0/Fly-CLI.md) |
| macOS | OpenSSL 3 | in a program built with `--tls` |

```fly
public enum TlsError {
    NOT_AVAILABLE = 1,    // no TLS backend is linked into this program
    BAD_CERTIFICATE = 2,  // the server's certificate was refused: not trusted, expired, another name
    HANDSHAKE = 3,        // the two sides did not agree on a session
    OTHER = 4             // a read or a write on the session failed
}
```

#### `available`
```fly
public bool available()
```
Is there a TLS backend in this program? Without one every `TlsConnection` fails
with `TlsError.NOT_AVAILABLE`.

#### `TlsConnection`
```fly
public class TlsConnection : Connection

public TlsConnection(const string host, const int port)
public TlsConnection(const string host, const int port, const bool verify, const int timeoutMs)
public TlsConnection(const Connection plain, const string host)
public TlsConnection(const Connection plain, const string host, const bool verify)
```
A `Connection` whose bytes are encrypted: code that takes a `Connection` works
with both, and `delete` ends the session and closes the connection.

- The certificate must be valid and carry the name `host`. `verify = false`
  accepts **any** certificate: only for a host whose own certificate you already
  trust by other means.
- It fails with a `NetError` when the connection cannot be made, and with a
  `TlsError` when the session cannot.
- The last two constructors start a session on a connection already made, for a
  protocol that begins in the clear. The connection moves into the
  `TlsConnection`; `delete` the old object as usual.
- A `TlsConnection` in a `PollSet` may hold bytes already decrypted that the
  system knows nothing of: receive until `WOULD_BLOCK` before waiting again.

```fly
import fly.net.Connection
import fly.net.tls.TlsConnection
import fly.os.io

void main() {
    Connection c = new TlsConnection("example.org", 443)
    c.sendStr("HEAD / HTTP/1.1\r\nHost: example.org\r\nConnection: close\r\n\r\n")
    io.printLn(c.recvAll())
    delete c
}
```

---

## fly.net.http

An HTTP/1.1 client and server.

```fly
import fly.net.http
```

```fly
import fly.net.http
import fly.net.http.Response
import fly.os.io

void main() {
    Response r = http.get("https://example.org/")
    io.printLn("{r.status}, {http.header(r, "Content-Type")}")
    io.printLn(r.body)
}
```

From 0.21.0 (fly-lang/fly#482, fly-lang/fly#483) requests and responses are
structs, only data with nothing to delete. Up to 0.20.0 they were strings to
build and to take apart: see [From 0.20 to 0.21](#from-0-20-to-0-21).

**A status is not a failure**: a 404 is a `Response` whose `status` is 404. A
request fails when it gets no valid response: with a `NetError`, a `TlsError`, or
an `HttpError`.

```fly
public enum HttpError {
    BAD_URL = 1,              // no host, not http or https, a wrong port, a user in it
    BAD_RESPONSE = 2,         // no response, or one that is not HTTP: cut short, no status line
    TOO_MANY_REDIRECTS = 3,   // more redirects than maxRedirects
    NO_HEADER = 4,            // header() of a header the message does not have
    NO_PARAMETER = 5,         // queryParam() of a parameter the request does not have
    TOO_LARGE = 6,            // more headers, or a longer body, than the limit
    BAD_HEADER = 7,           // a method or a header that cannot be sent: a line break in it, no name
    UNSAFE_REDIRECT = 8       // a redirect from https to http
}
```

`https` needs a TLS backend: always there on Windows, with
[`--tls`](@/docs/0.23.0/Fly-CLI.md) on Linux and macOS. Without one an `https` URL fails
with `TlsError.NOT_AVAILABLE`, and nothing is sent in the clear instead.

### Request and Response

```fly
public struct Request {
    string method = "GET"
    string url                    // the whole URL; in a Server what followed the method, "/pkg?x=1"
    string path                   // the two parts of `url` around the '?', filled in a Server
    string query
    string headers                // one "Name: value" a line
    string body
    int timeoutMs = 30000         // the longest wait to connect, and for each receive and send
    int maxBody = 67108864        // the longest body of the response; download() has no limit
    int maxRedirects = 10         // redirects followed; 0 gives back the redirect itself
}

public struct Response {
    int status = 200
    string headers                // one "Name: value" a line
    string body
    string url                    // the URL that answered, after the redirects
}
```

#### `header` · `findHeader` · `setHeader`
```fly
public string header(const Request q, const string name)
public string header(const Response r, const string name)
public bool, string findHeader(const Request q, const string name)
public bool, string findHeader(const Response r, const string name)
public void setHeader(const Request q, const string name, const string value)
public void setHeader(const Response r, const string name, const string value)
```
The case of a name does not matter. `header` fails with `HttpError.NO_HEADER`
when the header is not there, `findHeader` tells. `setHeader` replaces the value
it had; a line break in a name or a value fails with `HttpError.BAD_HEADER`: it
would add another header. `Content-Length`, `Connection` and `Transfer-Encoding`
are written by the client and the server, whatever the message says.

#### `queryParam` · `findQueryParam`
```fly
public string queryParam(const Request q, const string key)
public bool, string findQueryParam(const Request q, const string key)
```
A parameter of the query, as it was sent: `codec.percentDecode` decodes it.
`queryParam` fails with `HttpError.NO_PARAMETER` when it is not there.

#### `reply` · `statusText` · `basicAuth`
```fly
public Response reply(const int status, const string contentType, const string body)
public string statusText(const int status)
public string basicAuth(const string user, const string password)
```
`reply(404, "text/plain", "not here")` makes a response. `statusText(404)` is
`"Not Found"`, `"Unknown"` for a status it does not know. `basicAuth` is the
value of an `Authorization` header: it hides nothing, use it over `https` only.

### Asking

#### `get` · `send`
```fly
public Response get(const string url)
public Response send(const Request q)
```
`get` is `send` of a request with only the URL.

```fly
Request q = {method = "POST", url = "https://example.org/new", body = "\{\"a\":1\}", timeoutMs = 5000}
http.setHeader(q, "Content-Type", "application/json")
Response r = http.send(q)
```

**Redirects** are followed, at most `maxRedirects`; one more fails with
`HttpError.TOO_MANY_REDIRECTS`.
- After 303, and after 301 and 302 of a `POST`, the next request is a `GET` with
  no body; 307 and 308 repeat the request as it was.
- `Authorization` and `Cookie` are not sent to another host, scheme or port.
- From `https` to `http` it fails with `HttpError.UNSAFE_REDIRECT`.

#### `download`
```fly
public Response download(const string url, const string file)
public Response download(const Request q, const string file)
```
Writes the body to `file` as it comes, however long it is. Only a 2xx response is
written: for any other the file is left alone and the body is in the response. The
bytes go to `<file>.part`, which takes the place of `file` when the whole body is
there: a download that fails leaves the old file.

#### `Client`
```fly
public class Client

public Client()
public Response send(const Request q)
```
Keeps its connections open, one for each server, and uses them again: several
requests to one server cost one connection, and one TLS session. `delete` closes
them. One thread at a time uses a `Client`.

#### `Multipart`
```fly
public class Multipart

public Multipart()
public void addField(const string name, const string value)
public void addFile(const string name, const string filename, const string contentType, const string content)
public string contentType()
public string finish()
```
The body of a form with files. The boundary between the parts is random.

```fly
Multipart m = new Multipart()
m.addField("name", "fly")
m.addFile("pkg", "fly.tgz", "application/gzip", fs.readBytes("fly.tgz"))
Request q = {method = "POST", url = "https://example.org/upload", body = m.finish()}
http.setHeader(q, "Content-Type", m.contentType())
delete m
Response r = http.send(q)
```

### URLs

#### `urlScheme` · `urlHost` · `urlPort` · `urlPath` · `resolveUrl`
```fly
public string urlScheme(const string url)
public string urlHost(const string url)
public int urlPort(const string url)
public string urlPath(const string url)
public string resolveUrl(const string base, const string location)
```
- `urlPort` is 443 for `https` and 80 for the rest when the URL names none; a
  port that is not a number up to 65535 fails with `HttpError.BAD_URL`.
- `urlHost` gives an IPv6 address without its brackets.
- `urlPath` is the path and the query, `/` when there is none. The part after `#`
  is never sent.
- `resolveUrl` gives the URL a link of the page `base` stands for:
  `resolveUrl("http://a.b/dir/page", "../x")` is `http://a.b/x`. `""` when
  `location` is empty or `base` has no host.

### Server

```fly
public class Server

public int maxHeaders = 65536       // the longest head of a request, 431 past it
public int maxBody = 10485760       // the longest body of a request, 413 past it
public int timeoutMs = 30000        // the time to send a request, 408 past it, and to take the response
public (int)(const Request) admit   // asked before the body is received (from 0.22.0)

public Server(const (Response)(const Request) answer)
public Server(const (Response)(const Request) answer, const int threads)
public void run(const Address address, const int port)
public void listen(const Address address, const int port)
public void run()
public int port()
public void stop()
```

A server is a function from a request to a response.

```fly
import fly.net
import fly.net.http
import fly.net.http.Request
import fly.net.http.Response
import fly.net.http.Server

void main() {
    Server s = new Server((const Request q) {
        if q.path == "/hello" {
            return http.reply(200, "text/plain", "hello")
        }
        return http.reply(404, "text/plain", "not here")
    })
    s.run(net.loopback(), 8080)
    delete s
}
```

- **One loop talks to all the clients**: one that sends nothing, or takes its
  response slowly, holds nobody.
- The function runs on the same thread, one request at a time: what it uses needs
  no `Mutex`. With `threads` it runs on that many, and what it shares is yours to
  protect. A function that takes long holds the others unless there are threads.
- **A function that fails** gives a 500 that says nothing of the reason, which
  goes to [`fly.log`](#fly-log), and the server goes on.
- Connections are kept open between requests; `Expect: 100-continue`, chunked
  requests and `HEAD` are handled. A request that is not well formed gets a 400.
- **`admit`** (from 0.22.0) is asked when the headers of a request are here and
  its body is not: `0` to go on, or the status that refuses it. A client that may
  not send is so answered before it sends. The request has no body yet. It runs on
  the thread of `run()` whatever the number of threads, and one that fails gives a
  500. Until it is given, every request goes on.

  ```fly
  s.admit = (const Request q) {
      if q.method == "POST" && isAllowed(q) == false {
          return 401
      }
      return 0
  }
  ```
- `run(address, port)` is `listen` and `run()`. After `listen` the port is taken:
  a client may connect, and waits for `run()`. Port `0` asks for a free one, which
  `port()` tells. `listen` fails with a `NetError` when it cannot.
- `stop`, from another thread or from the function, ends `run()`: no new request
  is taken, and those being answered are finished first. The server can then run
  again.
- There is no `https` on this side: put a proxy such as nginx or Caddy in front.

---

## fly.targz

Gzip decompression (DEFLATE) and the ustar archive format — pure Fly, no FFI, no
platform branches. This is what removes `tar` from the package-manager path.

```fly
import fly.targz
```

Compression is deliberately **not** implemented: nothing in the toolchain
produces archives, only consumes them.

A stream or an archive that cannot be read fails with a constant of
`TarGzError`, the error enum of the module (from 0.21.0; up to 0.20.0 every
entry point took an `int errOut` with the same numbers). Inflating an empty
stream gives `""`, which is not a failure.

| Constant | Number | Meaning |
|---|---|---|
| `TRUNCATED` | 1 | truncated input — the input ends before its content does |
| `NOT_GZIP` | 2 | not a gzip stream (bad magic) |
| `UNSUPPORTED` | 3 | unsupported gzip method or reserved flag |
| `BAD_BLOCK` | 4 | invalid DEFLATE block type |
| `BAD_CODE` | 5 | invalid Huffman code |
| `BAD_DISTANCE` | 6 | a back-reference pointing before the start of the output |
| `BAD_CHECKSUM` | 7 | CRC-32 mismatch — the payload is corrupt |
| `BAD_SIZE` | 8 | ISIZE mismatch — the payload is truncated |
| `BAD_HEADER` | 9 | a tar header that is damaged, or not a tar header |
| `NOT_WRITTEN` | 10 | an entry could not be written to disk |
| `UNSAFE_PATH` | 11 | an entry whose path escapes the destination directory |
| `BAD_LENGTH` | 12 | a stored block whose NLEN is not the one's complement of its LEN |
| `TOO_LARGE` | 13 | the decompressed output would exceed the size limit |

```fly
handle {
    targz.extractTarGz("pkg.tar.gz", "deps/pkg")
}
if error {
    if error.code == TarGzError.UNSAFE_PATH {
        io.printErrLn("the archive writes outside deps/pkg: refused")
    }
    fail error
}
```

**Size limit** (from 0.16.0). DEFLATE expands up to about 1032:1, so a 1 MB
"zip bomb" asks for 1 GB and a few MB more used to exhaust memory or overflow the
output size. `inflate`, `gunzip` and `extractTarGz` stop at **256 MiB** of output
with `TarGzError.TOO_LARGE`; `inflateMax`, `gunzipMax` and `extractTarGzMax` take another
limit, up to `2147483647` bytes. `gunzip` fails at once when the size its trailer
declares is already past the limit. No expansion ratio is checked: DEFLATE bounds
the ratio itself, and the size limit is what bounds memory.

### Decompression

#### `isGzip`
```fly
public bool isGzip(const string data)
```
`true` when the data starts with the gzip magic and names DEFLATE as its method.
Cheap enough to use as a dispatch test.

#### `gunzip` · `gunzipMax`
```fly
public string gunzip(const string data)
public string gunzipMax(const string data, const int maxBytes)
```
Decompresses a complete gzip member and **verifies** it: the CRC-32 catches
corruption in transit and the ISIZE catches truncation, which a CRC alone would
miss on a stream that happens to end at a block boundary. `""` is an empty
file. At most 256 MiB of output, or `maxBytes`.

Fails with `TarGzError.NOT_GZIP` when the data is not a gzip stream, with
`UNSUPPORTED` for a method or a flag that is not supported, with `BAD_CHECKSUM`
or `BAD_SIZE` when the content does not match its trailer, with `TOO_LARGE`
past the limit, and with the constants of `inflate` for a damaged stream.

#### `inflate` · `inflateMax`
```fly
public string inflate(const string data)
public string inflateMax(const string data, const int maxBytes)
```
Decompresses a raw DEFLATE stream, with no gzip or zlib wrapper. At most 256 MiB
of output, or `maxBytes`.

Fails with the `TarGzError` that names the damage: `TRUNCATED`, `BAD_BLOCK`,
`BAD_CODE`, `BAD_DISTANCE`, `BAD_LENGTH`; and with `TOO_LARGE` past the limit.

---

### Reading an archive

#### `TarReader`
```fly
public class TarReader {
    public TarReader(const string archive)
    public bool next()
    public string name()
    public long size()
    public int type()
    public bool isFile()
    public bool isDir()
    public string data()
}
```
The entries of an archive held in memory, one at a time. `new TarReader(archive)`
fails with `TarGzError.TRUNCATED` when the text is too short to hold one header.
`next` moves to the next **real** entry — GNU long-name and pax extension records
are consumed rather than reported — and returns `false` at the end of the archive,
and only then. A damaged archive fails with `TarGzError.BAD_HEADER`: a header that
fails its checksum, or one that claims more data than the archive holds (a hostile
size such as 2^31 is `BAD_HEADER`, not an overflow).

The other methods tell about the current entry, and do not fail. `type` is the raw
typeflag (`48`/`0` regular, `53` directory, `50` symbolic link); `isFile` and
`isDir` spare the caller the ASCII codes.

```fly
TarReader t = new TarReader(data)
while t.next() {
    io.printLn(t.name())
}
delete t
```

---

### Extracting

#### `safeName`
```fly
public bool safeName(const string name)
```
Rejects any entry path that would write outside the destination: an absolute
path, a Windows drive-qualified path, or one containing a `..` segment.
Archives arrive off the network from a package registry; without this check a
hostile — or merely careless — tarball can drop a file anywhere the compiler
can write.

#### `extractTar` · `extractTarGz` · `extractTarGzMax`
```fly
public void extractTar(const string data, const string destDir)
public void extractTarGz(const string archivePath, const string destDir)
public void extractTarGzMax(const string archivePath, const string destDir, const int maxBytes)
```
Unpack an in-memory ustar archive, or read a `.tar.gz` from disk, verify it and
unpack it — creating parent directories as needed. `extractTarGz` is the whole
of what `tar -xzf` was being spawned for. The uncompressed archive may be
256 MiB at most, or `maxBytes` for `extractTarGzMax`.

They return nothing and fail at the first problem; the entries before it stay
on disk. (Up to 0.20.0 they returned a `bool` and took an `errOut`.)

- `TarGzError.UNSAFE_PATH`: an entry whose path leaves `destDir` (see `safeName`).
- An entry or a directory that cannot be written fails with the `FsError` of
  the write (`ACCESS_DENIED`, `DISK_FULL`…), or with `TarGzError.NOT_WRITTEN`
  when the write reported nothing and the file is not there.
- `TarGzError.TRUNCATED`, `BAD_HEADER`: the archive is too short or damaged.
- `extractTarGz` and `extractTarGzMax` also fail as `gunzip` does (`NOT_GZIP`,
  `BAD_CHECKSUM`, `TOO_LARGE`…, nothing extracted), and with
  `FsError.NOT_FOUND` when `archivePath` does not exist.

---

## fly.log

Leveled logging with timestamps, an optional file sink, and the function-trace
hooks behind the compiler's [`--trace-calls`](@/docs/0.23.0/Fly-CLI.md)
instrumentation.

```fly
import fly.log
import fly.log.LogLevel
```

Every line goes to **stderr** as
`YYYY-MM-DD HH:MM:SS [LEVEL] #N file.fly:LINE message`;
`setFile` mirrors it into an append-mode file as well. A message prints when
its level's value is **≤** the configured threshold: `ERROR` passes every
threshold, `TRACE` only the most verbose one.

The threshold is lazy: the first emission (or `getLevel`/`isOff`) reads the
**`FLY_LOG_LEVEL`** environment variable — a level name in any case, or `off`
to silence everything; unset or unknown falls back to `INFO`. A program that
calls `setLevel`/`setLevelName`/`setOff` first wins, and the environment is
never consulted. So an instrumented binary is **silent by default** and turns
into a tracer with nothing but `FLY_LOG_LEVEL=trace` in the environment.

**The thread and the place of a line** (from 0.21.0, fly-lang/fly#468). Every
line says who wrote it and where:

```text
2026-12-13 20:11:08 [WARN] #0 main.fly:24 start
2026-12-13 20:11:08 [INFO] #1 main.fly:9 working
2026-12-13 20:11:08 [INFO] #2 main.fly:9 working
```

- `#N` is the thread: `#0` is the thread of `main`, also in a program with one
  thread. A thread started with [`fly.sync.spawn`](#fly-sync) gets the next
  number, 1, 2, …, when it is started, and a number is never given again in the
  same run; when the same thread always starts the threads, each has the same
  number at every run. It is a number of Fly, not the identifier of the
  operating system. A program with one thread asks the system nothing for it.
- `file.fly:LINE` is where the call to `fly.log` is written: the name of the
  file, without its directory, and the line. The compiler knows it when it
  compiles the call and passes it as a fixed text: nothing is looked up at run
  time. A function of your own that wraps `log.warn` shows the line inside it.
  A line has no place when the program was built with
  [`--no-error-trace`](@/docs/0.23.0/Fly-CLI.md), which keeps every file name out of
  the executable (`[WARN] #1 slow answer`), and when the function was called
  through a function value (`(void)(const string) say = log.warn`).

Up to 0.20.0 a line was `YYYY-MM-DD HH:MM:SS [LEVEL] message`: a program that
reads its own log has two more fields to skip.

Writing a line to stderr never fails: a line that cannot be written is dropped.

### Levels

```fly
public enum LogLevel { ERROR, WARN, INFO, DEBUG, TRACE }
```

The severity ladder. `.value` runs `1` (`ERROR`) to `5` (`TRACE`); `.name` is
the tag printed between brackets.

#### `setLevel`
```fly
public void setLevel(const LogLevel level)
```
Sets the threshold. A message prints when its level's value is ≤ this one.

#### `setLevelName`
```fly
public void setLevelName(const string name)
```
`setLevel` by name, case-insensitive (`"error"`…`"trace"`); `"off"` behaves
like `setOff`. An unknown name is ignored.

#### `setOff` · `isOff`
```fly
public void setOff()
public bool isOff()
```
`setOff` silences every level — there is deliberately no `OFF` enum entry, so
"off" is a state, not a level. `isOff` reports it.

#### `getLevel`
```fly
public LogLevel getLevel()
```
The effective threshold (reading the environment first if nothing was set).
When `isOff()` it returns `ERROR`, the least verbose defined entry — check
`isOff()` to distinguish.

#### `parseLevel` · `isLevelName`
```fly
public LogLevel parseLevel(const string name)
public bool isLevelName(const string name)
```
Name → entry, case-insensitive; an unknown name parses to `INFO`.
`isLevelName` tells whether the name is one of the five entries.

#### `setFile`
```fly
public void setFile(const string path)
```
Mirrors every printed line into `path`, appending (the file is created on the
first write). The stderr sink stays active.

#### `reset`
```fly
public void reset()
```
Back to the pristine state: threshold unset (the next emission re-reads
`FLY_LOG_LEVEL`), depth zero, file sink off. Mainly for tests.

### Messages

#### `trace` · `debug` · `info` · `warn` · `err`
```fly
public void trace(const string msg)
public void debug(const string msg)
public void info(const string msg)
public void warn(const string msg)
public void err(const string msg)
```
One function per level. The ERROR-level one is `err`, not `error` — `error` is
a reserved type keyword (the `io.printErr` precedent).

```fly
log.setLevel(LogLevel.DEBUG)
log.info("server listening")     // 2026-07-31 15:00:27 [INFO] #0 main.fly:12 server listening
log.debug("cache warmed")        // printed: DEBUG ≤ DEBUG
log.trace("byte-level detail")   // filtered: TRACE > DEBUG
```

### Call tracing

Three public functions print at `TRACE`, for instrumentation written by hand.

#### `enter`
```fly
public void enter(const string name)
```
Logs `> name`.

#### `exit` · `exitFail`
```fly
public void exit(const string name)
public void exitFail(const string name)
```
Log `< name` — or `<! name` for a function left through an unhandled `fail`.

The lines are not indented (from 0.21.0, fly-lang/fly#468): the thread number,
and `>` and `<` of the same name, follow a call. Up to 0.20.0 they were indented
by two spaces per call, counted once for the whole program, so two threads
indented each other's lines.

The compiler's [`--trace-calls`](@/docs/0.23.0/Fly-CLI.md#trace-calls-function-call-tracing)
logs every call of a program the same way, with the values it takes and
returns and the failure that leaves it (from 0.20.0). For that it calls
functions of `fly.log` that are not public (`tracing`, `enterWith`, `exitWith`,
`exitFailWith`, `quoted`, `ref`), by their symbols. The place of a line reaches
`fly.log` the same way: a call to `trace`, `debug`, `info`, `warn`, `err`,
`enter`, `exit` or `exitFail` is compiled as a call to a function of the same
name that also takes the place and is not public.

> The mangled symbols of those functions are part of the compiler's ABI.
> Renaming them or changing their signatures breaks the instrumentation (the
> compiler's CodeGenTraceSuite pins the symbols).

---

## fly.meta

The schema of a project's `Manifest.fly` (from 0.16.0 a module of the library, `std/lib/meta.fly`; before, it was compiled by its test alone and the toolchain did not ship it). A manifest is a class extending `fly.meta.Manifest` whose fields are filled with literal initialisers:

```fly
import fly.meta.*

class Manifest : fly.meta.Manifest {
    string name = "hello"
    string version = "0.1.0"
    Target[] targets = { new Target("hello", "src/main.fly", "") }
}
```

The classes are data only: fields, no methods, no initialisers.

| Class | Models |
|---|---|
| `Manifest` | the whole manifest: metadata, `registries`, `targets`, `profiles`, `dependencies`, `devDependencies`, `release` |
| `Target` | an executable or a library: sources, output name and directory, libraries, copies, run-time paths |
| `Profile` | a named set of build settings |
| `Dependency` | a dependency from a registry, a git repository (at a tag) or a path: `name`, `version`, `registry`, `git`, `path` |
| `Registry` | a registry dependencies are fetched from (`name`, `url`) |
| `Lockfile`, `LockedPackage` | `Lock.fly`, written by `fly build`: each package by its `name`, `version` and `checksum` |

The meaning of each field is in [The manifest](@/docs/0.23.0/Fly-CLI.md#manifest-schema). `fly.meta.package` is a different module: the one `fly build` generates for an executable, with the `name()`, `version()` and `description()` of its manifest.

---

## fly.error

The failures the language raises by itself (from 0.20.0). A check of the language that does not hold fails with one of these codes; after a `handle`, `error.code` compared with a constant of `RuntimeError` tells which one (see [Handle Statement](@/docs/0.23.0/Fly-Language-Reference.md#9-7-4-handle-statement)).

```fly
import fly.error.RuntimeError
```

#### `RuntimeError`
```fly
public enum RuntimeError
```

| Constant | Value | Raised by |
|---|---|---|
| `CONTAINER_CHANGED` | `2988` | a `fly.data` container changed while a `for … in` walked it |
| `INDEX` | `2989` | an index out of range: an array subscript, a container, a string |
| `SHIFT` | `2990` | a shift count below `0` or not less than the width of the type |
| `CONVERSION` | `2991` | a cast of a floating-point value, or of NaN, to an integer type that cannot hold it |
| `ARRAY_SIZE` | `2992` | an array declared with a negative size |
| `NULL` | `2993` | a method call or a field access on a `null` reference |

```fly
int at(int[] xs, const int i) {
    int v = 0
    handle {
        v = xs[i]
    }
    if error.code == RuntimeError.INDEX {
        return -1
    }
    return v
}
```

An unhandled one is reported with its name: `error RuntimeError.INDEX (2989): index out of range at main.fly:4:9`. Compared with an integer, `error.code` is the number alone (`error.code == 2989`). A run-time error that stops the program (an integer overflow, a division by zero, memory that ran out) is not a failure and has no constant here.

The library raises two of these itself (from 0.21.0): `INDEX` for an index out of range in a string or a container (`str.substring`, `List.get`, `JsonValue.at`…), and `CONTAINER_CHANGED` from the iterators of `fly.data`. Every other failure of the library has the enum of its module: see [Error codes](#error-codes).

---

## Error codes

Every error enum of the library (from 0.21.0), with the number of each constant and when it is raised. A module fails with the constants of its own enum; where it calls another module, the failure of that module goes on unchanged (`fly.net.http` lets a `NetError` through, `fly.json` a `StrError`).

An index out of range in a container or a string is `RuntimeError.INDEX`, as in an array: `List.get`, `str.substring`, `str.charAt`, `JsonValue.at`. The same constant is raised for an empty range or a negative count (`math.randInt`, `crypto.randomLong`, `crypto.randomBytes`).

Import an enum by name to compare `error.code` with its constants:

```fly
import fly.os.fs
import fly.os.fs.FsError
import fly.error.RuntimeError
```

The comparison matches the enum and the number, so two enums that both have a `1` are never taken for one another. An unhandled failure is reported with its enum constant, its number, its message and its trace.

### `StrError`

The failures of `fly.str` (`import fly.str.StrError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_A_NUMBER` | `1` | the text does not spell a number |
| `OUT_OF_RANGE` | `2` | the number, or the length of the result, does not fit its type |
| `BAD_BASE` | `3` | the base of a number is not 2 to 36 |
| `BAD_FORMAT` | `4` | the format is not one `format` can write the value with |

### `CodecError`

The failures of `fly.codec` (`import fly.codec.CodecError`).

| Constant | Number | Raised when |
|---|---|---|
| `BAD_CHARACTER` | `1` | a character outside the alphabet |
| `BAD_LENGTH` | `2` | a length that cannot be valid |
| `BAD_PADDING` | `3` | bad padding (Base64 only) |
| `TRUNCATED_ESCAPE` | `4` | a percent escape cut by the end of the text |

### `JsonError`

The failures of `fly.json` (`import fly.json.JsonError`).

| Constant | Number | Raised when |
|---|---|---|
| `BAD_LITERAL` | `301` | a word that is not `true`, `false` or `null` |
| `UNEXPECTED_CHARACTER` | `302` | a byte that starts no value |
| `UNTERMINATED_STRING` | `303` | a string without its closing quote |
| `BAD_ESCAPE` | `304` | a backslash followed by none of the escapes |
| `BAD_ARRAY` | `305` | an array element followed by neither `,` nor `]` |
| `MISSING_KEY` | `306` | an object member that does not start with a string |
| `MISSING_COLON` | `307` | a key without its `:` |
| `BAD_OBJECT` | `308` | an object member followed by neither `,` nor `}` |
| `BAD_UNICODE_ESCAPE` | `309` | a `\u` escape without four hexadecimal digits |
| `UNPAIRED_SURROGATE` | `310` | half of a surrogate pair |
| `EXTRA_TEXT` | `311` | more text after the value |
| `BAD_NUMBER` | `312` | a number that JSON does not write that way |
| `CONTROL_CHARACTER` | `313` | a control byte that is not escaped, inside a string |
| `TOO_DEEP` | `314` | arrays and objects nested past the limit (512 for `parse`, the `maxDepth` of `parseDepth`) |
| `WRONG_KIND` | `315` | the value is not of the kind that was asked for |
| `NO_MEMBER` | `316` | the object has no member with that name |
| `HAS_PARENT` | `317` | `add` or `put` of a value that already belongs to an array or an object |
| `CYCLE` | `318` | `add` or `put` of a value into itself, or into something it holds |

### `TarGzError`

The failures of `fly.targz` (`import fly.targz.TarGzError`).

| Constant | Number | Raised when |
|---|---|---|
| `TRUNCATED` | `1` | the input ends before its content does |
| `NOT_GZIP` | `2` | not a gzip stream |
| `UNSUPPORTED` | `3` | a gzip compression method or flag that is not supported |
| `BAD_BLOCK` | `4` | an invalid DEFLATE block type |
| `BAD_CODE` | `5` | an invalid Huffman code |
| `BAD_DISTANCE` | `6` | a back-reference before the start of the output |
| `BAD_CHECKSUM` | `7` | the content does not match its CRC-32 |
| `BAD_SIZE` | `8` | the content does not have the size the trailer declares |
| `BAD_HEADER` | `9` | a tar header that is damaged, or not a tar header |
| `NOT_WRITTEN` | `10` | an entry that could not be written to disk |
| `UNSAFE_PATH` | `11` | an entry whose path leaves the destination directory (see `safeName`) |
| `BAD_LENGTH` | `12` | a stored block whose two lengths disagree |
| `TOO_LARGE` | `13` | more output than the limit (256 MiB, or the `maxBytes` of the `*Max` functions) |

### `DataError`

The failures of `fly.data` (`import fly.data.DataError`).

| Constant | Number | Raised when |
|---|---|---|
| `NO_KEY` | `1` | `get` of a key that is not in a `Map` or a `Tree` |
| `EMPTY` | `2` | `pop`, `dequeue` or `peek` on an empty container |

### `FsError`

The failures of `fly.os.fs` and `fly.os.io` (`import fly.os.fs.FsError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_FOUND` | `1` | no file or directory with that name, or one of its directories is missing |
| `ACCESS_DENIED` | `2` | the system does not allow it: permissions, a read-only file, a file in use |
| `ALREADY_EXISTS` | `3` | the name is already taken |
| `NOT_A_DIRECTORY` | `4` | a file where a directory is needed |
| `IS_A_DIRECTORY` | `5` | a directory where a file is needed |
| `NOT_EMPTY` | `6` | a directory that still has entries |
| `DISK_FULL` | `7` | no room left on the device |
| `OTHER` | `8` | any other reason: the message has the system's code |

### `EnvError`

The failures of `fly.os.env` (`import fly.os.env.EnvError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_SET` | `1` | `get` of a variable that is not set |
| `OTHER` | `2` | the system refused: the message has its code |

### `ProcError`

The failures of `fly.os.proc` (`import fly.os.proc.ProcError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_STARTED` | `1` | the program cannot be started: no such program, not a program, or the system refused |
| `OTHER` | `2` | any other reason |
| `TIMED_OUT` | `3` | the time given to the program ran out: it was stopped |
| `TOO_LARGE` | `4` | the program wrote more than `maxOutput`: it was stopped |

### `TimeError`

The failures of `fly.os.time` (`import fly.os.time.TimeError`).

| Constant | Number | Raised when |
|---|---|---|
| `BAD_FORMAT` | `1` | `parse` of a text that does not match its pattern |
| `NO_ZONE` | `2` | a time zone that does not exist, or a system without the data of the zones |

### `PathError`

The failures of `fly.os.path` (`import fly.os.path.PathError`).

| Constant | Number | Raised when |
|---|---|---|
| `NO_RELATIVE_PATH` | `1` | `rel` of two paths with no relative path between them |

### `NetError`

The failures of `fly.net` (`import fly.net.NetError`).

| Constant | Number | Raised when |
|---|---|---|
| `NO_HOST` | `1` | no address for the host name |
| `REFUSED` | `2` | nobody listens on that port |
| `ADDRESS_IN_USE` | `3` | the port is taken |
| `TIMED_OUT` | `4` | the time given to the operation ran out (`setRecvTimeout`, `setSendTimeout`) |
| `WOULD_BLOCK` | `5` | a non-blocking socket has nothing to give, or no room, right now |
| `CLOSED` | `6` | the connection is gone: reset, closed by the peer, never made |
| `OTHER` | `7` | any other reason: the message has the system's code |
| `BAD_ADDRESS` | `8` | `parseAddress` of a text that is no address |
| `NOT_WATCHED` | `9` | a socket that is not in the poll set |

### `TlsError`

The failures of `fly.net.tls` (`import fly.net.tls.TlsError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_AVAILABLE` | `1` | no TLS backend is linked into this program |
| `BAD_CERTIFICATE` | `2` | the server's certificate was refused: not trusted, expired, another name |
| `HANDSHAKE` | `3` | the two sides did not agree on a session |
| `OTHER` | `4` | a read or a write on the session failed |

### `CryptoError`

The failures of the keys of `fly.crypto` (`import fly.crypto.CryptoError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_AVAILABLE` | `1` | no library to sign or encrypt with: on Linux, a program built without `--tls` |
| `BAD_KEY` | `2` | the bytes of a key have the wrong length, or are not a valid key |
| `BAD_SIGNATURE` | `3` | the signature is not the one of this message by this key |
| `OTHER` | `4` | another failure of the system, with its number in the message |
| `NOT_AUTHENTIC` | `5` | `open` of a message that was changed or cut, or with another key or context |

### `CsvError`

The failures of `fly.csv` (`import fly.csv.CsvError`).

| Constant | Number | Raised when |
|---|---|---|
| `BAD_QUOTE` | `1` | a quote that is never closed, or text after a closing quote; the message starts with the line, `line 2: the quote is never closed` |
| `BAD_SEPARATOR` | `2` | a separator that is not one character, or is a quote or a line break |

### `RegexError`

The failures of `fly.regex` (`import fly.regex.RegexError`).

| Constant | Number | Raised when |
|---|---|---|
| `BAD_PATTERN` | `1` | an expression that cannot be read; the message starts with the character, `character 3: a group that is never closed` |
| `TOO_LARGE` | `2` | a count above 1000, more than 200 groups one inside the other, more than 10,000 steps |
| `BAD_REPLACEMENT` | `3` | in `replace`: `there is no group 5: the expression has 2`, or a `$` that means nothing |

### `ArgsError`

The failures of `fly.args` (`import fly.args.ArgsError`).

| Constant | Number | Raised when |
|---|---|---|
| `UNKNOWN_OPTION` | `1` | an option that was not declared: `unknown option '--prot'` |
| `MISSING_VALUE` | `2` | `option '--port' needs a value` |
| `UNEXPECTED_VALUE` | `3` | a value given to a flag: `option '--once' takes no value` |
| `NOT_DECLARED` | `4` | `get` or `has` of a name that was not declared; `get` of a flag |
| `BAD_DECLARATION` | `5` | `option` or `flag` with a name that is empty, starts with `-`, holds `=` or is already taken; a short name that is not one character |

### `HttpError`

The failures of `fly.net.http` (`import fly.net.http.HttpError`).

| Constant | Number | Raised when |
|---|---|---|
| `BAD_URL` | `1` | a URL without a host, not `http` or `https`, with a wrong port, or with a user in it |
| `BAD_RESPONSE` | `2` | no response, or one that is not HTTP: cut short, no status line |
| `TOO_MANY_REDIRECTS` | `3` | more redirects than `maxRedirects` |
| `NO_HEADER` | `4` | `header` of a header the message does not have |
| `NO_PARAMETER` | `5` | `queryParam` of a parameter the request does not have |
| `TOO_LARGE` | `6` | more headers, or a longer body, than the limit |
| `BAD_HEADER` | `7` | a method or a header that cannot be sent: a line break in it, no name |
| `UNSAFE_REDIRECT` | `8` | a redirect from `https` to `http` |

### `SyncError`

The failures of `fly.sync` (`import fly.sync.SyncError`).

| Constant | Number | Raised when |
|---|---|---|
| `NOT_STARTED` | `1` | the system could not start a thread |
| `CLOSED` | `2` | `send` on a closed channel |
| `BAD_ARGUMENT` | `3` | a value that cannot be: a negative capacity, a negative count |
| `THREAD_FAILED` | `4` | the body of a thread failed, and its own failure could not be carried over |
| `NOT_SUPPORTED` | `5` | the system does not have what was asked for |

### `RuntimeError`

The failures the language raises by itself, and the library for an index out of range (`import fly.error.RuntimeError`); see [fly.error](#fly-error).

| Constant | Number | Raised when |
|---|---|---|
| `CONTAINER_CHANGED` | `2988` | a container changed while a `for … in` walked it |
| `INDEX` | `2989` | an index out of range, of an array, a container or a string |
| `SHIFT` | `2990` | a shift count below 0 or past the width of the type |
| `CONVERSION` | `2991` | a floating-point value that the integer type cannot hold |
| `ARRAY_SIZE` | `2992` | an array declared with a negative size |
| `NULL` | `2993` | a member of a null reference |

---

## From 0.22 to 0.23

What to change in a project written for 0.22.0. The calls of the library keep their form.

- **`fly lock` is gone.** `fly build` writes `Lock.fly` and follows it. A `Lock.fly` of an earlier release stops the build: run `fly build --update` once, which takes the newest versions the manifest allows (fly-lang/fly#494, fly-lang/fly#224).
- **`Dependency` has five fields**: name, version, registry, git, path. A git dependency names a tag, in its version; a branch or a commit is refused. A tag written as before, in the fifth place, is read as a path and the manifest is refused (fly-lang/fly#494):

  ```fly
  new Dependency("util", "v1.0.0", "", "https://github.com/acme/util")
  ```

- **`local` is the registry of a dependency that names no other**, and a manifest cannot define a registry with that name (fly-lang/fly#494).
- **`fly-registry` is the registry of one machine.** Its upload token and limits, `--storage`, `--host`, `--port`, `--once` and the `/v1` routes are gone. Make a release with `fly release`; `fly registry start <address>:<port>` opens the registry to a network, to read only (fly-lang/fly#495, fly-lang/fly#496). Who runs a 0.22.0 `fly-registry` for other people should keep it, with its clients, on 0.22.0: a server for many people is planned apart (fly-lang/fly#493).
- **`FLYLANG_CACHE` and `FLY_HOME` are read no more.** `FLYLANG_HOME` names the directory of Fly, and the registry is always inside it. Nothing is moved: the packages are downloaded again, and `~/.flylang/cache` and `~/.fly/registry` can be deleted (fly-lang/fly#494).
- **`time.parse` refuses a date that does not exist**, such as month 13 or 30 February, with `BAD_FORMAT`; it used to return another date. `fly.csv` refuses a separator that is not a whole UTF-8 character (fly-lang/fly#491).
- **Build your programs again** to get the corrected runtime: the order in which objects left undeleted are released (fly-lang/fly#507, fly-lang/fly#508), and, on macOS, the end of a child process (fly-lang/fly#506).

---

## From 0.21 to 0.22

What to change in a project written for 0.21.0. No call of the library changes its form.

- **Build every library again.** A library built by 0.21.0 or earlier is refused, with an error that names it: the calling convention of a parameter that is not `const` changed (fly-lang/fly#502).
- **`fly add` and `fly remove` are gone.** Write the dependency in `Manifest.fly`, then run `fly lock` (fly-lang/fly#499). Where 0.21.0 or earlier rewrote the manifest of a package in a workspace, delete the `version` and `flyVersion` it added if the package should follow its workspace (fly-lang/fly#498).
- **On Windows a C function receives UTF-8**, as on Linux and macOS (fly-lang/fly#489): a call to a C function that converted the text to the system's code page must stop doing it.
- **A workspace manifest that is not valid stops the build of all its packages** (fly-lang/fly#489).
- **The package cache is `~/.flylang/cache`** (up to 0.22.0); the old `~/.fly/cache` is no longer read and can be deleted (fly-lang/fly#261).

---

## From 0.20 to 0.21

What changes in a program written for 0.20.0, module by module. The left column is the 0.20.0 form, the right one the 0.21.0 form.

Where a signature changed (a parameter removed, a `bool` result that became nothing, a `string` that became `bool, string`), the compiler reports every call to fix. The rows marked **`*`** are the ones to look for by hand: the code **still compiles, but now fails at run time** where it used to get a value that meant "no".

### `fly.str`

| 0.20.0 | 0.21.0 |
|---|---|
| `int n = str.toInt(s, e)` (also `toLong`, `toDouble`) | `int n = str.toInt(s)`; fails with `StrError.NOT_A_NUMBER` / `OUT_OF_RANGE` |
| `int at = str.indexOf(s, sub)` (`-1`) | `found, at = str.find(s, sub)` |
| `str.lastIndexOf(s, sub)` | `found, at = str.findLast(s, sub)` |
| `str.indexOfFrom(s, sub, from)` | `found, at = str.findFrom(s, sub, from)` |
| `str.substring(s, a, b)` cut to the string | **`*`** out of range, or `a > b`: fails with `RuntimeError.INDEX` |
| `str.charAt(s, i)` `""`, `str.charCode(s, i)` `-1` past the end | **`*`** fail with `RuntimeError.INDEX` |
| `str.repeat(s, n)` `""` when too long | **`*`** fails with `StrError.OUT_OF_RANGE` |
| `str.convert(n)`, `str.convertL(n)`, `str.convertD(x)` | `"{n}"`, `"{x}"`: the same text |

### `fly.codec`

| 0.20.0 | 0.21.0 |
|---|---|
| `codec.base64Decode(s, e)` (also `base64UrlDecode`, `percentDecode`, `hexDecode`) | `codec.base64Decode(s)`; fails with a `CodecError` |

### `fly.json`

| 0.20.0 | 0.21.0 |
|---|---|
| `pointer v = json.parse(s, e)`, `parseDepth(s, d, e)`; a partial tree to free | `JsonValue v = json.parse(s)`; fails with a `JsonError`, nothing to free |
| `json.freeValue(v)` | `delete v` |
| `json.isString(v)`, `json.asInt(v)`, `json.at(v, i)`, `json.write(v)`… | methods: `v.isString()`, `v.asInt()`, `v.at(i)`, `v.write()` |
| `json.kind(v) == 4` | `v.kind() == JsonKind.ARRAY` |
| `json.put(o, "k", json.newInt(3))`, `json.add(a, json.newString(s))` | `o.put("k", 3)`, `a.add(s)` |
| `json.newString(s)`, `newInt(n)`, `newDouble(d)`, `newBool(b)` | `json.newValue(x)` |
| a missing value is `0`, and every function takes it | it is `null`: a method on it fails with `RuntimeError.NULL` |
| `json.unescape(s, e)` | `json.unescape(s)`; fails with a `JsonError` |
| `json.get(v, key)` `0` when missing | **`*`** `v.get(key)` fails with `JsonError.NO_MEMBER`; `found, m = v.find(key)` |
| `json.at(v, i)` `0`, `json.keyAt(v, i)` `""` out of range | **`*`** fail with `RuntimeError.INDEX` |
| `asBool`, `asString`, `asInt`, `asNumber`, `at`, `keyAt`, `add`, `put` on another kind: `false`, `""`, `0`, nothing | **`*`** fail with `JsonError.WRONG_KIND` |
| `json.asInt` / `asNumber` out of range: `0` | **`*`** fail with `StrError.OUT_OF_RANGE` |

### `fly.targz`

| 0.20.0 | 0.21.0 |
|---|---|
| `targz.inflate(d, e)`, `inflateMax`, `gunzip`, `gunzipMax` | no `errOut`; fail with a `TarGzError` |
| `bool ok = targz.extractTar(d, dir, e)` (also `extractTarGz`, `extractTarGzMax`) | `targz.extractTar(d, dir)` returns nothing; fails with a `TarGzError` |
| `pointer h = targz.tarOpen(d)`, `0` when too short | `TarReader t = new TarReader(d)`; fails with `TarGzError.TRUNCATED` |
| `tarNext(h)` false + `tarErr(h)` | `t.next()` false at the end, fails with `TarGzError.BAD_HEADER` |
| `tarName(h)`, `tarSize(h)`, `tarType(h)`, `tarIsFile(h)`, `tarIsDir(h)`, `tarData(h)`, `tarFree(h)` | `t.name()`, `t.size()`, `t.type()`, `t.isFile()`, `t.isDir()`, `t.data()`, `delete t` |

### `fly.data`

| 0.20.0 | 0.21.0 |
|---|---|
| `List.get(i)`, `set`, `remove` out of range: zero value / nothing | **`*`** fail with `RuntimeError.INDEX` |
| `Map.get(k)`, `Tree.get(k)` of a missing key: zero value | **`*`** fail with `DataError.NO_KEY`; `found, v = m.find(k)` |
| `pop`, `peek`, `dequeue`, `popFront`, `popBack`, `peekFront`, `peekBack` on empty: zero value | **`*`** fail with `DataError.EMPTY` |
| `Iterator.next()` past the end: zero value, or a failure for `List`, `Queue` and `Deque` | **`*`** fails with `DataError.EMPTY` |
| `List.map` / `filter` with a function that fails: the partial list leaked | the list is deleted, the same failure goes on |

### `fly.os.fs`

| 0.20.0 | 0.21.0 |
|---|---|
| `File f = fs.open(p)` then `f.fd < 0` (also `create`, `openOpts`) | fail with an `FsError`; `File` is a class |
| `fs.close(f)`, `fs.seekTo(f, o, w)`, `fs.seekPos(f)`, `fs.sync(f)` | `delete f`, `f.seekTo(o, w)`, `f.seekPos()`, `f.sync()` |
| a `File` on Windows converts line endings | **`*`** its bytes are exact |
| `DirEntries d = fs.dirRead(p)`, `fs.dirEntriesFree(d)` | `List<DirEntry> d = fs.dirRead(p)`, `delete d` |
| `readStr`, `readBytes`, `read`, `size`, `stat`, `lstat`, `dirRead` of a missing path: `""`, `0`, zero `Stat`, no entry | **`*`** fail with `FsError.NOT_FOUND` |
| `writeStr`, `writeBytes`, `write`, `append`, `appendStr`, `truncate`, `chmod`, `copy`, `move`, `rename`, `dirCreate`, `dirDelete`, `symlinkCreate`, `sync` did nothing when refused | **`*`** fail with an `FsError` (short writes included) |
| `fs.del(p)` of a missing file: nothing | **`*`** fails with `FsError.NOT_FOUND` |
| `dirCreate` of an existing directory: nothing | **`*`** fails with `ALREADY_EXISTS` (`dirCreateAll` accepts it) |
| `tempFile` / `tempDir`: `""` when nothing could be created | fail with an `FsError` |

### `fly.os.io`

| 0.20.0 | 0.21.0 |
|---|---|
| `string l = io.readLine(r)`, `io.bufReadLine(r)` (`""` at the end) | `more, l = io.readLine(r)` |
| `bool ok = io.writeAll(w, b)`, `io.writeString(w, s)` | return nothing, fail with an `FsError` |
| `io.fileReader(f.fd)`, `io.fileWriter(f.fd)` | `io.fileReader(f)`, `io.fileWriter(f)` |
| `r.close()` over a file closes it | **`*`** the file stays open until `delete f` |
| `io.setBinaryMode(0)`, `io.fileReader(0)`, `io.fileWriter(1)` | `io.stdin()`, `io.stdout()`, `io.stderr()` |
| `StringArray l = io.readLines(r)` | `List<string> l = io.readLines(r)` |
| `read` < 0, `write` -1, `copy` stopping on an error | fail with an `FsError`; `read` is 0 at the end |

### `fly.os.env`

| 0.20.0 | 0.21.0 |
|---|---|
| `env.get(k)` `""` when not set | **`*`** fails with `EnvError.NOT_SET`; `set, v = env.find(k)` |
| `env.set`, `env.cwdSet`, `env.cwdGet` silent when refused | **`*`** fail with `EnvError.OTHER` |
| `StringArray a = env.argsGet()`, `env.all()`, `env.stringArrayFree(a)` | `List<string> a`, `delete a` |

### `fly.os.proc`

Arguments are strings, a running program is a `Process` (fly-lang/fly#484).

| 0.20.0 | 0.21.0 |
|---|---|
| `pointer h = proc.argsNew()`, `argsAdd(h, a)`, `argsFree(h)` | a `List<string>`, or `{"a", "b"}` |
| `proc.exec(path, h)` | `proc.run(program, args)` |
| `proc.execCapture(path, h, file)`, `execCaptureAll` | `Output o = proc.capture(program, args)`; or `outFile` and `errFile` of a `Command` |
| `pointer p = proc.start(path, h, log)` | `new Process(command)`, with the same file in `outFile` and `errFile` |
| a program that cannot be started: `-1`, `127`, `0` | **`*`** fails with `ProcError.NOT_STARTED` |
| `proc.waitAny(handles, n, code)` | `proc.waitAny(processes)`, then `wait()` of the one it gives |

### `fly.os.time`

| 0.20.0 | 0.21.0 |
|---|---|
| `time.parse(s, p)`, `parseToSec(s, p)` of a text that does not match: 1970 or garbage | **`*`** fail with `TimeError.BAD_FORMAT` |
| `-07:00` in a pattern stood for itself | it is the offset from UTC, `+00:00` without a zone |
| `time.format` of a time before 1970 gave a wrong date | the right one |

### `fly.os.path`

| 0.20.0 | 0.21.0 |
|---|---|
| `path.rel`: `fail 1` | `PathError.NO_RELATIVE_PATH` |
| `path.glob`, `path.comp` give a `StringArray`, `path.joinN` takes one | a `List<string>` |

### `fly.hash`

| 0.20.0 | 0.21.0 |
|---|---|
| `hash.sha256File(p)` of a missing file: `""`; `sha256Verify(p, h)`: `false` | **`*`** fail with `FsError.NOT_FOUND` |

### `fly.net`

Sockets are objects, addresses are `Address` (fly-lang/fly#481). Each function became a constructor or a method, and `delete` closes.

| 0.20.0 | 0.21.0 |
|---|---|
| `long c = net.connectTo(h, p)`, `< 0` on failure | `Connection c = new Connection(h, p)`, fails with a `NetError` |
| `long l = net.listenOn(ip, p, n)`; `net.accept(l)` | `Listener l = new Listener(address, p, n)`; `Connection c = l.accept()` |
| `long u = net.socketUdp()`, `bind` | `UdpSocket u = new UdpSocket(address, p)` |
| `net.close(s)` | `delete s` |
| `net.sendStr(s, x)`, `recvStr(s, n)`, `recvAll(s)`, `setRecvTimeout(s, ms)`, `localPort(s)` and the rest | the methods `s.sendStr(x)`, `s.recvStr(n)`…; on an error they fail with a `NetError` (`TIMED_OUT`, `WOULD_BLOCK`, `CLOSED`…), the end of the data is still `0` / `""` |
| `int ip = net.resolve(h)`, `resolveAll(h)`: `0` for an unknown host | `List<Address> all = net.resolve(h)`, fails with `NetError.NO_HOST` |
| `net.parseIp(s)` (`0`), `net.formatIp(ip)` | `net.parseAddress(s)`, fails with `NetError.BAD_ADDRESS`; `net.formatAddress(a)` |
| `pointer ps = net.pollNew()`, `pollAdd`, `pollSet`, `pollWait`, `pollFree` | `PollSet ps = new PollSet()`, `ps.add(socket, events)`, `ps.set`, `ps.wait`, `delete ps` |

### `fly.net.tls`

| 0.20.0 | 0.21.0 |
|---|---|
| `tls.tlsAvailable()` | `tls.available()`; always `true` on Windows |
| `pointer c = tls.tlsConnect(h, p)` (`tlsConnectOpts`): `0` on failure | `TlsConnection c = new TlsConnection(h, p)`, fails with a `TlsError` or a `NetError` |
| `tls.tlsWrap(sock, h, verify)` | `new TlsConnection(connection, h, verify)` |
| `tlsSend`, `tlsRecvStr`, `tlsRecvAll`…, `tlsClose` | the methods of `Connection`, `delete` |
| `tls.tlsLastError(c)` | removed: the failure says why |

### `fly.net.http`

Requests and responses are structs (fly-lang/fly#482), the server is a class (fly-lang/fly#483).

| 0.20.0 | 0.21.0 |
|---|---|
| `string body = http.get(url)`, `""` for any other status or no response | `Response r = http.get(url)`: `r.status`, `r.body`; fails when there is no response |
| `http.getStatus(url)`, `getFollow(url, n)`, `getSecure…` | `http.get(url).status`; `maxRedirects` of the `Request`; `get` takes `https` too |
| `http.request(…)`, `exchange(…)`, `postFile(url, file, token)` | a `Request` and `http.send(q)` |
| `bool ok = http.download(url, file)` | `Response r = http.download(url, file)` |
| `connOpen`, `connExchange`, `connClose` | `Client` |
| `http.method(raw)`, `path(raw)`, `query(raw)`, `body(raw)`, `respStatus(raw)`, `respBody(raw)` | the fields of `Request` and `Response` |
| `http.header(raw, n)`, `respHeader(raw, n)` `""` when missing | `http.header(message, n)`, fails with `HttpError.NO_HEADER`; `found, v = http.findHeader(message, n)` |
| `http.queryParam(raw, k)` `""` when missing | `http.queryParam(request, k)`, fails with `HttpError.NO_PARAMETER`; `findQueryParam` |
| `http.response(…)`, `responseConn(…)`, an accept loop | `http.reply(…)` and `Server` |
| `http.httpsSupported()`, `httpsAvailable()` | `tls.available()` |
| the `multipart*` functions | `Multipart` |

### `fly.sync`

| 0.20.0 | 0.21.0 |
|---|---|
| `fail 1` (a closed channel, a negative capacity or count, a thread that cannot start) | `SyncError.CLOSED`, `BAD_ARGUMENT`, `NOT_STARTED`, `THREAD_FAILED` |

### `fly.math` and `fly.crypto`

| 0.20.0 | 0.21.0 |
|---|---|
| `math.randInt(rng, a, b)`, `crypto.randomLong(a, b)` with `a > b`: `a`; `crypto.randomBytes(n)` with `n < 0`: `""` | **`*`** fail with `RuntimeError.INDEX` |

---

## fly.assert

Test assertion helpers. Every assertion takes a trailing `code`: when the check does not hold, the function `fail`s with that code and a message naming the check and the values. Inside a `suite` the failing `case` is reported and the run continues with the next one; in a plain program the failure becomes the process exit code.

```fly
import fly.assert
```

#### `errExit`
```fly
public void errExit(const int code)
```
Exits the process with `code` unconditionally.

#### `assertEqI`
```fly
public void assertEqI(const int got, const int exp, const int code)
```
Asserts `got == exp` (integers).

#### `assertEqL`
```fly
public void assertEqL(const long got, const long exp, const int code)
```
Asserts `got == exp` (longs).

#### `assertStr`
```fly
public void assertStr(const string got, const string exp, const int code)
```
Asserts `got == exp` (strings).

#### `assertNotEmpty`
```fly
public void assertNotEmpty(const string s, const int code)
```
Asserts that `s` is not empty.

#### `assertTrue` / `assertFalse`
```fly
public void assertTrue(const bool b, const int code)
public void assertFalse(const bool b, const int code)
```

#### `assertGtI`
```fly
public void assertGtI(const int got, const int threshold, const int code)
```
Asserts `got > threshold`.

#### `assertApprox`
```fly
public void assertApprox(const double got, const double exp, const int code)
```
Asserts `|got − exp| ≤ 1e-9`.

#### `assertApproxEps`
```fly
public void assertApproxEps(const double got, const double exp, const double eps, const int code)
```
Asserts `|got − exp| ≤ eps`.

#### `assertNeI` / `assertNeL`
```fly
public void assertNeI(const int got, const int notExp, const int code)
public void assertNeL(const long got, const long notExp, const int code)
```
Assert `got != notExp` (integers, longs).

#### `assertStrNe`
```fly
public void assertStrNe(const string got, const string notExp, const int code)
```
Asserts that the two strings differ.

#### `assertEmpty`
```fly
public void assertEmpty(const string s, const int code)
```
Asserts that `s` is empty.

#### `assertEqP` / `assertNeP`
```fly
public void assertEqP(const pointer got, const pointer exp, const int code)
public void assertNeP(const pointer got, const pointer notExp, const int code)
```
Assert that two addresses are equal / different. The addresses themselves are not printed in the failure message.

#### `assertNull` / `assertNotNull`
```fly
public void assertNull(const pointer p, const int code)
public void assertNotNull(const pointer p, const int code)
```
Assert that `p` is / is not the null address.

**Example:**

```fly
import fly.assert
import fly.str

void main() {
    int n = str.len("hello")
    assert.assertEqI(n, 5, 1)        // passes
    assert.assertTrue(n > 0, 2)      // passes
}
```

---

## fly.bridge.c

**Experimental.** Declarations for calling a function of a C library from Fly.
The surface below is what `std/lib/bridge/c.fly` declares; it is not yet
covered by the stability expectations of the rest of the library.

```fly
import fly.bridge.c.CLang
import fly.bridge.c.Args
```

```fly
public struct Args {}

public class CLang {
    public CLang(const string libPath)
    public void call(string sym, const Args args)
    public void call(string sym, const Args args, int out)
    public void call(string sym, const Args args, long out)
    public void call(string sym, const Args args, float out)
    public void call(string sym, const Args args, double out)
    public void call(string sym, const Args args, bool out)
    public void call(string sym, const Args args, pointer out)
}
```

- `Args` is the base of an argument pack: extend it with one field per C
  parameter, in order — `struct OpenArgs : Args { string filename }`.
- `CLang(libPath)` names the library. `libPath` must be a string literal: the
  library is linked statically. One instance serves any number of symbols.
- `call(sym, args[, out])` invokes the C symbol `sym`, which must also be a
  string literal. The overload chosen by the type of `out` selects the C return
  type; the result is written into `out`.
- The bridge's old name, `fly.bridge` (0.17.0 and 0.18.0), is gone from 0.19.0:
  `import fly.bridge.*`, `import fly.bridge.CLang` and `import fly.bridge.Args`
  are an error that names the import to write instead (`fly.bridge.c.*`,
  `fly.bridge.c.CLang`, `fly.bridge.c.Args`). The classes are the same: changing
  the import is the whole move.
- On Windows the text of a `string` field reaches the C function as UTF-8
  (from 0.22.0): see [what a Windows program
  says](@/docs/0.23.0/Fly-CLI.md#what-a-windows-program-says-0-22-0).

To link an existing native library into a program without `fly.bridge.c`, pass
`--link-lib <name>` to `fly` — see [Command Line](@/docs/0.23.0/Fly-CLI.md).

**Swift code on macOS (from 0.21.0).** A Swift file can expose C functions with
`@_cdecl`, and a Fly program calls them like any other: compile it with
`swiftc -emit-object -parse-as-library -runtime-compatibility-version none`, put
the object in an archive in a `-L` directory, and name the archive in
`new CLang("…")`. `fly` finds the Swift libraries of the system by itself, and
the program runs on a Mac without Xcode. Up to 0.20.0 only a bridge built as a
dynamic library links.

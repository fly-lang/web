+++
aliases = ["/docs/fly-api-str/"]
title = "fly.str"
description = "The module fly.str of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 126

[extra]
api = true
+++

# fly.str

Text: searching, transforming, splitting, parsing and writing strings.

```fly
import fly.str

void main() {
    string msg = str.concat("Hello, ", "Fly!")   // Hello, Fly!
    int size = str.len(msg)                      // 11
    bool found = str.contains(msg, "Fly")        // true
    msg = str.toUpper(msg)                       // HELLO, FLY!
}
```

No function changes its arguments: one that transforms a text returns a new string, which
is released automatically like every string. A returned `List` is deleted by the caller.

**Bytes and characters.** A string is a sequence of bytes, and lengths and indices count
bytes: `len`, `byteAt`, `substring`, `find`. Its text is UTF-8, and Fly has no character
type: a character is a string of one character. The functions that count characters,
which are Unicode code points of 1 to 4 bytes each, say so: `charCount`, `charAt`, `chars`,
`charCode`, `reverse`, `padLeft`, `padRight`. For them a byte that does not start a valid
UTF-8 sequence (a stray continuation byte, an overlong form, a surrogate, a value past
`10FFFF`, a truncated sequence) is one character of one byte, read as U+FFFD.

**Upper and lower case** are those of the letters A to Z only, the rule for names of headers,
options and file extensions. For the text of people, in any script, use `fly.unicode`.

**A value as text** needs no function: a string literal writes it, `"{n}"`, with a format
when needed, `"{n:08}"` (see the Language Reference, strings). The text of a `double` is the
shortest that `toDouble` reads back as the same value: `0.1`, `1.0`, `1e+16`, `1.5e-05`; one
that is not finite is `inf`, `-inf` or `nan`, which `toDouble` does not read.

**Failures.** The conversions fail with a constant of `StrError`. An index out of range fails
with `RuntimeError.INDEX` of `fly.error`, as in an array.

### `StrError`

```fly
public enum StrError
```

The failures of `fly.str`. An index out of range is not one of them: it is
`RuntimeError.INDEX`, as in an array.

- `NOT_A_NUMBER = 1`: the text does not spell a number
- `OUT_OF_RANGE = 2`: the number, or the length of the result, does not fit its type
- `BAD_BASE = 3`: the base of a number is not 2 to 36
- `BAD_FORMAT = 4`: the format is not one that `format` can write the value with

### `len`

```fly
public int len(const string src)
```

The length of `src` in bytes. For the number of characters use `charCount`.

### `byteAt`

```fly
public byte byteAt(const string s, const int i)
```

Byte `i` of `s`, counted from 0. An index outside `0 <= i < len(s)` fails with
`RuntimeError.INDEX`, like an array index.

```fly
import fly.str

byte b = str.byteAt("abc", 1)   // 98, 'b'
```

### `fromBytes`

```fly
public string fromBytes(const pointer ptr, const int size)
```

A string holding a copy of the `size` bytes at `ptr`. The caller keeps its memory and may
free or reuse it right after. A size of 0 or less gives the empty string.

```fly
import fly.mem
import fly.str

pointer buf = mem.alloc(2)
mem.writeByte(buf, 0, 79)
mem.writeByte(buf, 1, 75)
string s = str.fromBytes(buf, 2)   // "OK"
mem.free(buf, 2)
```

### `isEmpty`

```fly
public bool isEmpty(const string src)
```

`true` when `src` has no bytes.

### `equals`

```fly
public bool equals(const string a, const string b)
```

`true` when `a` and `b` hold the same bytes, as `a == b`.

### `equalsIgnoreCase`

```fly
public bool equalsIgnoreCase(const string a, const string b)
```

`true` when `a` and `b` are the same but for the case of the letters A to Z. For any
script use `unicode.equalsIgnoreCase`.

### `startsWith`

```fly
public bool startsWith(const string src, const string prefix)
```

`true` when `src` begins with `prefix`. Every string begins with the empty one.

### `endsWith`

```fly
public bool endsWith(const string src, const string suffix)
```

`true` when `src` ends with `suffix`. Every string ends with the empty one.

### `find`

```fly
public bool, int find(const string src, const string sub)
```

Whether `sub` is in `src`, and the byte index of its first occurrence. When it is not
there the answer is `false` and `0`. The empty string is found at 0. It never fails.
(From 0.21.0.)

```fly
import fly.str

bool found = false
int at = 0
found, at = str.find("key=value", "=")   // true, 3
found, at = str.find("key", "=")         // false, 0
```

### `findFrom`

```fly
public bool, int findFrom(const string src, const string sub, const int from)
```

As `find`, for the first occurrence at or after byte `from`; the index still counts from
the start of `src`. A negative `from` counts as 0. An empty `sub` is found at `from`, when
that is inside the string or at its end. (From 0.21.0.)

### `findLast`

```fly
public bool, int findLast(const string src, const string sub)
```

As `find`, for the last occurrence. The empty string is found at the end: the index is
`len(src)`. (From 0.21.0.)

### `contains`

```fly
public bool contains(const string src, const string sub)
```

`true` when `sub` is anywhere in `src`. Every string contains the empty one.

### `count`

```fly
public int count(const string src, const string sub)
```

The number of occurrences of `sub` in `src` that do not overlap, from the left: `"aa"` is
once in `"aaa"`. An empty `sub` gives 0.

### `toUpper`

```fly
public string toUpper(const string src)
```

`src` in upper case. Only the letters a to z change; for the text of people, in any
script, use `unicode.toUpper`.

### `toLower`

```fly
public string toLower(const string src)
```

`src` in lower case. Only the letters A to Z change; for the text of people, in any
script, use `unicode.toLower`.

### `trim`

```fly
public string trim(const string src)
```

`src` without the whitespace at its start and at its end. Whitespace is six ASCII bytes:
space, tab, LF, VT, FF and CR.

### `trimLeft`

```fly
public string trimLeft(const string src)
```

`src` without the whitespace at its start (see `trim`).

### `trimRight`

```fly
public string trimRight(const string src)
```

`src` without the whitespace at its end (see `trim`).

### `substring`

```fly
public string substring(const string src, const int start, const int end)
```

The bytes of `src` from index `start` up to `end`, `end` excluded. A range that is not
inside the string (`start < 0`, `end > len(src)` or `start > end`) fails with
`RuntimeError.INDEX`.

```fly
import fly.str

string s = str.substring("hello", 1, 3)   // "el"
```

### `concat`

```fly
public string concat(const string a, const string b)
```

`a` followed by `b`, as `a + b`.

### `repeat`

```fly
public string repeat(const string src, const int count)
```

`src` repeated `count` times; `""` when `count` is 0 or less. A result too long for a
string (over 2147483647 bytes) fails with `StrError.OUT_OF_RANGE`.

### `replace`

```fly
public string replace(const string src, const string from, const string to)
```

`src` with every occurrence of `from` replaced by `to`, from the left, occurrences that
do not overlap. An empty `from` leaves `src` as it is.

### `charCount`

```fly
public int charCount(const string s)
```

The number of characters of `s`. For the number of bytes use `len`.

### `charAt`

```fly
public string charAt(const string s, const int i)
```

Character `i` of `s`, counted in characters from 0, as a string of one character. With no
such character it fails with `RuntimeError.INDEX`. It scans the string from the start: to
visit every character use `chars` or `nextCode`.

### `chars`

```fly
public List<string> chars(const string s)
```

Every character of `s`, in order, each as a string of one character. The caller deletes
the list.

```fly
import fly.data.List
import fly.os.io
import fly.str

void main() {
    List<string> cs = str.chars("caf\u{E9}")   // "c", "a", "f", "é"
    for c in cs {
        io.printLn(c)
    }
    delete cs
}
```

### `charCode`

```fly
public int charCode(const string s, const int i)
```

The code point of character `i` of `s`, counted in characters from 0; U+FFFD for an invalid
byte. With no such character it fails with `RuntimeError.INDEX`. It scans the string from
the start, as `charAt`.

### `nextCode`

```fly
public int, int nextCode(const string s, const int at)
```

The code point of the character that starts at byte `at`, and the byte where the next one
starts: the way through a text one character at a time, with no allocation. A byte that
starts no valid sequence is one character, U+FFFD, and moves the offset by one. An `at`
outside the string fails with `RuntimeError.INDEX`. (From 0.21.0.)

```fly
import fly.str

string s = "caf\u{E9}"
int at = 0
int code = 0
while at < str.len(s) {
    code, at = str.nextCode(s, at)      // 'é' is 233
}
```

### `fromCharCode`

```fly
public string fromCharCode(const int cp)
```

The character with code point `cp`, in UTF-8 (1 to 4 bytes). A value that is not a code
point (negative, a surrogate, past `10FFFF`) gives U+FFFD.

### `isUtf8`

```fly
public bool isUtf8(const string s)
```

`true` when every byte of `s` is part of a valid UTF-8 sequence. The empty string is valid.

### `reverse`

```fly
public string reverse(const string s)
```

The characters of `s` in reverse order: characters, not bytes, so UTF-8 text stays valid.

### `padLeft`

```fly
public string padLeft(const string s, const int width, const string fill)
```

`s` preceded by copies of `fill` until it is `width` characters long. A fill of several
characters is repeated and cut to the width. `s` comes back as it is when it is already
that long, or when `fill` is empty.

```fly
import fly.str

string s = str.padLeft("7", 3, "0")   // "007"
```

With spaces, or zeros in front of a number, the format of an interpolated value is shorter
and makes no temporary string: `"{n:08}"`, `"{name:>10}"`.

### `padRight`

```fly
public string padRight(const string s, const int width, const string fill)
```

`s` followed by copies of `fill` until it is `width` characters long, with the rules of
`padLeft`.

### `Pieces`

```fly
public final class Pieces : Iterable<string>, Iterator<string>
```

The parts of a text, cut one at a time as a loop asks for them: what `pieces` gives to a
`for … in`. It is made for one loop, which deletes it when it is left; kept in a variable and
never walked, it is the program's to delete.

#### `Pieces.iterator`

```fly
public Iterator<string> iterator()
```

The object itself: it is its own iterator, so the loop that walks it deletes it.

#### `Pieces.hasNext`

```fly
public bool hasNext()
```

True while there is a part that `next` has not given yet.

#### `Pieces.next`

```fly
public string next()
```

The next part. After the last one it fails with `DataError.EMPTY`.

### `pieces`

```fly
public Pieces pieces(const string s, const string sep)
```

The parts of `s` between the occurrences of `sep`, one at a time, for a `for … in`: the parts
`split` gives, in the same order, without the list. Use it when the parts are only walked;
`split` when the list is needed.

```fly
import fly.os.io
import fly.str

for word in str.pieces("to be or not", " ") {
    io.printLn(word)                // to, be, or, not: one line each
}
```

Empty parts are kept and an empty `sep` gives the characters, as for `split`. The loop deletes
what `pieces` returns.

### `split`

```fly
public List<string> split(const string s, const string sep)
```

The parts of `s` between the occurrences of `sep`, in order. Empty parts are kept: `"a,,b"`
split at `","` gives `"a"`, `""`, `"b"`, and `""` gives one empty part. An empty `sep`
splits into characters, as `chars`. The caller deletes the list.

### `join`

```fly
public string join(const List<string> parts, const string sep)
```

The strings of `parts`, in order, with `sep` between each two; `""` for an empty list.

### `compare`

```fly
public int compare(const string a, const string b)
```

The order of `a` and `b`: -1, 0 or 1 as `a` sorts before, equal to or after `b`. It goes
byte by byte, which for UTF-8 text is the order of the code points; a prefix sorts first.

### `replaceFirst`

```fly
public string replaceFirst(const string src, const string from, const string to)
```

`src` with only its first occurrence of `from` replaced by `to`; `src` as it is when `from`
is empty or absent.

### `toInt`

```fly
public int toInt(const string s)
```

The `int` that `s` spells in base 10: an optional sign, then digits, and nothing else (no
blanks). Any other text fails with `StrError.NOT_A_NUMBER`, a number beyond the type with
`StrError.OUT_OF_RANGE`.

```fly
import fly.str

int port = 0
handle {
    port = str.toInt("80a")
}
if error {
    port = 80                           // error.code == StrError.NOT_A_NUMBER
}
```

```fly
public int toInt(const string s, const int base)
```

With a `base` from 2 to 36; another one fails with `StrError.BAD_BASE`. The digits past 9
are the letters, in either case. A prefix such as `0x` is not accepted. (From 0.21.0.)

```fly
import fly.str

int size = str.toInt("fF", 16)          // 255
```

### `toLong`

```fly
public long toLong(const string s)
```

The `long` that `s` spells in base 10, with the rules of `toInt`.

```fly
public long toLong(const string s, const int base)
```

With a `base` from 2 to 36, as in `toInt`. (From 0.21.0.)

### `toUInt`

```fly
public uint toUInt(const string s)
```

The `uint` that `s` spells in base 10, with the rules of `toInt`. A `+` is accepted, a `-`
fails with `StrError.NOT_A_NUMBER`. (From 0.21.0.)

```fly
public uint toUInt(const string s, const int base)
```

With a `base` from 2 to 36, as in `toInt`.

### `toULong`

```fly
public ulong toULong(const string s)
```

The `ulong` that `s` spells in base 10, with the rules of `toInt`. A `+` is accepted, a
`-` fails with `StrError.NOT_A_NUMBER`. (From 0.21.0.)

```fly
import fly.str

ulong top = str.toULong("18446744073709551615")
```

```fly
public ulong toULong(const string s, const int base)
```

With a `base` from 2 to 36, as in `toInt`.

### `toDouble`

```fly
public double toDouble(const string s)
```

The decimal number `s` spells: an optional sign, digits with an optional fraction (`1.5`,
`.5`, `5.`) and an optional exponent (`1e-3`, `2E+8`), and nothing else (no blanks, no
`inf` or `nan`). The result is the nearest `double`, correctly rounded; a value nearer to
zero than the smallest `double` reads as `0.0`. Any other text fails with
`StrError.NOT_A_NUMBER`, a number beyond the range of a `double` (about `1.8e308`) with
`StrError.OUT_OF_RANGE`.

```fly
import fly.str

double d = str.toDouble("2.5e-1")       // 0.25
d = str.toDouble("1e999")               // fails with StrError.OUT_OF_RANGE
```

### `format`

```fly
public string format(const string format, const byte value)
```

The text of one value, written with a format of `printf`. There is one function for each
integer type, `float`, `double`, `bool` and `string`. (From 0.21.0.)

```fly
import fly.str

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
| `%f` | `float`, `double` | 6 decimals unless said, as in C |
| `%s` | every accepted type | the text that `"{x}"` gives |
| `%%` | none | a percent sign |

Between `%` and the letter go, in this order: `0` (zeros after the sign) or `-` (to the
left), the width in characters, from 1 to 1000, and for `%f` a point and the decimals, from
0 to 100. `0` and `-` need a width, and `%s` takes no `0`. Without `-` every value goes to
the right, as in C.

The format has exactly one mark that takes the value, and any text around it. Anything else
fails with `StrError.BAD_FORMAT`: another mark, a second or a missing one, a mark that does
not fit the type. A format that comes from outside the program is therefore safe.

When the format is known while the program is written, use the braces: `"{n:08}"` gives the
same text in about half the time, because the compiler has read the format already. Several
values go in one literal: `"{name}: {str.format("%08d", n)}"`.

```fly
public string format(const string format, const short value)
```

For a `short`.

```fly
public string format(const string format, const ushort value)
```

For a `ushort`.

```fly
public string format(const string format, const int value)
```

For an `int`.

```fly
public string format(const string format, const uint value)
```

For a `uint`.

```fly
public string format(const string format, const long value)
```

For a `long`.

```fly
public string format(const string format, const ulong value)
```

For a `ulong`.

```fly
public string format(const string format, const float value)
```

For a `float`: `%f` or `%s`.

```fly
public string format(const string format, const double value)
```

For a `double`: `%f` or `%s`.

```fly
public string format(const string format, const bool value)
```

For a `bool`: only `%s`, which gives `true` or `false`.

```fly
public string format(const string format, const string value)
```

For a `string`: only `%s`. The width counts characters, not bytes. A result too long for a
string fails with `StrError.OUT_OF_RANGE`.

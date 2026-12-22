+++
aliases = ["/docs/fly-api-json/"]
title = "fly.json"
description = "The module fly.json of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 110

[extra]
api = true
+++

# fly.json

A reader and a writer of JSON (RFC 8259).

```fly
import fly.json
import fly.json.JsonValue
import fly.os.io

void main() {
    JsonValue root = json.newObject()
    root.put("name", "fly")

    JsonValue tags = json.newArray()
    tags.add("lang")
    root.put("tags", tags)                    // tags belongs to root

    string text = root.write()                // {"name":"fly","tags":["lang"]}
    io.printLn(text)

    JsonValue back = json.parse(text)         // fails with a JsonError on bad text
    io.printLn(back.get("name").asString())   // fly

    delete back
    delete root                               // tags too
}
```

**A value** is a `JsonValue`, of any kind. The one that `parse` gives, or one of the `new…`
functions, is the root of a tree: the caller deletes it, and everything below it goes too.

**Failures.** The constants of `JsonError` from 301 to 314 say why a text is not JSON. The
functions that read or change a value fail with `WRONG_KIND` when the value is not of the
kind they need. An index out of range is `RuntimeError.INDEX` of `fly.error`, and a number
that does not fit the type asked for is `StrError.OUT_OF_RANGE` of `fly.str`.

**JSON in a string literal** needs its quotes and braces escaped: `"\{\"a\":1\}"` is the text
`{"a":1}`. A raw literal keeps its backslashes as written, so `"""{"s":"a\nb"}"""` holds the
JSON escape `\n`.

### `JsonError`

```fly
public enum JsonError
```

Why a text is not JSON, or why a value could not be read or changed.

- `BAD_LITERAL = 301`: a word that is not `true`, `false` or `null`
- `UNEXPECTED_CHARACTER = 302`: a byte that starts no value, or a text with no value at all
- `UNTERMINATED_STRING = 303`: a string without its closing quote
- `BAD_ESCAPE = 304`: a backslash followed by none of the escapes
- `BAD_ARRAY = 305`: an array element followed by neither `,` nor `]`
- `MISSING_KEY = 306`: an object member that does not start with a string
- `MISSING_COLON = 307`: a key without its `:`
- `BAD_OBJECT = 308`: an object member followed by neither `,` nor `}`
- `BAD_UNICODE_ESCAPE = 309`: a `\u` escape without four hexadecimal digits
- `UNPAIRED_SURROGATE = 310`: half of a surrogate pair
- `EXTRA_TEXT = 311`: more text after the value
- `BAD_NUMBER = 312`: a number that JSON does not write that way
- `CONTROL_CHARACTER = 313`: a control byte that is not escaped, inside a string
- `TOO_DEEP = 314`: arrays and objects nested past the limit: 512 for `parse`, the `maxDepth` of `parseDepth`
- `WRONG_KIND = 315`: the value is not of the kind that was asked for
- `NO_MEMBER = 316`: the object has no member with that name
- `HAS_PARENT = 317`: `add` or `put` of a value that already belongs to an array or an object
- `CYCLE = 318`: `add` or `put` of a value into itself, or into something it holds

### `JsonKind`

```fly
public enum JsonKind
```

The six kinds of JSON value.

- `NULL`: the word `null`
- `BOOL`: `true` or `false`
- `NUMBER`: a number, kept as it was written
- `STRING`: a string, kept with its escapes decoded
- `ARRAY`: a list of values
- `OBJECT`: a list of members, each a name and a value

### `JsonValue`

```fly
public class JsonValue
```

A JSON value of any kind, with everything below it. It comes from `parse`, or from one of
the functions `newNull`, `newArray`, `newObject`, `newValue` and `newNumber`.

**Who deletes it.** The caller deletes the root, and the whole tree goes with it. A value put
into an array or an object belongs to it. `get`, `at` and `find` give values that stay in
the tree and live as long as it does; `delete` of one of them takes it out of its parent.

**Numbers** keep the text they were written with, their literal. `asNumber` reads it as a
`double`, `asInt` and `asLong` read its whole part, `asString` gives it as it is.

**Members** keep the order in which they were added.

#### `JsonValue.kind`

```fly
public JsonKind kind()
```

The kind of the value.

#### `JsonValue.isNull`

```fly
public bool isNull()
```

`true` for the JSON `null`.

#### `JsonValue.isBool`

```fly
public bool isBool()
```

`true` for a boolean.

#### `JsonValue.isNumber`

```fly
public bool isNumber()
```

`true` for a number.

#### `JsonValue.isString`

```fly
public bool isString()
```

`true` for a string.

#### `JsonValue.isArray`

```fly
public bool isArray()
```

`true` for an array.

#### `JsonValue.isObject`

```fly
public bool isObject()
```

`true` for an object.

#### `JsonValue.asBool`

```fly
public bool asBool()
```

The boolean. A value of another kind fails with `JsonError.WRONG_KIND`, here and in the
other `as…` functions: ask the kind first when the document may hold another.

#### `JsonValue.asString`

```fly
public string asString()
```

The string, its escapes decoded; for a number, its literal as it was written. Any other kind
fails with `JsonError.WRONG_KIND`.

#### `JsonValue.asNumber`

```fly
public double asNumber()
```

The number as the nearest `double`, as `str.toDouble` reads its literal. A value that is not
a number fails with `JsonError.WRONG_KIND`, a number beyond the range of a `double` with
`StrError.OUT_OF_RANGE`.

#### `JsonValue.asInt`

```fly
public int asInt()
```

The whole part of the number: what follows the point is left out, so `-2.9` gives -2, `1e3`
gives 1000 and `25e-1` gives 2. It is exact, with every digit of the literal. A value that is
not a number fails with `JsonError.WRONG_KIND`, a whole part beyond an `int` with
`StrError.OUT_OF_RANGE`.

#### `JsonValue.asLong`

```fly
public long asLong()
```

As `asInt`, with the range of a `long`.

#### `JsonValue.size`

```fly
public int size()
```

The number of elements of an array; 0 for a value of another kind, an object included (see
`keyCount`).

#### `JsonValue.at`

```fly
public JsonValue at(const int i)
```

Element `i` of an array, counted from 0; it stays in the array. A value that is not an array
fails with `JsonError.WRONG_KIND`, an index out of range with `RuntimeError.INDEX`.

#### `JsonValue.keyCount`

```fly
public int keyCount()
```

The number of members of an object; 0 for a value of another kind.

#### `JsonValue.keyAt`

```fly
public string keyAt(const int i)
```

The name of member `i` of an object, counted from 0 in the order in which they were added. A
value that is not an object fails with `JsonError.WRONG_KIND`, an index out of range with
`RuntimeError.INDEX`.

#### `JsonValue.has`

```fly
public bool has(const string key)
```

`true` when the object has a member `key`; `false` for a value that is not an object.

#### `JsonValue.get`

```fly
public JsonValue get(const string key)
```

The value of the member `key` of an object; it stays in the object. A value that is not an
object fails with `JsonError.WRONG_KIND`, a member that is not there with
`JsonError.NO_MEMBER`.

#### `JsonValue.find`

```fly
public bool, JsonValue find(const string key)
```

Whether there is a member `key`, and its value, which stays in the object. The answer is
`false` and `null` when there is none, or when the value is not an object. It never fails.

```fly
import fly.json
import fly.json.JsonValue

int portOf(const JsonValue doc) {
    bool found = false
    JsonValue port = null
    found, port = doc.find("port")
    if found {
        return port.asInt()
    }
    return 8080
}

void main() {
    JsonValue doc = json.parse("\{\"port\": 80\}")
    int port = portOf(doc)                // 80
    delete doc
}
```

#### `JsonValue.add`

```fly
public void add(const JsonValue child)
```

Appends `child` to an array, which then owns it. It fails with `JsonError.WRONG_KIND` when
this value is not an array, with `HAS_PARENT` when `child` already belongs to another value,
and with `CYCLE` when `child` is this value or holds it. Nothing changes then, and `child` is
still the caller's.

A string, a number or a boolean can be given as it is, in the place of a `JsonValue`.

```fly
public void add(const string s)
```

Appends a string.

```fly
public void add(const int n)
```

Appends an `int`.

```fly
public void add(const uint n)
```

Appends a `uint`.

```fly
public void add(const long n)
```

Appends a `long`.

```fly
public void add(const ulong n)
```

Appends a `ulong`.

```fly
public void add(const float f)
```

Appends a `float`; `null` when it is not finite.

```fly
public void add(const double d)
```

Appends a `double`; `null` when it is not finite.

```fly
public void add(const bool b)
```

Appends a boolean.

#### `JsonValue.put`

```fly
public void put(const string key, const JsonValue child)
```

Sets the member `key` of an object, which then owns `child`. A member that is already there
keeps its position, and its old value is deleted. It fails with `JsonError.WRONG_KIND` when
this value is not an object, and with `HAS_PARENT` or `CYCLE` as `add` does. Nothing changes
then, and `child` is still the caller's.

A string, a number or a boolean can be given as it is, in the place of a `JsonValue`.

```fly
public void put(const string key, const string s)
```

Sets the member to a string.

```fly
public void put(const string key, const int n)
```

Sets the member to an `int`.

```fly
public void put(const string key, const uint n)
```

Sets the member to a `uint`.

```fly
public void put(const string key, const long n)
```

Sets the member to a `long`.

```fly
public void put(const string key, const ulong n)
```

Sets the member to a `ulong`.

```fly
public void put(const string key, const float f)
```

Sets the member to a `float`; to `null` when it is not finite.

```fly
public void put(const string key, const double d)
```

Sets the member to a `double`; to `null` when it is not finite.

```fly
public void put(const string key, const bool b)
```

Sets the member to a boolean.

#### `JsonValue.write`

```fly
public string write()
```

The value as compact JSON text, with no blanks between its parts.

#### `JsonValue.writePretty`

```fly
public string writePretty(const int indent)
```

The value as JSON text with one element or member per line, and `indent` spaces for each
level of nesting. With an `indent` of 0 or less it is the same as `write`.

### `newNull`

```fly
public JsonValue newNull()
```

A `null`. The caller deletes it, unless it goes into an array or an object; so for every
value that a `new…` function gives.

### `newArray`

```fly
public JsonValue newArray()
```

An empty array.

### `newObject`

```fly
public JsonValue newObject()
```

An empty object.

### `newValue`

```fly
public JsonValue newValue(const string s)
```

A string, a number or a boolean as a value of its own. Inside an array or an object it is not
needed: `add` and `put` take them as they are. A string is given without escapes: they are
written by `write`.

```fly
public JsonValue newValue(const int n)
```

For an `int`.

```fly
public JsonValue newValue(const uint n)
```

For a `uint`.

```fly
public JsonValue newValue(const long n)
```

For a `long`.

```fly
public JsonValue newValue(const ulong n)
```

For a `ulong`.

```fly
public JsonValue newValue(const float f)
```

For a `float`, written as the shortest text that reads back as the same number. One that is
not finite (`inf`, `nan`) has no JSON spelling and gives a `null`.

```fly
public JsonValue newValue(const double d)
```

For a `double`, with the same rules as a `float`.

```fly
public JsonValue newValue(const bool b)
```

For a boolean.

### `newNumber`

```fly
public JsonValue newNumber(const string literal)
```

A number with the text the caller gives, for one that no type of Fly holds. The text is
written as it is and is not checked: one that JSON does not allow makes a text that is not
JSON. An empty one is written `0`.

### `escape`

```fly
public string escape(const string s)
```

`s` with the escapes of a JSON string, without the quotes around it. The quote, the backslash
and the bytes below 0x20 are escaped, these as `\b`, `\t`, `\n`, `\f`, `\r` or `\u00XX`; every
other byte stays as it is. It never fails.

### `unescape`

```fly
public string unescape(const string s)
```

The inverse of `escape`: the text of a JSON string given without its quotes. It decodes every
escape of JSON, `\uXXXX` and surrogate pairs included, into UTF-8. It fails with
`JsonError.BAD_ESCAPE`, `BAD_UNICODE_ESCAPE` or `UNPAIRED_SURROGATE`.

### `parse`

```fly
public JsonValue parse(const string src)
```

The value that a JSON text holds, the root of its tree: the caller deletes it. A text that is
not JSON fails with one of the constants of `JsonError` from 301 to 314, and leaves nothing to
delete.

```fly
import fly.json
import fly.json.JsonValue
import fly.os.io

void load(const string text) {
    JsonValue doc = null
    handle {
        doc = json.parse(text)
    }
    if error {
        io.printErrLn("bad configuration: {error.message}")
        return
    }
    io.printLn(doc.write())
    delete doc
}

void main() {
    load("[1, 2")                         // BAD_ARRAY
}
```

The text is read strictly, as RFC 8259 says:

- Only whitespace may follow the root value: `[1] x`, `1 2` and `truex` are `EXTRA_TEXT`.
- A number is an optional `-`, then `0` or a digit from 1 to 9 and more digits, then
  optionally a `.` and digits, then optionally an `e` or `E`, a sign and digits: `-`, `01`,
  `1.` and `1e` are `BAD_NUMBER`.
- A byte below 0x20 inside a string must be escaped: otherwise it is `CONTROL_CHARACTER`.

When an object has two members with the same name, the last value stays.

Arrays and objects may nest 512 levels deep, the root counted as one. Deeper fails with
`JsonError.TOO_DEEP`, before the stack grows: a hostile text cannot exhaust it. `parseDepth`
takes another limit.

### `parseDepth`

```fly
public JsonValue parseDepth(const string src, const int maxDepth)
```

As `parse`, with another limit of nesting: `maxDepth` arrays and objects may enclose one
another, the root counted as one, and deeper fails with `JsonError.TOO_DEEP`. A `maxDepth`
below 1 accepts no array and no object. Raise it only as far as the stack of the thread
allows: every level takes a few hundred bytes of it.

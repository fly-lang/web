+++
aliases = ["/docs/fly-api-os-path/"]
title = "fly.os.path"
description = "The module fly.os.path of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 121

[extra]
api = true
+++

# fly.os.path

Work on paths as text: join them, take them apart, resolve `.` and `..`, match patterns.

```fly
import fly.os.path

string p = path.join("build", "out/app.o")      // build/out/app.o
string d = path.dirname(p)                      // build/out
string n = path.stem(p)                         // app
string e = path.ext(p)                          // .o
```

Only `absolute`, `isFile`, `isDir`, `isSym`, `glob` and `globCount` ask the system something;
the others work on the text alone, whether the path exists or not.

**Separators.** Every function writes the paths it returns with `/`, on every system. On
Windows it also reads `\` as a separator, so a path the system gives (`C:\proj\app`) and one
a program writes (`../greet`) are handled alike, and a drive (`C:/`) or a network path
(`//server/share`) is a root that `..` does not climb above. On Linux and macOS `\` is an
ordinary character of a name: `a\b` is one file name. Windows accepts `/` in every path.

| On Windows | Gives |
|---|---|
| `absolute("../greet")`, working directory `C:\proj\app` | `C:/proj/greet` |
| `normalize("C:\proj\app\..\greet")` | `C:/proj/greet` |
| `basename("C:\proj\app")` | `app` |
| `dirname("C:\x")` | `C:/` |
| `rel("C:\proj", "C:\proj\app")` | `app` |

(The table shows the paths themselves: in a string literal a `\` is written `\\`.)

Only `rel` fails, with a `PathError`.

### `PathError`

```fly
public enum PathError
```

The failures of `fly.os.path`.

- `NO_RELATIVE_PATH = 1`: `rel` of two paths with no relative path between them

### `join`

```fly
public string join(const string rawBase, const string rawComp)
```

`rawBase` and `rawComp` with exactly one `/` between them: every `/` at the end of the first
and at the start of the second is dropped, so `join("a/", "/b")` is `"a/b"`. An empty
`rawBase` gives `rawComp`; an empty `rawComp` gives the base with a `/` at the end. An
absolute `rawComp` does not replace the base. Nothing is normalized: `.` and `..` stay.

### `joinN`

```fly
public string joinN(const List<string> parts)
```

The parts joined left to right with `join`: `{"a", "b", "c"}` gives
`join(join("a", "b"), "c")`. An empty list gives `""`.

### `absolute`

```fly
public string absolute(const string path)
```

The absolute form of `path`, normalized: a relative one starts from the current working
directory. An absolute one is only normalized (see `isAbsolute`), so on Windows `\x` gives
`/x` and `C:x` stays `C:x`.

### `basename`

```fly
public string basename(const string rawPath)
```

The last component of the path, extension included: `"foo.fly"` for `"/a/b/foo.fly"`. A path
that ends with `/` gives `""`: `normalize` it first to take the `/` away.

### `dirname`

```fly
public string dirname(const string rawPath)
```

What comes before the last `/` of the path: `"/a/b"` for `"/a/b/foo.fly"`. A path with no `/`
gives `"."`. One directly under the root gives the root: `"/"`, or `"C:/"` on Windows. A path
that ends with `/` only loses it: `dirname("a/b/")` is `"a/b"`.

### `ext`

```fly
public string ext(const string rawPath)
```

The extension of the last component, with its dot: `".fly"`, and `".gz"` for
`"a.tar.gz"`. `""` when there is none. A dot that starts the name marks a hidden file, not an
extension: `ext(".bashrc")` is `""`. `..` is a name of its own: `ext("..")` is `""`.

### `stem`

```fly
public string stem(const string rawPath)
```

The last component without its extension: `"foo"` for `"/a/b/foo.fly"`, `"a.tar"` for
`"a.tar.gz"`, `".bashrc"` for `".bashrc"`, `".."` for `".."`.

### `split`

```fly
public string, string split(const string path)
```

The directory and the last component: what `dirname` and `basename` give.

### `splitExt`

```fly
public string, string splitExt(const string path)
```

The name without its extension, and the extension: what `stem` and `ext` give. The directory
is in neither.

### `isAbsolute`

```fly
public bool isAbsolute(const string path)
```

Whether the path is absolute: it starts with `/` or with a drive (`C:`, `C:/x`), and on
Windows also with `\`. The drive is recognized on every system, by a `:` as the second byte.

### `isRelative`

```fly
public bool isRelative(const string path)
```

Whether the path is not absolute, as `isAbsolute` says. `""` is relative.

### `normalize`

```fly
public string normalize(const string rawPath)
```

The path with its `.` and `..` resolved and without repeated or final `/`. The text alone is
looked at: a symbolic link in the path is not followed.

- A `..` takes away the component before it. One that a relative path cannot resolve stays:
  `"../a"` is `"../a"`, `"a/../../b"` is `"../b"`.
- At the root it is dropped: `"/../a"` is `"/a"`. On Windows the root of a drive or of a
  network path holds too: `"C:/../a"` is `"C:/a"`.
- When nothing is left the result is `"."`, as it is for `""`.

### `normalizeInPlace`

```fly
public void normalizeInPlace(string path)
```

Put in the variable `path` its normalized form, as `normalize` gives it.

### `rel`

```fly
public string rel(const string base, const string target)
```

The path that leads from the directory `base` to `target`: `rel("a/b", "a/c/d")` is
`"../c/d"`. Both are normalized first. Two equal paths give `"."`, and `"."` counts as the
empty relative path, so `rel(".", "a")` is `"a"`. On Windows `C:` and `c:` are the same
drive; the case of the names counts.

Where the text alone cannot give the answer it fails with `PathError.NO_RELATIVE_PATH`:

- the two paths have different roots: an absolute and a relative one, or two Windows drives,
  `rel("C:/a", "D:/b")`;
- the way to `target` climbs out of a `..` of `base`: `rel("../a", "b")` would need the name
  of the directory that `..` is. A `..` both share is fine: `rel("../a", "../b")` is
  `"../b"`.

```fly
import fly.os.path
import fly.os.path.PathError

string base = "../a"
string target = "b"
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

### `isFile`

```fly
public bool isFile(const string path)
```

Whether `path` exists and is a regular file; a symbolic link is followed. It never fails.
The same as `fs.isFile`.

### `isDir`

```fly
public bool isDir(const string path)
```

Whether `path` exists and is a directory; a symbolic link is followed. It never fails. The
same as `fs.isDir`.

### `isSym`

```fly
public bool isSym(const string path)
```

Whether `path` itself is a symbolic link, wherever it leads; on Windows a junction counts as
one. It never fails: a path that does not exist is `false`.

### `glob`

```fly
public List<string> glob(const string rawPattern)
```

The paths that match a pattern, in the order the system gives them, which is not promised.
The caller deletes the list. It never fails: a directory that is missing or cannot be read
gives an empty list.

`*` and `?` work as in `match`, in the **last component only**: the directory before it is
taken as it is written. Hidden files match `*` like the others. Each path starts with the
directory of the pattern, `./` when it has none.

```fly
import fly.os.io
import fly.os.path
import fly.data.List

List<string> found = path.glob("src/*.fly")     // src/main.fly, src/util.fly …
for p in found {
    io.printLn(p)
}
delete found
```

### `globCount`

```fly
public int globCount(const string rawPattern)
```

How many paths match the pattern: the size of the list `glob` gives.

### `match`

```fly
public bool match(const string pattern, const string name)
```

Whether the whole of `name` matches the pattern: `*` stands for any run of bytes, none
included, `?` for any single byte, and every other byte for itself. Upper and lower case
differ on every system. There are no classes (`[a-z]`) and no escape. `name` is plain text
here, so `*` matches a `/` too.

### `comp`

```fly
public List<string> comp(const string rawPath)
```

The components of the path, without the `/` between them: a `/` at the start is skipped and
several in a row count as one. `.` and `..` are components, and so is a drive: `"C:/a"` gives
`"C:"` and `"a"`. The caller deletes the list.

### `sep`

```fly
public byte sep()
```

The separator the functions of this module write: `/` (the byte 47), on every system.

### `compCount`

```fly
public int compCount(const string rawPath)
```

How many components the path has: the size of the list `comp` gives.

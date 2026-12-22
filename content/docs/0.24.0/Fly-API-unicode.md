+++
aliases = ["/docs/fly-api-unicode/"]
title = "fly.unicode"
description = "The module fly.unicode of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 129

[extra]
api = true
+++

# fly.unicode

Upper and lower case in every script. (From 0.21.0.)

```fly
import fly.unicode

string up = unicode.toUpper("perché straße")               // PERCHÉ STRASSE
string low = unicode.toLower("È")                          // è
bool same = unicode.equalsIgnoreCase("straße", "STRASSE")  // true
```

The mappings are those of Unicode 18.0.0 that hold for every language, the full ones: some
make a text longer, as `ß`, which in upper case is `SS`. Nothing in this module fails. A byte
that is part of no character is copied as it is, and is equal only to itself.

**Which one to use.** For the text that people write, `fly.unicode`. For the names that a
protocol or a program defines (headers, options, file extensions), `fly.str`, which maps the
letters A to Z only. In Unicode the Kelvin sign (U+212A) becomes a plain `k`, so two names
that differ would become equal.

**Not covered:** the rules of a single language (the Turkish `i`), the ones that depend on the
place in a word (the final sigma), normalization, classes of characters such as "is a letter".

**Cost.** Only a program that uses the module carries its tables, about 21 KB on Windows. A
text of ASCII characters never touches them.

### `toUpper`

```fly
public string toUpper(const string s)
```

`s` in upper case: `perché straße` gives `PERCHÉ STRASSE`.

### `toLower`

```fly
public string toLower(const string s)
```

`s` in lower case: `È` gives `è`.

### `equalsIgnoreCase`

```fly
public bool equalsIgnoreCase(const string a, const string b)
```

`true` when `a` and `b` are the same text but for the case, by the case folding of Unicode:
`straße` and `STRASSE` are. It allocates nothing.

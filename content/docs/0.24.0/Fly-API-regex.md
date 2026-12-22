+++
aliases = ["/docs/fly-api-regex/"]
title = "fly.regex"
description = "The module fly.regex of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 125

[extra]
api = true
+++

# fly.regex

Regular expressions whose time grows with the text, never without a limit.

```fly
import fly.os.io
import fly.regex.Match
import fly.regex.Regex

Regex r = new Regex("([a-z]+)=([0-9]+)")
bool found = false
Match m
found, m = r.find("port=80")
if found {
    io.printLn(m.groups[2])                   // 80
}
string t = r.replace("port=80", "$1: $2")     // port: 80
delete r
```

- **No text makes it wait for hours.** The time of every method grows with the length of the
  text times the size of the expression, so an expression may read a text that comes from
  outside. `(a+)+$`, which blocks other engines on thirty characters, reads 800 KB in a
  fraction of a second. A loop of your own around `find(text, from)` has no such promise: use
  `findAll`.
- A character is a code point. A byte of the text that is part of no character counts as
  U+FFFD.
- The match is the one of Perl, Go, Java and Python: the first place of the text, then the
  first way of `|`, and `*` as long as it can.
- A `Regex` is read once and used on any number of texts. It does not change once made:
  threads may share it.
- Only a program that uses the module carries its code.

The module fails with the constants of `RegexError`.

**What is accepted:**

| Written | Is |
|---|---|
| `a` | the character itself |
| `.` | any character but the line feed |
| `[a-z_]` | a character of the class |
| `[^a-z_]` | any character that is not of the class, the line feed too |
| `\d` | a digit, `0` to `9` |
| `\w` | a letter `A` to `Z` or `a` to `z`, a digit or `_` |
| `\s` | a space, a tab, a line feed, a carriage return, a vertical tab or a form feed |
| `\D` `\W` `\S` | any character that is not one of those |
| `\n` `\t` `\r` | a line feed, a tab, a carriage return |
| `\xHH` `\u{…}` | a code point in hex: two digits, or one to six |
| `\.` `\*` `\\` … | the sign itself; `\` goes before any ASCII sign |
| `^` `$` | the start and the end of the text, and nothing else |
| `\b` `\B` | the edge of a word of `\w`, and any other place |
| `(…)` | a group, numbered from 1 by its `(` |
| `(?:…)` | a group without a number |
| `x\|y` | `x` or, if it does not lead to a match, `y` |
| `x*` `x+` `x?` | any number of times, at least once, at most once |
| `x{n}` `x{n,}` `x{n,m}` | `n` times, at least `n`, from `n` to `m` |
| `x*?` `x+?` `x??` `x{n,m}?` | the same, as few times as they can |

`^[0-9]+$` refuses `"12\n"`: `$` does not stand before a last line feed. The sets `\d`,
`\w`, `\s` and their opposites also go in a class, `[\d_]`; `\b` and `\B` do not. Write an
expression with `\` or `{` in a raw literal:

```fly
import fly.regex.Regex

Regex year = new Regex("""\b\d{4}\b""")
string s = year.replace("in 1984", "a year")  // in a year
delete year
```

**Not accepted**, with a `BAD_PATTERN` that says so: references to a group (`\1`) and
conditions around the match (`(?=…)`, `(?!…)`, `(?<=…)`, `(?<!…)`), which are what makes the
time grow without a limit; names for groups, options such as `(?i)`, `[:alpha:]`; a `\`
before a letter that means nothing; a repetition of a repetition (`a**`); a byte that is not
UTF-8.

**Limits**, with `TOO_LARGE`: a count up to 1000, 200 groups one inside the other, and
10,000 steps in all. A character, a class or a condition is a step, and a counted part takes
its steps as many times as it is counted: `[a-z]{100}` is 100.

### `RegexError`

```fly
public enum RegexError
```

The failures of this module.

- `BAD_PATTERN = 1`: an expression that cannot be read; the message starts with the character,
  `character 3: a group that is never closed`
- `TOO_LARGE = 2`: a count above 1000, more than 200 groups one inside the other, or 10,000 steps and more
- `BAD_REPLACEMENT = 3`: in `replace`: `there is no group 5: the expression has 2`, or a `$` that means nothing

### `Match`

```fly
public struct Match
```

Where the expression was found, and the text of its groups.

- `int start`: the byte of the text where the match starts
- `int end`: the byte after its last one
- `string[] groups`: the text of each group by its number, the whole match at 0; a group that took no part is
  empty, one that is repeated holds its last turn

### `Regex`

```fly
public class Regex
```

A regular expression, read once and used on any number of texts.

#### `new Regex`

```fly
public Regex(const string pattern)
```

Read `pattern`. Fails with `RegexError.BAD_PATTERN`, and the character where the expression
is wrong, or with `RegexError.TOO_LARGE`.

#### `Regex.matches`

```fly
public bool matches(const string text)
```

Does the expression match the whole `text`. The other methods look for it inside the text.

#### `Regex.find`

```fly
public bool, Match find(const string text)
```

Is there a match in `text`, and the first one. When there is none the `Match` is empty.

```fly
public bool, Match find(const string text, const int from)
```

The same, for the first match that starts at byte `from` or after; a negative `from` counts
as 0. `^` is still the start of the text, and `\b` sees the character before `from`.

#### `Regex.findAll`

```fly
public List<Match> findAll(const string text)
```

Every match of `text`, in order; none overlaps another. The caller deletes the list. An
empty match right after another match is not one: `a*` in `"baac"` is found at 0, from 1 to
3 and at 4.

```fly
import fly.data.List
import fly.os.io
import fly.regex.Match
import fly.regex.Regex

Regex r = new Regex("[0-9]+")
List<Match> all = r.findAll("a1 b22")
for m in all {
    io.printLn("{m.start}: {m.groups[0]}")    // 1: 1, then 4: 22
}
delete all
delete r
```

#### `Regex.replace`

```fly
public string replace(const string text, const string to)
```

`text` with `to` in place of every match. In `to`, `$1` or `${1}` is the text of a group,
`$0` the whole match, `$$` a plain `$`. A group that the expression does not have, or any
other `$`, fails with `RegexError.BAD_REPLACEMENT`, also when `text` holds no match.

#### `Regex.split`

```fly
public List<string> split(const string text)
```

The parts of `text` between the matches, in order. The caller deletes the list. Empty parts
are kept, as in `str.split`; an empty match cuts between two characters, never at the start
or at the end.

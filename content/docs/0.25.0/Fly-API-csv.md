+++
aliases = ["/docs/fly-api-csv/"]
title = "fly.csv"
description = "The module fly.csv of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 105

[extra]
api = true
+++

# fly.csv

Tables of text (CSV), read and written by the rules of RFC 4180.

```fly
import fly.csv
import fly.csv.CsvReader
import fly.data.List
import fly.os.io

string text = "name,city\n\"Rossi, Ada\",Turin\n"
CsvReader r = new CsvReader(text, ",")
List<string> row = new List<string>()
while r.next(row) {
    io.printLn(row.get(0))              // name, then Rossi, Ada
    io.printLn(csv.line(row, ";"))      // the same row with another separator
}
delete row
delete r
```

- A field that holds the separator, a quote or a line break stands between quotes, and a quote
  inside it is doubled: `"Rossi, ""Ada"""`. Spaces belong to the field. A quote in a field that
  does not start with one is text: `5" disk`.
- A row ends with LF or CRLF; the last one may end with the text.
- **An empty line is a row of one empty field**, so no row is lost.
- The mark that some programs (Excel) write before UTF-8 text, the bytes `EF BB BF`, is
  skipped, at the start only.
- The separator is one character: `","`, `";"`, `"\t"`. It cannot be a quote or a line break,
  nor a byte that does not start a whole UTF-8 character.
- Every field is a string: names of columns and conversions are up to the program. The whole
  text is in memory.

The module fails with the constants of `CsvError`.

### `CsvError`

```fly
public enum CsvError
```

The failures of this module.

- `BAD_QUOTE = 1`: a quote that is never closed, or text after a closing quote; the message starts with the
  line, `line 2: the quote is never closed`
- `BAD_SEPARATOR = 2`: a separator that is not one character, or is a quote or a line break

### `CsvReader`

```fly
public class CsvReader
```

The rows of a text, in order.

#### `new CsvReader`

```fly
public CsvReader(const string text, const string sep)
```

Read `text`, whose fields are separated by `sep`. Fails with `CsvError.BAD_SEPARATOR`.

#### `CsvReader.next`

```fly
public bool next(const List<string> row)
```

Empty `row` and fill it with the fields of the next row, so that no list is made for each
one; `false`, with `row` empty, when there are no more rows.

Fails with `CsvError.BAD_QUOTE` and the number of the line. `row` is then empty and the
reader has not moved: called again, it fails again.

### `line`

```fly
public string line(const List<string> row, const string sep)
```

The text of a row, without the line break: the fields with `sep` between them, and quotes
only where they are needed. `CsvReader` with the same separator reads back the same fields.
A row of one empty field is written `""` between quotes; a list with no fields gives the
empty text, which is no row. Fails with `CsvError.BAD_SEPARATOR`.

```fly
import fly.csv
import fly.data.List
import fly.os.io

List<string> row = new List<string>()
row.add("Rossi, Ada")
row.add("Turin")
io.printLn(csv.line(row, ","))          // "Rossi, Ada",Turin
delete row
```

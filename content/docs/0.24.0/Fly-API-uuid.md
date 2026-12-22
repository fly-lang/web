+++
aliases = ["/docs/fly-api-uuid/"]
title = "fly.uuid"
description = "The module fly.uuid of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 130

[extra]
api = true
+++

# fly.uuid

Unique identifiers: the UUIDs of RFC 9562.

```fly
import fly.uuid

string a = uuid.v4()         // all random
string b = uuid.v7()         // starts with the time
bool ok = uuid.isValid(a)
```

An identifier is 128 bits written as 36 characters in lower case, in groups of 8, 4,
4, 4 and 12 hex digits: `919108f7-52d1-4320-9bac-f847db4148a8`. The first digit of the
third group is the version, the first of the fourth (8, 9, a or b) the variant.
The random bits come from the operating system, as in `fly.crypto`. Nothing in this
module fails.

**An identifier is not a secret.** It ends up in logs and addresses, and a `v7` shows
when it was made. For a key or a token use `crypto.randomBytes`.

### `v4`

```fly
public string v4()
```

An identifier of 122 random bits.

### `v7`

```fly
public string v7()
```

An identifier that starts with the time, in milliseconds since 1970 of the system's
clock, followed by 74 random bits: in a sorted index the new ones stay last.
Two made in the same millisecond have no order, and a clock moved back gives smaller ones.

### `isValid`

```fly
public bool isValid(const string s)
```

`true` when `s` is written as an identifier: 36 characters, hex digits in either case
and hyphens in their places. Any version and variant is accepted, the nil identifier
(all zeros) too.

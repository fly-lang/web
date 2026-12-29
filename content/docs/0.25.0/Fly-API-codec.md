+++
aliases = ["/docs/fly-api-codec/"]
title = "fly.codec"
description = "The module fly.codec of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 103

[extra]
api = true
+++

# fly.codec

The encodings of bytes as text: Base64, percent-encoding and hex.

```fly
import fly.codec
import fly.os.io

string text = codec.base64Encode("foo")     // Zm9v
string raw = ""
handle {
    raw = codec.base64Decode(text)
}
if error {
    io.printErrLn("not Base64: {error.message}")
}
```

The encoders never fail. A decoder fails with a constant of `CodecError` when the text is not
encoded as it should be. Encoding or decoding `""` gives `""`. What a decoder returns is the
bytes that were encoded, which need not be UTF-8 text.

### `CodecError`

```fly
public enum CodecError
```

Why a text could not be decoded.

- `BAD_CHARACTER = 1`: a character outside the alphabet
- `BAD_LENGTH = 2`: a length that cannot be valid
- `BAD_PADDING = 3`: bad padding (Base64 only)
- `TRUNCATED_ESCAPE = 4`: a percent escape cut by the end of the text

### `base64Encode`

```fly
public string base64Encode(const string s)
```

`s` in Base64 (RFC 4648, section 4): the alphabet with `+` and `/`, padded with `=`.

### `base64Decode`

```fly
public string base64Decode(const string s)
```

The bytes a Base64 text encodes. It accepts either alphabet, the one with `+` and `/` and the
one with `-` and `_`, and the padding may be missing.

A character outside the alphabet fails with `CodecError.BAD_CHARACTER`, whitespace and a `=`
before the end included. A length no Base64 text has fails with `BAD_LENGTH`. Bad padding, or
bits left over in the last character that are not zero, fail with `BAD_PADDING`. Padding,
when present, completes the last group of four characters and nothing more: `Zg==` and `Zm8=`
decode; `Zg=`, `Zg====`, `====` and `=` do not.

```fly
import fly.codec

string s = codec.base64Decode("Zm9v")   // "foo"
s = codec.base64Decode("Zm 9v")         // fails with CodecError.BAD_CHARACTER
```

### `base64UrlEncode`

```fly
public string base64UrlEncode(const string s)
```

`s` in the Base64 for URLs (RFC 4648, section 5): the alphabet with `-` and `_`, and no
padding, so the result is safe in a URL path, a query value or a JWT segment.

### `base64UrlDecode`

```fly
public string base64UrlDecode(const string s)
```

The inverse of `base64UrlEncode`. It is the same as `base64Decode`, which accepts both
alphabets, and fails with the same constants.

### `percentEncode`

```fly
public string percentEncode(const string s)
```

`s` with every byte escaped as `%XX`, except the unreserved characters of RFC 3986 (letters,
digits and `- . _ ~`) and the ones that structure a URL (`/ : ? # [ ] @ ! $ & ' ( ) * + , ; =`).
Use it on a whole path or URL not encoded yet: a `%` is escaped too, so a text already encoded
would be encoded twice.

### `percentEncodeComponent`

```fly
public string percentEncodeComponent(const string s)
```

`s` with the characters that structure a URL escaped too: only letters, digits and `- . _ ~`
stay. This is what a single query value or path segment needs: a `/` or a `&` inside one must
not be read as structure.

```fly
import fly.codec

string q = "q=" + codec.percentEncodeComponent("a&b c")   // q=a%26b%20c
```

### `percentDecode`

```fly
public string percentDecode(const string s)
```

The inverse of both encoders; the hex digits of an escape may be in either case. An escape cut
by the end of the text (`a%4`) fails with `CodecError.TRUNCATED_ESCAPE`, a `%` not followed by
two hex digits (`%zz`) with `BAD_CHARACTER`.

A `+` stays a `+`: reading it as a space belongs to `application/x-www-form-urlencoded`, not
to percent-encoding, and would corrupt a path or a JSON body that contains a plus.

### `hexEncode`

```fly
public string hexEncode(const string s)
```

Two hex digits in lower case for each byte of `s`.

### `hexDecode`

```fly
public string hexDecode(const string s)
```

The bytes that pairs of hex digits, in either case, encode. An odd length fails with
`CodecError.BAD_LENGTH`, a character that is not a hex digit with `BAD_CHARACTER`.

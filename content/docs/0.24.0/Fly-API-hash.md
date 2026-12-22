+++
aliases = ["/docs/fly-api-hash/"]
title = "fly.hash"
description = "The module fly.hash of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 109

[extra]
api = true
+++

# fly.hash

Digests of text and files: SHA-256, SHA-512, HMAC and CRC-32, in pure Fly.

```fly
import fly.codec
import fly.hash

string hex = hash.sha256Hex("abc")                  // ba7816bf8f01cfea…
string raw = hash.sha256Bytes("abc")                // the same, as 32 bytes
bool same = codec.hexEncode(raw) == hex             // true
```

A digest comes in two forms: hex in lower case (`…Hex`), and the raw bytes (`…Bytes`), for
keys and for feeding another hash. `codec.hexEncode` turns the second into the first.

**To check who wrote a message** use HMAC with a secret key, and compare the MAC you
received with `crypto.equalsConstantTime`, never with `==` or `str.equals`: they stop at the
first difference, and their time gives the MAC away one byte at a time.

```fly
import fly.crypto
import fly.hash

string secret = "the key both sides have"
string body = "amount=10"
string received = hash.hmacSha256Hex(secret, body)  // from the request
bool good = crypto.equalsConstantTime(hash.hmacSha256Hex(secret, body), received)
```

Random bytes, encryption and signatures are in `fly.crypto`.

### `sha256Hex`

```fly
public string sha256Hex(const string data)
```

The SHA-256 digest of the bytes of `data`, as 64 hex characters.

### `sha256String`

```fly
public string sha256String(const string data)
```

The SHA-256 digest of `data` as `sha256:` and 64 hex characters, the form that `Lock.fly`
and the registry use.

### `sha256File`

```fly
public string sha256File(const string path)
```

The SHA-256 digest of the content of a file, as `sha256:` and 64 hex characters. The file is
read as bytes, so the digest is the same on every system; it is held in memory whole. Fails
with an `FsError` when the file cannot be read, `NOT_FOUND` when it is missing.

### `sha256Verify`

```fly
public bool sha256Verify(const string path, const string expected)
```

Is `expected` the digest of the file, in the form `sha256File` gives: `sha256:` and 64 hex
characters in lower case. Fails as `sha256File` does: a missing file is not a wrong digest.

### `sha256Bytes`

```fly
public string sha256Bytes(const string data)
```

The SHA-256 digest of `data`, as 32 bytes.

### `sha512Bytes`

```fly
public string sha512Bytes(const string data)
```

The SHA-512 digest of `data`, as 64 bytes.

### `sha512Hex`

```fly
public string sha512Hex(const string data)
```

The SHA-512 digest of `data`, as 128 hex characters.

### `hmacSha256Bytes`

```fly
public string hmacSha256Bytes(const string key, const string data)
```

The HMAC-SHA-256 (RFC 2104) of `data` with the key `key`, as 32 bytes. A key may have any
length: one longer than 64 bytes is hashed first. Compare a MAC you received with
`crypto.equalsConstantTime`.

### `hmacSha256Hex`

```fly
public string hmacSha256Hex(const string key, const string data)
```

The HMAC-SHA-256 of `data` with the key `key`, as 64 hex characters.

### `hmacSha512Bytes`

```fly
public string hmacSha512Bytes(const string key, const string data)
```

The HMAC-SHA-512 (RFC 2104) of `data` with the key `key`, as 64 bytes. A key may have any
length: one longer than 128 bytes is hashed first.

### `hmacSha512Hex`

```fly
public string hmacSha512Hex(const string key, const string data)
```

The HMAC-SHA-512 of `data` with the key `key`, as 128 hex characters.

### `crc32`

```fly
public uint crc32(const string data)
```

The CRC-32 of the bytes of `data`, the one of gzip, zlib and Ethernet; `0` for an empty
text. It finds accidental errors, and is no protection against a change made on purpose.

### `crc32Hex`

```fly
public string crc32Hex(const string data)
```

The CRC-32 of `data`, as 8 hex characters: `cbf43926` for `"123456789"`.

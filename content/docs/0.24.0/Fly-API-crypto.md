+++
aliases = ["/docs/fly-api-crypto/"]
title = "fly.crypto"
description = "The module fly.crypto of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 104

[extra]
api = true
+++

# fly.crypto

Random bytes for secrets, the comparison of secrets, encryption (`SecretKey`) and signatures
(`SigningKey`, `VerifyKey`). The digests and HMAC are in `fly.hash`.

```fly
import fly.codec
import fly.crypto

string token = codec.base64UrlEncode(crypto.randomBytes(32))   // 256 bits
long die = crypto.randomLong(1, 6)
```

**Where the random bytes come from.** From the operating system's generator, never from a
seed the program chose: `getrandom` on Linux, `getentropy` on macOS, `BCryptGenRandom` on
Windows. Use them for keys, tokens, salts and nonces. The generator of `fly.math` is fast
and reproducible, and therefore predictable.

**When the system gives none.** Only a broken system does: Linux waits until its generator
is seeded, Windows and macOS do not fail. The program then stops with
`fatal error: no random bytes from the system` and exit code 134, like a program out of
memory. It is not a failure: `handle` cannot catch it, and a program never goes on with
weaker bytes.

**Encryption and signatures** are not implemented by Fly: they come from the library of each
system.

| System | Encryption | Signatures | What the program needs |
|---|---|---|---|
| Windows | CNG | CNG | nothing |
| macOS | CryptoKit | the Security framework | nothing |
| Linux | OpenSSL | OpenSSL | to be built with `--tls` |

On Linux, in a program built without `--tls`, creating a key fails with
`CryptoError.NOT_AVAILABLE`. The random bytes and the comparison need nothing.

### `randomBytes`

```fly
public string randomBytes(const int n)
```

`n` random bytes, as a string of length `n`; `""` when `n` is 0. Fails with
`RuntimeError.INDEX` when `n` is negative.

### `randomLong`

```fly
public long randomLong(const long a, const long b)
```

A random number from `a` to `b`, both included, every one equally likely. Any range works,
up to every `long`. Fails with `RuntimeError.INDEX` when the range is empty (`a` above `b`).

### `equalsConstantTime`

```fly
public bool equalsConstantTime(const string a, const string b)
```

Do `a` and `b` hold the same bytes. The time it takes depends on the length alone, not on
where the first difference is: use it to compare MACs, tokens and password hashes. `==` and
`str.equals` stop at the first difference, and an attacker who times them can guess a secret
one byte at a time. Strings of different lengths are unequal at once: the length is not the
secret.

### `CryptoError`

```fly
public enum CryptoError
```

The failures of keys, signatures and sealed messages.

- `NOT_AVAILABLE = 1`: no library to sign or encrypt with: on Linux, a program built without `--tls`
- `BAD_KEY = 2`: the bytes of a key have the wrong length, or are not a valid key
- `BAD_SIGNATURE = 3`: the signature is not the one of this message by this key
- `OTHER = 4`: another failure of the system, with its number in the message; a message too long to seal
- `NOT_AUTHENTIC = 5`: `open` of a message that was changed or cut, or with another key or context

### `SecretKey`

```fly
public class SecretKey
```

A secret key, to encrypt and decrypt with. `seal` hides a message and protects it; `open`
gives the message back, or fails when anything in it was changed.

```fly
import fly.crypto.SecretKey

string text = "what to hide"
SecretKey key = new SecretKey()                     // random
string box = key.seal(text, "backup-12.box")
string back = key.open(box, "backup-12.box")
delete key                                          // clears the key in memory
```

The algorithm is AES-256-GCM, from the library of the system (see the table at the start of
this page).

**The context**, the second argument, is protected but not hidden. It is not in the result,
and `open` needs the same one: with the name of the file as the context, two sealed files
cannot be swapped. Leaving it out is the same as `""`.

**The sealed message** is 28 bytes longer than the text: the nonce (12 bytes), the encrypted
text, the tag (16 bytes), with nothing of Fly's own. It is the same on every system, and
other languages can read it.

**What is protected, and what is not:**

- `seal` draws a random nonce for each message. One key is good for about 4 billion messages
  (2^32); after that the chance of drawing the same nonce twice, which would give the
  protection away, is no longer small enough. Make a new key before.
- The length of the text is not hidden.
- A key is 32 random bytes, not a password: a password is too easy to guess. A plain SHA-256
  of it is no better, and is no way to store passwords either.
- `delete` clears the key in memory. The text, the result of `open` and the one of `bytes()`
  are ordinary strings: their memory is not cleared when they are released.
- A message is held in memory whole: there is no encryption in pieces.

**Threads.** A key does not change once made: any number of threads may use one at the same
time. Delete it when they are all done.

#### `new SecretKey`

```fly
public SecretKey()
```

A new random key, from the operating system's generator. Fails with
`CryptoError.NOT_AVAILABLE`, or `OTHER` when the system makes no key.

```fly
public SecretKey(const string bytes)
```

The key that `bytes()` gave. Fails with `CryptoError.BAD_KEY` when `bytes` is not 32 bytes
long, and as the constructor of a new key does. Any 32 bytes are a key: that they are random
is up to the caller.

#### `SecretKey.bytes`

```fly
public string bytes()
```

The 32 bytes of the key, to save it. Whoever has them can read every message sealed with it.

#### `SecretKey.seal`

```fly
public string seal(const string text)
```

`text` encrypted without a context, the same as `seal(text, "")`.

#### `SecretKey.open`

```fly
public string open(const string box)
```

The text of a message sealed without a context, the same as `open(box, "")`.

#### `SecretKey.seal`

```fly
public string seal(const string text, const string context)
```

`text` encrypted, 28 bytes longer. `context` is protected but not hidden, and it is not in
the result: `open` needs the same one. Fails with `CryptoError.OTHER` when the system does
not encrypt, and for a text of more than 2,147,483,600 bytes.

#### `SecretKey.open`

```fly
public string open(const string box, const string context)
```

The text that `seal` encrypted with this key and this `context`. The whole message is
verified before anything of it is returned: when it was changed or cut, or when the key or
the context is another one, it fails with `CryptoError.NOT_AUTHENTIC` and gives nothing of
the text. The library cannot tell which of them it was. Any other failure of the system is
`CryptoError.OTHER`.

### `SigningKey`

```fly
public class SigningKey
```

A secret key, to sign with. Whoever holds its public key checks with a `VerifyKey` that a
message is the one that was signed.

```fly
import fly.crypto.CryptoError
import fly.crypto.SigningKey
import fly.crypto.VerifyKey
import fly.os.io

string file = "what to sign"
SigningKey key = new SigningKey()                   // random
string sig = key.sign(file)
string pub = key.publicKey()                        // to give to everybody
delete key                                          // clears the secret in memory

VerifyKey author = new VerifyKey(pub)
handle {
    author.verify(file, sig)
}
if error.code == CryptoError.BAD_SIGNATURE {
    io.printErrLn("not the file the author signed")
} elsif error {
    fail error
}
delete author
```

The algorithm is ECDSA on the curve P-256, with SHA-256 of the message, from the library of
the system (see the table at the start of this page).

Keys and signatures are plain bytes, the same on every system, so what is signed on one
verifies on the others. `codec.base64Encode` makes them text.

| | Bytes | Contents |
|---|---|---|
| signature | 64 | `r`, then `s` |
| public key | 65 | `4`, then the `x` and the `y` of a point of the curve |
| secret key | 97 | the public key, then the secret number (32 bytes) |

**Threads.** A key does not change once made: any number of threads may use one at the same
time. Delete it when they are all done.

**Secrets in memory.** `delete` clears the secret of a `SigningKey`. The string `bytes()`
returns is an ordinary string: its memory is not cleared when it is released. A `wipe`
function (see the Language Reference) runs the destructors of the objects it made, also when
it fails, and so clears their keys.

#### `new SigningKey`

```fly
public SigningKey()
```

A new random key, made by the library of the system. Fails with `CryptoError.NOT_AVAILABLE`,
or `OTHER` when the system makes no key.

```fly
public SigningKey(const string bytes)
```

The key that `bytes()` gave. Fails with `CryptoError.BAD_KEY` when `bytes` is not a key, or
when the public key in it is not the one of the secret, and with `NOT_AVAILABLE`.

#### `SigningKey.bytes`

```fly
public string bytes()
```

The 97 bytes of the key, to save it. Whoever has them can sign: keep them secret.

#### `SigningKey.publicKey`

```fly
public string publicKey()
```

The 65 bytes of the public key, to give to whoever verifies.

#### `SigningKey.sign`

```fly
public string sign(const string message)
```

The signature of `message`, 64 bytes. Two signatures of the same message differ, and both
are valid. Fails with `CryptoError.OTHER` when the system does not sign.

### `VerifyKey`

```fly
public class VerifyKey
```

A public key, to check the signatures of a `SigningKey` with. Any number of threads may use
one at the same time.

#### `new VerifyKey`

```fly
public VerifyKey(const string bytes)
```

The key that `publicKey()` gave. Fails with `CryptoError.BAD_KEY` when `bytes` is not a
point of the curve, and with `NOT_AVAILABLE`.

#### `VerifyKey.verify`

```fly
public void verify(const string message, const string signature)
```

Check that `signature` is the one of `message` by this key. It returns when the signature is
valid and **fails** with `CryptoError.BAD_SIGNATURE` when it is not, whatever is wrong with
it: there is no answer to forget to look at. When the system cannot tell it fails with
`CryptoError.OTHER`.

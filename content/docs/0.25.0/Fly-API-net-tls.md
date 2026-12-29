+++
aliases = ["/docs/fly-api-net-tls/"]
title = "fly.net.tls"
description = "The module fly.net.tls of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 117

[extra]
api = true
+++

# fly.net.tls

TLS over a connection of `fly.net`.

```fly
import fly.net.Connection
import fly.net.tls.TlsConnection
import fly.os.io

void main() {
    Connection c = new TlsConnection("example.org", 443)
    c.sendStr("HEAD / HTTP/1.1\r\nHost: example.org\r\nConnection: close\r\n\r\n")
    io.printLn(c.recvAll())
    delete c
}
```

| Platform | Backend | |
|---|---|---|
| Windows | Schannel | always there; TLS 1.3 on Windows 11 and Server 2022 |
| Linux | OpenSSL 3 | in a program built with `--tls` |
| macOS | OpenSSL 3, from Homebrew | in a program built with `--tls` |

**Whether TLS is there is known at run time**, not when the program is compiled: one built
without `--tls` links on a machine with no OpenSSL, `available()` is `false` and every
`TlsConnection` fails with `TlsError.NOT_AVAILABLE`.

**The certificate is verified** unless a connection asks otherwise. Turning that off accepts
ANY certificate and defeats the point of TLS: it is only for a host with a self-signed
certificate you already trust by other means.

### `TlsError`

```fly
public enum TlsError
```

Why a TLS connection could not be made or used.

- `NOT_AVAILABLE = 1`: no TLS backend is linked into this program
- `BAD_CERTIFICATE = 2`: the server's certificate was refused: not trusted, expired, another name
- `HANDSHAKE = 3`: the two sides did not agree on a session
- `OTHER = 4`: a read or a write on the session failed

### `available`

```fly
public bool available()
```

`true` when there is a TLS backend in this program. Without one every `TlsConnection` fails
with `TlsError.NOT_AVAILABLE`.

### `TlsConnection`

```fly
public class TlsConnection : Connection
```

A `Connection` whose bytes are encrypted: `send`, `recv` and everything built on them go
through the session, and code that takes a `Connection` works with both. `delete` ends the
session and closes the connection.

A constructor fails with a `NetError` when the connection cannot be made, and with
`TlsError.NOT_AVAILABLE` when there is no backend, `BAD_CERTIFICATE` when the certificate is
refused, `HANDSHAKE` when no session can be agreed on.

In a `PollSet` it may hold bytes already decrypted that the system knows nothing of: receive
until a receive fails for having nothing to read before waiting again. That failure is
`NetError.TIMED_OUT` here, on a non-blocking connection too.

#### `new TlsConnection`

```fly
public TlsConnection(const string host, const int port)
```

Connects to a host by its name, which is also the name its certificate must carry.

```fly
public TlsConnection(const string host, const int port, const bool verify, const int timeoutMs)
```

The same; `verify` `false` accepts ANY certificate. `timeoutMs` bounds the attempt to
connect, and then each wait, as for a `Connection`; 0 leaves it to the system.

```fly
public TlsConnection(const Connection plain, const string host)
```

Starts a session on a connection already made, for a protocol that begins in the clear. The
certificate must carry the name `host`. The connection moves from `plain` into the
`TlsConnection`: delete `plain` as usual. When this fails the connection is closed.

```fly
public TlsConnection(const Connection plain, const string host, const bool verify)
```

The same; `verify` `false` accepts ANY certificate.

#### `TlsConnection.send`

```fly
public long send(const pointer buf, const int n)
```

ONE attempt to send the `n` bytes at `buf`: returns how many went. A failure is
`TlsError.OTHER`.

#### `TlsConnection.recv`

```fly
public long recv(const pointer buf, const int n)
```

ONE receive of up to `n` bytes into `buf`: returns how many came, 0 at the end of the session. With
nothing to read in the time given, or at once on a non-blocking connection, it fails
with `NetError.TIMED_OUT`; any other error is `TlsError.OTHER`.

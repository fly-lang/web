+++
aliases = ["/docs/fly-api-net/"]
title = "fly.net"
description = "The module fly.net of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 116

[extra]
api = true
+++

# fly.net

TCP connections and listeners, UDP datagrams, poll sets, addresses and DNS, over IPv6 and
IPv4.

```fly
import fly.net.Connection
import fly.os.io

void main() {
    Connection c = new Connection("example.org", 80, 5000)
    c.sendStr("HEAD / HTTP/1.1\r\nHost: example.org\r\nConnection: close\r\n\r\n")
    io.printLn(c.recvAll())
    delete c
}
```

A socket is an object, and `delete` closes it:

| Class | |
|---|---|
| `Connection` | a TCP connection: sends and receives bytes |
| `Listener` | waits for TCP connections on a port |
| `UdpSocket` | sends and receives datagrams |
| `PollSet` | watches many sockets from one thread |

`Socket`, the base of the first three, has the options and the port. An `Address` is a
struct. `fly.net.tls` gives a `Connection` whose bytes are encrypted.

A socket is blocking: an operation waits until it is done, or until the time set with
`setRecvTimeout` and `setSendTimeout` runs out. `setNonBlocking` and a `PollSet` are the
other way.

**An operation that does not succeed fails with a `NetError`**, the same constant on
Windows, Linux and macOS. The end of the data is not a failure: a receive returns `0`, or
`""`. The message has the operation, the host or address and the port where there is one,
and the system's code, `cannot connect to 'example.org' port 80 (os error 111)`; it never
holds what was sent. `WOULD_BLOCK` has a fixed message. Any operation on a socket can fail
with `NetError.CLOSED` or `NetError.OTHER`; the entries below name the other constants.

### `NetError`

```fly
public enum NetError
```

Why an operation on a socket could not be done, the same on every system.

- `NO_HOST = 1`: no address for the host name
- `REFUSED = 2`: nobody listens on that port
- `ADDRESS_IN_USE = 3`: the port is taken
- `TIMED_OUT = 4`: the time given to the operation ran out (`setRecvTimeout`, `setSendTimeout`, `timeoutMs`)
- `WOULD_BLOCK = 5`: a non-blocking socket has nothing to give, or no room, right now
- `CLOSED = 6`: the connection is gone: reset, closed by the peer, never made
- `OTHER = 7`: any other reason: the message has the system's code
- `BAD_ADDRESS = 8`: `parseAddress` of a text that is not an IPv4 or an IPv6 address
- `NOT_WATCHED = 9`: a socket that is not in the `PollSet`

### `Address`

```fly
public struct Address
```

The address of a machine, IPv4 or IPv6, without a port. It is only data: nothing to
delete, and it is copied like any struct. `parseAddress`, `resolve`, `ipv4`, `loopback`
and `anyAddress` make one.

- `bool v6`: whether it is an IPv6 address
- `int scope`: the interface of a link-local IPv6 address (the 3 of `fe80::1%3`), else 0
- `ulong high`: the first 64 bits of an IPv6 address; 0 for an IPv4 one
- `ulong low`: the last 64 bits of an IPv6 address; an IPv4 one is the low 32 bits

### `ipv4`

```fly
public Address ipv4(const int a, const int b, const int c, const int d)
```

The address a.b.c.d: `net.ipv4(192, 168, 1, 7)`. Each part is taken modulo 256.

### `loopback`

```fly
public Address loopback()
```

`127.0.0.1`, this machine alone. A server listens here unless it must be reachable from
the network: there Windows asks the user about its firewall.

### `anyAddress`

```fly
public Address anyAddress()
```

Every address of this machine, for a `Listener` or a `UdpSocket`: IPv6 and IPv4 both, or
IPv4 alone where the system has no IPv6.

### `formatAddress`

```fly
public string formatAddress(const Address a)
```

The address as text: `192.168.1.7`, `2001:db8::1`, `fe80::1%3`. IPv6 is written in the form
of RFC 5952: lower case, no leading zeros, the longest run of two or more zero groups as
`::`.

### `parseAddress`

```fly
public Address parseAddress(const string s)
```

The address written `s`: IPv4 as four decimal numbers, `192.168.1.7`, and the IPv6 forms of
RFC 4291, `2001:db8::1`, `::ffff:1.2.3.4`, `fe80::1%3` with the number of the interface.
Anything else, a host name too, fails with `NetError.BAD_ADDRESS`.

### `resolve`

```fly
public List<Address> resolve(const string host)
```

Every address of `host`, IPv6 and IPv4, in the order the system prefers them, at most 32;
the caller deletes the list. An address written as text gives itself, with no query. A name
with no address fails with `NetError.NO_HOST`.

On Linux with glibc the lookup loads the name service modules at run time, so a program
built with `--static` may fail to resolve a real host name; `localhost` and the hosts file
work.

### `reverseDns`

```fly
public string reverseDns(const Address a)
```

The host name registered for an address, `""` when it has none: that is common, and no
failure.

### `Socket`

```fly
public abstract class Socket
```

What a `Connection`, a `Listener` and a `UdpSocket` have in common: the local port and the
options. `delete` closes it. An option the system refuses fails with a `NetError`.

#### `Socket.localPort`

```fly
public int localPort()
```

The port of this end: the one the system chose when 0 was asked.

#### `Socket.localAddress`

```fly
public Address localAddress()
```

The address of this end.

#### `Socket.setRecvTimeout`

```fly
public void setRecvTimeout(const int ms)
```

A receive, or an `accept`, that waits more than `ms` milliseconds fails with
`NetError.TIMED_OUT`; 0 waits for ever.

#### `Socket.setSendTimeout`

```fly
public void setSendTimeout(const int ms)
```

The same for a send whose peer has stopped reading.

#### `Socket.setNonBlocking`

```fly
public void setNonBlocking(const bool on)
```

When on, an operation that would wait fails at once with `NetError.WOULD_BLOCK`. For the
sockets of a `PollSet`.

#### `Socket.setNoDelay`

```fly
public void setNoDelay(const bool on)
```

When on, a small write goes at once instead of waiting for more (`TCP_NODELAY`). For a
protocol of requests and answers, where waiting only adds delay.

#### `Socket.setKeepAlive`

```fly
public void setKeepAlive(const bool on)
```

When on, the system probes an idle connection, so a peer that vanished is noticed in the
end (`SO_KEEPALIVE`).

#### `Socket.setBroadcast`

```fly
public void setBroadcast(const bool on)
```

When on, a `UdpSocket` may send to a broadcast address (`SO_BROADCAST`).

#### `Socket.setLinger`

```fly
public void setLinger(const bool on, const int sec)
```

What `delete` does with the data not yet sent (`SO_LINGER`). On: it waits up to `sec`
seconds for it to go, and with 0 drops it. Off: the system sends it after the close.

#### `Socket.setRecvBuf`

```fly
public void setRecvBuf(const int bytes)
```

The size of the system's buffer for what is received, which the system may round.

#### `Socket.setSendBuf`

```fly
public void setSendBuf(const int bytes)
```

The size of the system's buffer for what is sent, which the system may round.

#### `Socket.sockError`

```fly
public int sockError()
```

The socket's pending error, the system's own code, cleared by reading it; 0 when there is
none.

### `Connection`

```fly
public class Connection : Socket
```

A TCP connection, made by `new Connection(…)` or given by `Listener.accept()`. `delete`
closes it. `fly.net.tls` has one whose bytes are encrypted: code that takes a `Connection`
works with both.

- `sendStr` and `sendAll` send everything; `send` makes one attempt.
- `recvStr` and `recv` make one receive: what has come, up to the size given.
- `recvAll` and `recvUpTo` receive until the peer closes.
- `recvExact` receives a number of bytes, over as many receives as it takes.

#### `new Connection`

```fly
public Connection(const string host, const int port, const int timeoutMs)
```

Connects to a host by its name, or by its address as text. Every address of the name is
tried, IPv6 and IPv4 in turn: when one has not answered after 250 ms the next starts too,
and the first to connect wins (RFC 8305). It fails with `NetError.NO_HOST` for an unknown
name, and as the first address failed when none answers.

`timeoutMs` bounds the whole attempt, and then each wait of a receive or a send:
`NetError.TIMED_OUT`. 0 leaves it to the system. The lookup of the name is not bounded.

```fly
public Connection(const string host, const int port)
```

The same with no limit of time but the system's.

```fly
public Connection(const Address address, const int port, const int timeoutMs)
```

Connects to an address.

```fly
public Connection(const Address address, const int port)
```

Connects to an address, with no limit of time but the system's.

#### `Connection.peerAddress`

```fly
public Address peerAddress()
```

The address of the other end.

#### `Connection.peerPort`

```fly
public int peerPort()
```

The port of the other end.

#### `Connection.send`

```fly
public long send(const pointer buf, const int n)
```

ONE attempt to send the `n` bytes at `buf`: returns how many went, which may be fewer.
Prefer `sendAll` unless that is what you want.

#### `Connection.recv`

```fly
public long recv(const pointer buf, const int n)
```

ONE receive of up to `n` bytes into `buf`: returns how many came, 0 when the peer has
closed. It fails with `NetError.TIMED_OUT` when the time ran out, `WOULD_BLOCK` on a
non-blocking socket with nothing to read, `CLOSED` when the connection broke.

#### `Connection.sendAll`

```fly
public void sendAll(const pointer buf, const int n)
```

Sends all the `n` bytes at `buf`. It fails when the peer went away meanwhile.

#### `Connection.sendStr`

```fly
public void sendStr(const string data)
```

Sends all the bytes of `data`; `""` sends nothing.

#### `Connection.recvExact`

```fly
public long recvExact(const pointer buf, const int n)
```

Receives `n` bytes into `buf`, over as many receives as it takes. Returns how many came:
fewer than `n` when the peer closed first.

#### `Connection.recvStr`

```fly
public string recvStr(const int max)
```

What one receive of up to `max` bytes gives, `""` when the peer has closed.

#### `Connection.recvUpTo`

```fly
public string recvUpTo(const int limit)
```

Everything until the peer closes, at most `limit` bytes. When it fails, what came before is
dropped.

#### `Connection.recvAll`

```fly
public string recvAll()
```

Everything until the peer closes, at most 64 MiB: a guard against a peer that never stops.
What comes after is not read; `recvUpTo` takes another limit.

#### `Connection.shutdownWrite`

```fly
public void shutdownWrite()
```

Says that nothing more will be sent: the peer sees the end of the data, and this side can
still receive.

#### `Connection.shutdownBoth`

```fly
public void shutdownBoth()
```

Stops both directions: a receive waiting in another thread ends.

### `Listener`

```fly
public class Listener : Socket
```

Waits for TCP connections on a port of this machine. `delete` closes it; the connections it
gave stay open.

```fly
import fly.net
import fly.net.Connection
import fly.net.Listener
import fly.os.io

void main() {
    Listener l = new Listener(net.loopback(), 0)
    Connection client = new Connection(net.loopback(), l.localPort())
    client.sendStr("ping")

    Connection c = l.accept()
    io.printLn(c.recvStr(64))      // ping

    delete c
    delete client
    delete l
}
```

#### `new Listener`

```fly
public Listener(const Address address, const int port)
```

Listens on an address of this machine: `loopback()` for this machine alone, `anyAddress()`
for the network. Port 0 asks the system for a free one, which `localPort()` tells. Up to
128 connections may wait for `accept()`. A port that is taken fails with
`NetError.ADDRESS_IN_USE`.

```fly
public Listener(const Address address, const int port, const int backlog)
```

The same, with up to `backlog` connections that wait for `accept()`.

#### `Listener.setRecvTimeout`

```fly
public void setRecvTimeout(const int ms)
```

An `accept()` that waits more than `ms` milliseconds fails with `NetError.TIMED_OUT`; 0
waits for ever.

#### `Listener.accept`

```fly
public Connection accept()
```

Waits for a connection, which the caller deletes. A connection is complete as soon as the
system has answered it, so one thread may connect to its own listener and then accept.

### `UdpSocket`

```fly
public class UdpSocket : Socket
```

Sends and receives UDP datagrams. `delete` closes it.

Four things about UDP no API can hide:

- A datagram may be lost, and two may come in another order: set a receive timeout, so a
  lost one fails instead of waiting for ever.
- One longer than the buffer loses its tail. Linux and macOS give the part that fits,
  Windows fails: size the buffer to the longest datagram of the protocol.
- An EMPTY datagram is a message like another: a receive of 0 bytes is not the end of
  anything.
- There is no connection, so sending to a port nobody listens on succeeds.

#### `new UdpSocket`

```fly
public UdpSocket(const Address address, const int port)
```

A socket on an address of this machine; port 0 asks the system for a free one. Use
`anyAddress()` to send anywhere and receive from anywhere, over IPv6 and IPv4;
`ipv4(0, 0, 0, 0)` for IPv4 alone, which a broadcast needs. A port that is taken fails with
`NetError.ADDRESS_IN_USE`.

#### `UdpSocket.sendTo`

```fly
public void sendTo(const pointer buf, const int n, const Address to, const int port)
```

Sends one datagram, the `n` bytes at `buf`, to an address and a port.

#### `UdpSocket.sendStrTo`

```fly
public void sendStrTo(const string data, const Address to, const int port)
```

Sends one datagram with the bytes of `data`; `""` sends an empty one.

#### `UdpSocket.recvFrom`

```fly
public long, Address, int recvFrom(const pointer buf, const int n)
```

Waits for a datagram of up to `n` bytes, written at `buf`: returns its size, and the address
and the port it came from.

#### `UdpSocket.recvStrFrom`

```fly
public string, Address, int recvStrFrom(const int max)
```

Waits for a datagram of up to `max` bytes: returns its bytes, and the address and the port
it came from.

### `PollSet`

```fly
public class PollSet
```

Watches many sockets from one thread, and tells which can be read or written without
waiting. The sockets stay the caller's: take one out of the set before deleting it.

```fly
import fly.net
import fly.net.PollSet
import fly.net.UdpSocket
import fly.os.io

void main() {
    UdpSocket a = new UdpSocket(net.loopback(), 0)
    UdpSocket b = new UdpSocket(net.loopback(), 0)
    PollSet set = new PollSet()
    set.add(a, PollSet.READ)
    set.add(b, PollSet.READ)

    a.sendStrTo("hi", net.loopback(), b.localPort())
    set.wait(1000)
    if set.isReady(b, PollSet.READ) {
        string text = ""
        text, _, _ = b.recvStrFrom(100)
        io.printLn(text)           // hi
    }
    delete set
    delete a
    delete b
}
```

A closed peer is reported differently on each system: Linux and macOS mark the socket
`READ`, and the receive that follows gives 0; Windows gives `HANGUP` alone. Wait for `READ`,
and try the receive when `READ`, `HANGUP` or `ERROR` happened.

A `TlsConnection` may hold bytes already decrypted that the system knows nothing of: receive
until there is nothing more before waiting on it again.

- `public static const int READ = 1`: there is data to receive, or a connection to accept
- `public static const int WRITE = 2`: a send would not wait
- `public static const int ERROR = 4`: an error; reported without being asked for
- `public static const int HANGUP = 8`: the peer hung up; reported without being asked for

#### `new PollSet`

```fly
public PollSet()
```

An empty set.

#### `PollSet.count`

```fly
public int count()
```

How many sockets are in the set.

#### `PollSet.add`

```fly
public void add(const Socket s, const int events)
```

Watches `s` for `events`: `PollSet.READ`, `PollSet.WRITE`, or both with `|`. With 0 it stays
in the set and nothing is watched, errors neither, until `set`.

#### `PollSet.set`

```fly
public void set(const Socket s, const int events)
```

Watches `s`, which is in the set, for `events` instead. A socket that is not there fails with
`NetError.NOT_WATCHED`.

#### `PollSet.remove`

```fly
public void remove(const Socket s)
```

Stops watching `s`. The last socket of the set takes its place. A socket that is not there
fails with `NetError.NOT_WATCHED`.

#### `PollSet.wait`

```fly
public int wait(const int timeoutMs)
```

Waits until something happens to a socket of the set, at most `timeoutMs` milliseconds: 0
does not wait, a negative number waits for ever. Returns to how many sockets something
happened: 0 when the time ran out, and at once for an empty set.

#### `PollSet.isReady`

```fly
public bool isReady(const Socket s, const int events)
```

`true` when one of `events` happened to `s` in the last `wait`. A socket that is not in the
set fails with `NetError.NOT_WATCHED`.

#### `PollSet.socketAt`

```fly
public Socket socketAt(const int i)
```

Socket `i` of the set, from 0: with `happened`, to go through a large set once. An index out
of range fails with `RuntimeError.INDEX`.

#### `PollSet.happened`

```fly
public int happened(const int i)
```

What happened to socket `i` in the last `wait`: the events, together with `|`, or 0. An index
out of range fails with `RuntimeError.INDEX`.

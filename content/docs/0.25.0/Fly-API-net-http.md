+++
aliases = ["/docs/fly-api-net-http/"]
title = "fly.net.http"
description = "The module fly.net.http of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 115

[extra]
api = true
+++

# fly.net.http

An HTTP/1.1 client and server.

```fly
import fly.net.http
import fly.net.http.Response
import fly.os.io

void main() {
    Response r = http.get("https://example.org/")
    io.printLn("{r.status}, {http.header(r, "Content-Type")}")
    io.printLn(r.body)
}
```

`Request` and `Response` are structs: only data, nothing to delete. `get`, `send` and
`download` make one request each; a `Client` makes several on connections it keeps open; a
`Server` answers.

**A status is not a failure**: a 404 is a `Response` whose `status` is 404. A request fails
when it gets no valid response: with a `NetError` when the server cannot be reached or does
not answer in time, a `TlsError` when no session can be made, an `HttpError` for the rest.

**`https`** goes through `fly.net.tls`, and needs a TLS backend: always there on Windows, in
a program built with `--tls` on Linux and macOS. Without one an `https` URL fails with
`TlsError.NOT_AVAILABLE`, and nothing is sent in the clear instead.

**Redirects** are followed, at most `maxRedirects`; one more fails with
`HttpError.TOO_MANY_REDIRECTS`.

- After 303, and after 301 and 302 of a `POST`, the next request is a `GET` with no body;
  307 and 308 repeat the request as it was.
- `Authorization`, `Cookie` and `Host` are not sent to another host, scheme or port.
- From `https` to `http` it fails with `HttpError.UNSAFE_REDIRECT`.

### `Server`

```fly
public class Server
```

An HTTP/1.1 server: a function from a request to a response.

```fly
import fly.net
import fly.net.http
import fly.net.http.Request
import fly.net.http.Response
import fly.net.http.Server

void main() {
    Server s = new Server((const Request q) {
        if q.path == "/hello" {
            return http.reply(200, "text/plain", "hello")
        }
        return http.reply(404, "text/plain", "not here")
    })
    s.run(net.loopback(), 8080)
    delete s
}
```

- **One loop talks to all the clients**: one that sends nothing, or takes its response
  slowly, holds nobody.
- The function runs on the thread of `run`, one request at a time: what it uses needs no
  `Mutex`. With `threads` above 1 it runs on that many others, and what it shares is yours to
  protect. A function that takes long holds the others unless there are threads.
- **A function that fails** gives a 500 that says nothing of the reason, which goes to
  `fly.log`, and the server goes on.
- Connections are kept open between requests; `Expect: 100-continue`, chunked requests and
  `HEAD` are handled. A request that is not well formed gets a 400.
- There is no `https` on this side: put a proxy such as nginx or Caddy in front.
- **A stop of the system** (Ctrl+C, SIGTERM from `kill`, `docker stop` or systemd; on Windows
  Ctrl+C or closing the console) ends `run()` as `stop()` does, after the functions of
  `fly.os.signal.onStop`. A second stop ends the program at once.

**`admit`** (from 0.22.0) refuses a request before its body is received, so a client that may
not send is answered before it sends:

```fly
import fly.net.http
import fly.net.http.Request
import fly.net.http.Response
import fly.net.http.Server

void main() {
    Server s = new Server((const Request q) {
        return http.reply(200, "text/plain", "received")
    })
    s.admit = (const Request q) {
        bool known = false
        known, _ = http.findHeader(q, "Authorization")
        if q.method == "POST" && known == false {
            return 401
        }
        return 0
    }
    delete s
}
```

- `public int maxHeaders = 65536`: the longest head of a request in bytes, 431 past it
- `public int maxBody = 10485760`: the longest body of a request in bytes, 413 past it
- `public int timeoutMs = 30000`: the time a client has to send a request, 408 past it, and to take its response; a connection
  with nothing to say is closed after it
- `public (int)(const Request) admit`: asked when the head of a request is here and its body is not: 0 to go on, or the status that
  refuses it. The request has no body yet. It runs on the thread of `run` whatever the number
  of threads, and one that fails gives a 500. Until it is given, every request goes on

#### `new Server`

```fly
public Server(const (Response)(const Request) answer)
```

`answer` gives the response to each request. It is called on one thread, so what it uses
needs no `Mutex`.

```fly
public Server(const (Response)(const Request) answer, const int threads)
```

The same on `threads` threads: several requests are answered at once, and what the function
shares between them is the program's to protect. Below 2 it is one thread, that of `run`.

#### `Server.listen`

```fly
public void listen(const Address address, const int port)
```

Takes the port, without answering yet: a client may connect, and waits for `run()`.
`loopback()` is for this machine alone, `anyAddress()` for the network, port 0 for one the
system chooses, which `port()` tells. It fails with a `NetError` as a `Listener` does.

#### `Server.run`

```fly
public void run(const Address address, const int port)
```

Listens on an address of this machine, and answers until `stop()`: `listen` and `run()`.

```fly
public void run()
```

Answers until `stop()`, where `listen` has said; call `listen` first. The port is then given
back, and the server can listen and run again.

#### `Server.stop`

```fly
public void stop()
```

Ends `run()`, from another thread or from the function: no new request is taken, and those
being answered are finished first.

#### `Server.port`

```fly
public int port()
```

The port the server listens on, 0 while it does not: the one the system chose when 0 was
asked.

### `HttpError`

```fly
public enum HttpError
```

The failures of HTTP. A status such as 404 is a response, not a failure. What goes wrong
below HTTP fails with a `NetError` or a `TlsError`.

- `BAD_URL = 1`: a URL that is not `http` or `https`, no host, a wrong port, a user, a space in it
- `BAD_RESPONSE = 2`: no response, or one that is not HTTP: cut short, no status line
- `TOO_MANY_REDIRECTS = 3`: more redirects than `maxRedirects`
- `NO_HEADER = 4`: `header` of a header the message does not have
- `NO_PARAMETER = 5`: `queryParam` of a parameter the request does not have
- `TOO_LARGE = 6`: more headers, or a longer body, than the limit
- `BAD_HEADER = 7`: a method or a header that cannot be sent: a line break in it, no name
- `UNSAFE_REDIRECT = 8`: a redirect from `https` to `http`, which would send the request in the clear

### `Request`

```fly
public struct Request
```

What is asked. A client fills the fields it needs; for a `Server` they are those of the
request that came.

- `string method = "GET"`: the method, in upper case
- `string url`: the whole URL; for a `Server` what followed the method, `/pkg?x=1`
- `string path`: the part of `url` before the `?`, filled for a `Server`
- `string query`: the part of `url` after the `?`, filled for a `Server`
- `string headers`: one `Name: value` a line: read with `header`, changed with `setHeader`
- `string body`: the body, `""` for none
- `int timeoutMs = 30000`: the longest wait to connect, and then for each receive and each send; 0 sets no limit
- `int maxBody = 67108864`: the longest body of the response kept in memory; what `download` writes has no limit
- `int maxRedirects = 10`: how many redirects are followed; 0 gives back the redirect itself

### `Response`

```fly
public struct Response
```

What is answered.

- `int status = 200`: the status, 200 or 404
- `string headers`: one `Name: value` a line: read with `header`, changed with `setHeader`
- `string body`: the body, decoded when it came in chunks
- `string url`: the URL that answered, after the redirects

### `header`

```fly
public string header(const Request q, const string name)
```

The value of a header, whatever the case of its name; the first one when there are several.
One the message does not have fails with `HttpError.NO_HEADER`: `findHeader` says whether it
is there.

```fly
public string header(const Response r, const string name)
```

The same of a response.

### `findHeader`

```fly
public bool, string findHeader(const Request q, const string name)
```

Whether the message has a header, and its value: `false` and `""` when it is not there. The
case of the name does not matter.

```fly
public bool, string findHeader(const Response r, const string name)
```

The same of a response.

### `setHeader`

```fly
public void setHeader(const Request q, const string name, const string value)
```

Gives a header a value, in place of those it had. No name, a `:` in the name or a line break
in the name or the value fails with `HttpError.BAD_HEADER`: it would add another header.

`Content-Length`, `Connection` and `Transfer-Encoding` are written by the client and the
server, whatever the message says.

```fly
public void setHeader(const Response r, const string name, const string value)
```

The same of a response.

### `queryParam`

```fly
public string queryParam(const Request q, const string key)
```

A parameter of the request's query, as it was sent: `codec.percentDecode` decodes it. One
that is not there fails with `HttpError.NO_PARAMETER`: `findQueryParam` says whether it is.
It reads `query`, which a `Server` fills.

### `findQueryParam`

```fly
public bool, string findQueryParam(const Request q, const string key)
```

Whether the request's query has a parameter, and its value as it was sent: `false` and `""`
when it is not there, `true` and `""` when it has no value.

### `reply`

```fly
public Response reply(const int status, const string contentType, const string body)
```

A response with a status, the type of its body and the body:
`http.reply(404, "text/plain", "not here")`. A line break in the type fails with
`HttpError.BAD_HEADER`.

### `statusText`

```fly
public string statusText(const int status)
```

The words that go with a status: `Not Found` for 404, `Unknown` for one it does not know.

### `basicAuth`

```fly
public string basicAuth(const string user, const string password)
```

The value of an `Authorization` header for a user and a password (RFC 7617). It hides
nothing: use it over `https` only.

### `urlScheme`

```fly
public string urlScheme(const string url)
```

The scheme of a URL in lower case, `http` or `https`; `""` when it has none.

### `urlHost`

```fly
public string urlHost(const string url)
```

The host of a URL, without the port and without the brackets of an IPv6 address; `""` when it
has none.

### `urlPort`

```fly
public int urlPort(const string url)
```

The port of a URL: 443 for `https` and 80 for the rest when it names none. One that is not a
number up to 65535 fails with `HttpError.BAD_URL`.

### `urlPath`

```fly
public string urlPath(const string url)
```

The path and the query of a URL, what a request names; `/` when it has none. The part after
`#` is never sent.

### `resolveUrl`

```fly
public string resolveUrl(const string base, const string location)
```

The URL that `location`, as a redirect or a link of the page `base` writes it, stands for: a
whole URL, `//host/x`, `/x`, `?x=1`, or `x` next to the page, with `.` and `..` taken away.
`resolveUrl("http://a.b/dir/page", "../x")` is `http://a.b/x`. `""` when `location` is empty
or `base` has no host.

### `get`

```fly
public Response get(const string url)
```

The response to a `GET` of `url`, whatever its status: `send` of a request with only the URL,
so with 30 seconds for each wait, a body of 64 MiB at most and up to 10 redirects.

### `send`

```fly
public Response send(const Request q)
```

The response to a request, on a connection of its own. For several requests to one server a
`Client` is quicker.

```fly
import fly.net.http
import fly.net.http.Request
import fly.net.http.Response
import fly.os.io

void main() {
    Request q = {method = "POST", url = "https://example.org/new", timeoutMs = 5000}
    q.body = "\{\"a\":1\}"
    http.setHeader(q, "Content-Type", "application/json")
    Response r = http.send(q)
    io.printLn("{r.status}")
}
```

It fails with `HttpError.BAD_URL` or `BAD_HEADER` for a request that cannot be sent,
`BAD_RESPONSE` when what comes back is not a whole response, `TOO_LARGE` for more than 64 KiB
of headers or a body longer than `maxBody`, and as the module says for the connection and the
redirects.

### `download`

```fly
public Response download(const string url, const string file)
```

Writes the body of a `GET` of `url` to `file` as it comes, however long it is. Only a 2xx
response is written, and its `body` is then `""`: for any other the file is left alone, and
the body is in the response.

The bytes go to `<file>.part`, which takes the place of `file` when the whole body is there:
a download that fails leaves what was there before. It fails as `send` does, and with an
`FsError` when the file cannot be written.

```fly
public Response download(const Request q, const string file)
```

The same for a request with its own method, headers and limits.

### `Client`

```fly
public class Client
```

Sends requests on connections it keeps open, one for each server, and uses them again:
several requests to one server cost one connection, and one TLS session. `delete` closes
them. One thread at a time uses a `Client`.

A server may close a connection that was kept just as a request goes out. A `GET`, `HEAD`,
`PUT`, `DELETE` or `OPTIONS` is then sent again on a new connection; any other method fails,
since the server may already have done what it asks.

#### `new Client`

```fly
public Client()
```

A client with no connection: each is made by the first request that needs it.

#### `Client.send`

```fly
public Response send(const Request q)
```

The response to a request, as `http.send`.

### `Multipart`

```fly
public class Multipart
```

The body of a form with files (`multipart/form-data`, RFC 7578): add the parts, then send
`finish()` with `contentType()` as its `Content-Type`.

```fly
import fly.net.http
import fly.net.http.Multipart
import fly.net.http.Request
import fly.net.http.Response
import fly.os.fs
import fly.os.io

void main() {
    Multipart m = new Multipart()
    m.addField("name", "fly")
    m.addFile("pkg", "fly.tgz", "application/gzip", fs.readBytes("fly.tgz"))
    Request q = {method = "POST", url = "https://example.org/upload", body = m.finish()}
    http.setHeader(q, "Content-Type", m.contentType())
    delete m
    Response r = http.send(q)
    io.printLn("{r.status}")
}
```

#### `new Multipart`

```fly
public Multipart()
```

A form with no parts. The boundary between them is random.

#### `Multipart.addField`

```fly
public void addField(const string name, const string value)
```

Adds a field with its value.

#### `Multipart.addFile`

```fly
public void addFile(const string name, const string filename, const string contentType, const string content)
```

Adds a file: the name of its field, its own name, its type and its bytes. A line break in the
type fails with `HttpError.BAD_HEADER`.

#### `Multipart.contentType`

```fly
public string contentType()
```

The `Content-Type` of the request, which names the boundary.

#### `Multipart.finish`

```fly
public string finish()
```

The whole body.

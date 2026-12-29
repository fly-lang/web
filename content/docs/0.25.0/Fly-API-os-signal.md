+++
aliases = ["/docs/fly-api-os-signal/"]
title = "fly.os.signal"
description = "The module fly.os.signal of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 123

[extra]
api = true
+++

# fly.os.signal

Stop cleanly when the system asks: Ctrl+C, `kill`, `docker stop`, systemd, closing the
console.

```fly
import fly.os.io
import fly.os.signal

void main() {
    signal.onStop(() {
        io.print("stopping: saving the data\n")
    })
    …
}
```

**The stops it takes**: SIGINT (Ctrl+C) and SIGTERM (`kill`, `docker stop`, systemd,
Kubernetes) on Linux and macOS; on Windows Ctrl+C, Ctrl+Break, closing the console,
logging off and shutting down. Every other signal keeps what the system does with it.

- Each `onStop` **adds** a function, from anywhere and as many times as wanted. At the first
  stop they all run, in the order they were added, on a thread of their own: what they share
  with the rest of the program is the program's to protect.
- Then every `fly.net.http.Server` that runs stops by itself: it finishes the requests it is
  answering and `run()` returns. A server stops so even when nothing calls `onStop`.
- **A second stop ends the program at once**, as the system would have, with no cleanup: two
  Ctrl+C get out of a program whose stop hangs.
- A function that fails is reported on `fly.log` and the others still run.
- On Linux and macOS call `onStop`, and run a server, from `main`: the signals are taken from
  the thread that asks first. Asked from another thread, a stop may still end the program as
  before. On Windows any thread will do. A closed console or a shutdown leaves the program the
  few seconds Windows gives, about 5.
- Nothing is set up until the first `onStop` or the first server: a program that uses neither
  behaves as it always did.

### `onStop`

```fly
public void onStop(const (void)() body)
```

Runs `body` when the system asks the program to stop, before the servers stop. Each call adds
one more function. The first call starts the thread that waits for the stop, and fails with
`SyncError.NOT_STARTED` when the system cannot start it.

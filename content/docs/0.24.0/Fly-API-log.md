+++
aliases = ["/docs/fly-api-log/"]
title = "fly.log"
description = "The module fly.log of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 111

[extra]
api = true
+++

# fly.log

Leveled logging with timestamps, an optional file, and the lines of a call.

```fly
import fly.log
import fly.log.LogLevel

void main() {
    log.setLevel(LogLevel.DEBUG)
    log.info("server listening")     // 2026-07-31 15:00:27 [INFO] #0 main.fly:6 server listening
    log.debug("cache warmed")        // printed too
    log.trace("byte-level detail")   // not printed: TRACE is more verbose than DEBUG
}
```

Every line goes to **stderr** as
`YYYY-MM-DD HH:MM:SS [LEVEL] #N file.fly:LINE message`, with the time in UTC; `setFile` appends
it to a file as well. A message prints when its level is the threshold or a more severe one.
Writing a line never fails: one that cannot be written is dropped.

**The threshold** is read at the first message, or the first `getLevel` or `isOff`, from the
environment variable `FLY_LOG_LEVEL`: the name of a level in any case, or `off` to silence
everything; unset or unknown it is `INFO`. A program that calls `setLevel`, `setLevelName` or
`setOff` first wins, and the environment is never consulted. So `trace` and the lines of a call
are silent by default, and `FLY_LOG_LEVEL=trace` in the environment is enough to see them.

**The thread and the place of a line** (from 0.21.0). Every line says who wrote it and where:

```text
2026-12-13 20:11:08 [WARN] #0 main.fly:24 start
2026-12-13 20:11:08 [INFO] #1 main.fly:9 working
2026-12-13 20:11:08 [INFO] #2 main.fly:9 working
```

- `#N` is the thread: `#0` is the thread of `main`, also in a program with one thread. A thread
  started with `spawn` of `fly.sync` gets the next number, 1, 2, …, when it is started, and a
  number is never given again in the same run; when the same thread always starts the threads,
  each has the same number at every run. It is a number of Fly, not the identifier of the
  operating system.
- `file.fly:LINE` is where the call to `fly.log` is written: the name of the file, without its
  directory, and the line. The compiler passes it as a fixed text: nothing is looked up at run
  time. A function of your own that wraps `log.warn` shows the line inside it. A line has no
  place when the program was built with `--no-error-trace`, which keeps every file name out of
  the executable (`[WARN] #1 slow answer`), and when the function was called through a function
  value (`(void)(const string) say = log.warn`).

**The lines of a call.** `enter`, `exit` and `exitFail` print at `TRACE`, for instrumentation
written by hand. They are not indented: the thread number, and `>` and `<` of the same name,
follow a call. The compiler's option `--trace-calls` logs every call of a program the same way,
with the values it takes and returns and the failure that leaves it.

### `LogLevel`

```fly
public enum LogLevel
```

The levels of a message, from the most severe to the most verbose: `ERROR`, `WARN`, `INFO`,
`DEBUG`, `TRACE`. `.value` runs from 0 (`ERROR`) to 4 (`TRACE`); `.name` is the tag printed
between brackets. As a threshold `ERROR` lets only errors through, `TRACE` everything.

- `ERROR`: an error, always worth reading
- `WARN`: something unexpected that the program survives
- `INFO`: the normal progress of the program
- `DEBUG`: details for whoever is looking for a defect
- `TRACE`: the most detailed level

### `setLevel`

```fly
public void setLevel(const LogLevel level)
```

Sets the threshold: messages of this level or a more severe one print.

### `setLevelName`

```fly
public void setLevelName(const string name)
```

`setLevel` by name, `"error"` to `"trace"` in any case; `"off"` is `setOff`. An unknown name is
ignored.

### `setOff`

```fly
public void setOff()
```

Silences every level. There is no `OFF` in `LogLevel`: `isOff` tells.

### `isOff`

```fly
public bool isOff()
```

`true` when every level is silenced, by `setOff` or by the environment.

### `getLevel`

```fly
public LogLevel getLevel()
```

The threshold in force. When `isOff()` it is `ERROR`, the least verbose level: ask `isOff()` to
tell the two apart.

### `parseLevel`

```fly
public LogLevel parseLevel(const string name)
```

The level with a name, in any case; `INFO` for an unknown one, which `isLevelName` tells.

### `isLevelName`

```fly
public bool isLevelName(const string name)
```

`true` when the name is one of the five levels, in any case. `"off"` is not one.

### `setFile`

```fly
public void setFile(const string path)
```

Appends every printed line to the file `path` as well, which the first line creates when it
is not there; stderr stays active. A second call changes the file; `""` is ignored.

### `reset`

```fly
public void reset()
```

Back to the start: no file, and no threshold, so the next message reads `FLY_LOG_LEVEL` again.
Mainly for tests.

### `trace`

```fly
public void trace(const string msg)
```

Logs a message at `TRACE`.

### `debug`

```fly
public void debug(const string msg)
```

Logs a message at `DEBUG`.

### `info`

```fly
public void info(const string msg)
```

Logs a message at `INFO`.

### `warn`

```fly
public void warn(const string msg)
```

Logs a message at `WARN`.

### `err`

```fly
public void err(const string msg)
```

Logs a message at `ERROR`. It is `err` because `error` is a reserved word.

### `enter`

```fly
public void enter(const string name)
```

Logs `> name` at `TRACE`.

### `exit`

```fly
public void exit(const string name)
```

Logs `< name` at `TRACE`.

### `exitFail`

```fly
public void exitFail(const string name)
```

Logs `<! name` at `TRACE`, for a function left through an unhandled `fail`.

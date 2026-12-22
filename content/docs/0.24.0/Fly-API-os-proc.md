+++
aliases = ["/docs/fly-api-os-proc/"]
title = "fly.os.proc"
description = "The module fly.os.proc of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 122

[extra]
api = true
+++

# fly.os.proc

Run other programs, and talk to them while they run.

```fly
import fly.os.proc
import fly.os.proc.Output

int code = proc.run("git", {"fetch"})
Output o = proc.capture("git", {"status", "-s"})     // o.code, o.out, o.err
```

`run` and `capture` go on when the program has ended. A `Command` says more than a name and
its arguments: the directory, the variables, the input, a limit of time. A `Process` is a
program that runs while this one goes on.

**No shell is involved**: each argument reaches the program as it is given, on every
system, and needs no quoting. On Windows the program and the arguments make one command
line, at most 32767 characters.

**The exit code is a result**, whatever it is. A program that cannot be started is a
failure, `ProcError.NOT_STARTED`.

**Which program starts** (from 0.20.0, the same on every system): a name with a directory
part (`./tool`, `bin/tool`, `/usr/bin/git`) is that file. A bare name is searched in the
directories of `PATH`, in order, and only there, so a `git` left in the current directory
never starts in place of the installed one:

```fly
import fly.os.proc

proc.run("git")            // the git that PATH holds
proc.run("hello")          // ProcError.NOT_STARTED, even with a hello in the current directory
proc.run("./hello")        // the hello of the current directory
```

On Windows the search adds `.exe` to the name; a name with a dot is also tried as it is. On
Linux and macOS a file without an execute permission is skipped, and an empty `PATH` is
`/usr/bin:/bin`. An empty entry of `PATH` is skipped on every system.

### `ProcError`

```fly
public enum ProcError
```

The failures of starting a program and of talking to it. A program that ends with a code
that is not 0 is not a failure.

- `NOT_STARTED = 1`: the program cannot be started: no such program, not a program, a directory or an output
  file that cannot be used, or the system refused
- `OTHER = 2`: any other reason
- `TIMED_OUT = 3`: the time given to it ran out: it was stopped
- `TOO_LARGE = 4`: it wrote more than `maxOutput`: it was stopped

### `Command`

```fly
public struct Command
```

A program and how to run it. It is only data: the list and the map stay the caller's to
delete. `program`, `outFile` and `errFile` are found from the directory of **this**
program, not from `cwd`.

Past `timeoutMs` the program is stopped, with every program it started, and the call fails
with `ProcError.TIMED_OUT`; past `maxOutput`, with `ProcError.TOO_LARGE`. On Linux and
macOS a program that cut itself off from its parent, as a daemon does, is not found and
goes on.

```fly
import fly.data.List
import fly.os.io
import fly.os.proc
import fly.os.proc.Command
import fly.os.proc.Output

void main() {
    Command c = {program = "git", cwd = "/srv/repo", timeoutMs = 10000}
    c.args = new List<string>()
    c.args.add("gc")
    handle {
        Output o = proc.capture(c)
        io.printLn("{o.code}: {o.err}")
    }
    if error {
        io.printErrLn(error.message)      // 'git' did not end in 10000 ms
    }
    delete c.args
}
```

- `string program`: a name, searched in `PATH`, or a path
- `List<string> args`: its arguments, without the program itself; null for none
- `string cwd`: the directory it runs in; `""` for the one of this program
- `Map<string, string> env`: variables to add or change; null for none
- `bool clearEnv`: give it only the variables of `env`, and none of those of this program
- `string input`: the text it reads; with `""` it has the input of this program, or, as a `Process`, what
  `write` gives it
- `string outFile`: the file its output goes to, created or emptied; `""` for none
- `string errFile`: the file its errors go to; the same file as `outFile` keeps the order of the two
- `int timeoutMs`: the milliseconds it may take, from its start; 0 for no limit
- `int maxOutput = 67108864`: the most bytes of its output and its errors together that are kept in memory

### `Output`

```fly
public struct Output
```

How a program ended, and what it wrote.

- `int code`: its exit code, as `run` gives it
- `string out`: what it wrote to its output
- `string err`: what it wrote to its errors

### `run`

```fly
public int run(const string program)
```

Run a program and wait for it; it uses the input and the output of this one. It returns its
exit code: 0 to 255 on Linux and macOS, `128 + signal` when a signal ended it; on Windows
any number, the code of the exception for a crash. A program that cannot be started fails
with `ProcError.NOT_STARTED`.

```fly
public int run(const string program, const string[] args)
```

The same, with arguments.

```fly
public int run(const string program, const List<string> args)
```

The same, with the arguments in a list, which stays the caller's.

```fly
public int run(const Command c)
```

The same, as the `Command` says. Past its `timeoutMs` it fails with `ProcError.TIMED_OUT`.

### `capture`

```fly
public Output capture(const string program)
```

Run a program, wait for it, and give its exit code and what it wrote. Its output and its
errors are read together, so a program that fills both never stops. It reads the input of
this program.

It ends when the output does: a program left behind in the background, that still holds the
output, is waited for. It fails with `ProcError.NOT_STARTED` as `run` does, and with
`ProcError.TOO_LARGE` when the program writes more than 64 MiB (`maxOutput` of a `Command`
changes the limit); the program, and those it started, are then stopped.

```fly
public Output capture(const string program, const string[] args)
```

The same, with arguments.

```fly
public Output capture(const string program, const List<string> args)
```

The same, with the arguments in a list, which stays the caller's.

```fly
public Output capture(const Command c)
```

The same, as the `Command` says. What goes to a file of the `Command` is not in the result.
Past its `timeoutMs` it fails with `ProcError.TIMED_OUT`.

### `Process`

```fly
public class Process
```

A program that runs while this one goes on. Its input is written here, and its output and
its errors are read here unless the `Command` gives them a file. What it writes is kept
until it is read, at most `maxOutput` bytes.

`delete` stops it if it still runs, with every program it started; `detach` first leaves it
running. The limit of `timeoutMs` counts from the start: when it has passed, the operation
that waits stops the program and fails with `ProcError.TIMED_OUT`. One that finds more than
`maxOutput` bytes not read yet stops it and fails with `ProcError.TOO_LARGE`.

```fly
import fly.os.io
import fly.os.proc.Process

void main() {
    string[] args = {"-l"}
    Process bc = new Process("bc", args)
    bc.write("2^64\n")
    string answer = ""
    _, answer = bc.readLine()
    io.printLn(answer)          // 18446744073709551616
    delete bc
}
```

#### `new Process`

```fly
public Process(const Command c)
```

Start the program of a `Command`, and give it the `input` of the `Command` if there is
one. It fails with `ProcError.NOT_STARTED` when the program cannot be started.

```fly
public Process(const string program, const string[] args)
```

Start a program with these arguments. It fails as the other constructor.

#### `Process.write`

```fly
public void write(const string text)
```

Give it this text to read. It fails with `ProcError.OTHER` when the program reads no
more, or after `closeInput`.

#### `Process.closeInput`

```fly
public void closeInput()
```

It has been given everything: its input ends here.

#### `Process.readLine`

```fly
public bool, string readLine()
```

Wait for the next line of its output: `true` and the line, without the line break, or
`false` when none is left.

#### `Process.readErrLine`

```fly
public bool, string readErrLine()
```

The same for its errors.

#### `Process.wait`

```fly
public int wait()
```

Close its input and wait until it ends. It returns its exit code, as `run` gives it.
What it wrote can still be read.

#### `Process.kill`

```fly
public void kill()
```

Stop it at once, with every program it started. On Linux and macOS one that cut itself
off from its parent, as a daemon does, goes on.

#### `Process.detach`

```fly
public void detach()
```

Leave it running when this object is deleted. Its pipes are closed then: give it files
for what it writes.

### `waitAny`

```fly
public pointer waitAny(const List<Process> processes)
```

Wait for the first of these programs to end, and give its index in the list: `wait` of it
then gives its code. Take it out of the list before the next call, which would give it
again. Only these are waited for.

An empty list fails with `ProcError.OTHER`. A program of the list that passes its own
`timeoutMs` or `maxOutput` is stopped, and the call fails with `ProcError.TIMED_OUT` or
`ProcError.TOO_LARGE`.

### `cpuCount`

```fly
public int cpuCount()
```

The processors this process may run on, at least 1 (from 0.19.0): on Linux those of its
affinity mask (`taskset`, a container's CPU set), on macOS those online, on Windows those
of every processor group.

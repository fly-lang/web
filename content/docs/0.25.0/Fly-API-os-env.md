+++
aliases = ["/docs/fly-api-os-env/"]
title = "fly.os.env"
description = "The module fly.os.env of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 118

[extra]
api = true
+++

# fly.os.env

The process and its host: environment variables, command-line arguments, the working
directory, the system.

```fly
import fly.os.env

string home = ""
bool found = false
found, home = env.find("HOME")
if found == false {
    home = "/tmp"
}
```

`get`, `set`, `cwdGet` and `cwdSet` fail with an `EnvError`. The functions that only describe
the host (`hostname`, `arch`, `kernel`, `kernelVersion`, `exePath`) do not fail: they return
an empty string when the system gives no answer.

**The environment belongs to the whole process**: `set`, `del` and `cwdSet` change it for
every thread, and for the programs started from then on. Nothing here locks it.

**Text is UTF-8** on every system, and the paths are written as the system writes them:
`cwdGet` and `exePath` give `C:\proj\app` on Windows. The functions of `fly.os.path` read
both forms.

### `EnvError`

```fly
public enum EnvError
```

The failures of `fly.os.env`.

- `NOT_SET = 1`: `get` of a variable that is not set
- `OTHER = 2`: the system refused: the message has its code

### `get`

```fly
public string get(const string key)
```

The value of the environment variable `key`. Fails with `EnvError.NOT_SET` when the variable
is not set: use `find` when it may be missing.

On Windows the case of a name does not count. A variable set to the empty text is set, here and
in `find`.

### `find`

```fly
public bool, string find(const string key)
```

Whether the environment variable `key` is set, and its value; `false` and `""` when it is
not. It never fails. (From 0.21.0.)

### `set`

```fly
public void set(const string key, const string value)
```

Set the environment variable `key` to `value`, in place of the value it has. Fails with
`EnvError.OTHER` when the system refuses: an empty name, or one with a `=`.

### `del`

```fly
public void del(const string key)
```

Remove the environment variable `key`. A variable that is not set is accepted: there is
nothing to remove. It does not fail.

### `all`

```fly
public List<string> all()
```

Every environment variable, as `KEY=VALUE`, in the order the system gives them. The caller
deletes the list.

### `expand`

```fly
public string expand(const string s)
```

`s` with every `$VAR` and `${VAR}` replaced by the value of the variable. One that is not
set becomes an empty string. A value is put in as it is: a `$` inside it is not expanded.

After `$` the name is the longest run of ASCII letters, digits and `_`; between braces it is
everything up to the `}`, or to the end of `s` when there is none. A `$` cannot be kept: one
that no name follows is dropped too, so `"5$"` gives `"5"`.

```fly
import fly.os.env

env.set("APP", "demo")
string a = env.expand("/opt/$APP/bin")          // /opt/demo/bin
string b = env.expand("$\{APP\}_old")            // demo_old: in a literal { is written \{
```

### `cwdGet`

```fly
public string cwdGet()
```

The path of the current working directory. Fails with `EnvError.OTHER` when the system cannot
give it: the directory was removed, for instance.

### `cwdSet`

```fly
public void cwdSet(const string path)
```

Make `path` the current working directory. Fails with `EnvError.OTHER` when the system
refuses: `path` does not exist, is not a directory, or cannot be entered. The message has the
path and the system's code.

### `argsGet`

```fly
public List<string> argsGet()
```

The command-line arguments: first the program as it was started, then those of the user. The
caller deletes the list. The first may be a bare name: `exePath` gives the file.

On Windows they are read from the command line of the process as the Microsoft C runtime
splits it: spaces and tabs separate them outside quotes, a quoted span keeps them, and `\"`
is a quote.

### `argsCount`

```fly
public pointer argsCount()
```

How many command-line arguments there are, the program included: the size of `argsGet()`.

### `hostname`

```fly
public string hostname()
```

The name of the host, or `""` when the system does not give it.

### `osname`

```fly
public string osname()
```

The name of the operating system: `"linux"`, `"macos"` or `"windows"`.

### `arch`

```fly
public string arch()
```

The CPU architecture, as the system names it: `"x86_64"`, `"aarch64"` on Linux, `"arm64"` on
macOS. On Windows it is always `"x86_64"`. `""` when the system does not give it.

### `exePath`

```fly
public string exePath()
```

The absolute path of the running executable, whatever the first argument says: the file
itself, not the link or the junction the program was started through. It stays the same when
the link changes while the program runs. `""` when the system does not give it.

Prefer it to the first of `argsGet()`, which may be a bare name.

### `kernel`

```fly
public string kernel()
```

The release of the kernel, such as `"7.0.0-22-generic"`; on Windows the major and the minor
version, `"10.0"`. `""` when the system does not give it.

### `kernelVersion`

```fly
public string kernelVersion()
```

The version of the kernel: the text of its build on Linux and macOS, the build number on
Windows (`"26100"`). `""` when the system does not give it.

### `endianness`

```fly
public string endianness()
```

The byte order of the host, `"little"` or `"big"`.

### `platform`

```fly
public string platform()
```

One line that describes the host: `os=`, `arch=`, `kernel=`, `version=`, `host=` and
`endian=`, each with what the function above it gives, separated by spaces. `version` may
hold spaces itself, so the line is for people, not to be split.

### `exit`

```fly
public void exit(const int code)
```

End the program with the exit code `code`; it never returns. What the end of `main` does is
done here too: objects never deleted are reported and released, and a `BufWriter` writes the
bytes it holds. Linux and macOS keep only the low 8 bits of the code.

### `allCount`

```fly
public pointer allCount()
```

How many environment variables are set: the size of `all()`.

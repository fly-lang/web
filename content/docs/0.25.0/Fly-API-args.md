+++
aliases = ["/docs/fly-api-args/"]
title = "fly.args"
description = "The module fly.args of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 100

[extra]
api = true
+++

# fly.args

The options of a program, from its command line.

```fly
import fly.args.Args
import fly.os.io
import fly.str

Args a = new Args("fly-registry", "Serves Fly packages")
a.option("port", "p", "5000", "TCP port")
a.flag("once", "", "serve one request and stop")
a.parse()
int port = str.toInt(a.get("port"))
bool once = a.has("once")
io.printLn(a.help())
delete a
```

A program declares its options with `option` and `flag`, calls `parse`, then reads them by
name.

- Accepted: `--port 80`, `--port=80`, `-p 80`. When an option comes twice, the last one counts.
  After `--`, everything is an argument.
- The argument after an option is its value unless it starts with `-`: `--port --once` is a
  missing value, so a forgotten value never takes the next option with it. A value that starts
  with `-` is written `--offset=-5`. A lone `-` is an ordinary value or argument.
- Short names are not joined: no `-abc`, no `-p80`, and no `-p=80`. There are no subcommands.
- An argument that starts with `-` and is no option, such as `-5`, goes after `--`.

The module fails with the constants of `ArgsError`.

### `ArgsError`

```fly
public enum ArgsError
```

The failures of this module. The message names the option as it was written, without the
value after it or after its `=`.

- `UNKNOWN_OPTION = 1`: an option on the command line that was not declared: `unknown option '--prot'`
- `MISSING_VALUE = 2`: an option without its value: `option '--port' needs a value`
- `UNEXPECTED_VALUE = 3`: a value given to a flag: `option '--once' takes no value`
- `NOT_DECLARED = 4`: `get` or `has` of a name that was not declared; `get` of a flag
- `BAD_DECLARATION = 5`: a name that is empty, starts with `-`, holds `=` or is taken; a short name that is not one
  character, is `-` or `=`, or is taken

### `Args`

```fly
public class Args
```

The options a program accepts, and what its command line gave.

#### `new Args`

```fly
public Args(const string name, const string about)
```

The options of the program `name`; `about` says in a line what the program does, and may be
`""`. Both are for `help`.

#### `Args.option`

```fly
public void option(const string name, const string shortName, const string defaultValue, const string help)
```

Declare `--name`, an option with a value, which is `defaultValue` when it is not given.
`shortName` is its one-character form, `""` for none; `help` is its line in `help()`. Fails
with `ArgsError.BAD_DECLARATION`.

#### `Args.flag`

```fly
public void flag(const string name, const string shortName, const string help)
```

Declare `--name`, an option without a value: `has` says whether it was given. `shortName`
and `help` are as in `option`, and it fails in the same way.

#### `Args.parse`

```fly
public void parse()
```

Read the arguments of the program. Fails with `ArgsError.UNKNOWN_OPTION`, `MISSING_VALUE` or
`UNEXPECTED_VALUE`. A program that wants its own message handles the failure:

```fly
import fly.args.Args
import fly.os.env
import fly.os.io

Args a = new Args("tool", "")
handle {
    a.parse()
}
if error {
    io.printErrLn("error: {error.message}")
    env.exit(1)
}
```

```fly
public void parse(const List<string> args)
```

Read the arguments in `args`, without the name of the program: for tests. What an earlier
`parse` found is forgotten.

#### `Args.get`

```fly
public string get(const string name)
```

The value of the option `name`, its default when it was not given. Fails with
`ArgsError.NOT_DECLARED` when no option with a value has that name.

#### `Args.has`

```fly
public bool has(const string name)
```

Was the option or the flag `name` on the command line. Fails with `ArgsError.NOT_DECLARED`.

#### `Args.rest`

```fly
public List<string> rest()
```

The arguments that are not options, in order. The list belongs to this object: do not delete
it. The next `parse` fills it again.

#### `Args.help`

```fly
public string help()
```

The text that explains the program: its name, then a line for each option in the order they
were declared. There is no line break at the end. The program decides when to print it: no
option `--help` is declared by itself.

```text
fly-registry - Serves Fly packages

  -p, --port <value>  TCP port (default: 5000)
      --once          serve one request and stop
```

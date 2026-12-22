+++
aliases = ["/docs/fly-api-fuzzer/"]
title = "fly.fuzzer"
description = "The module fly.fuzzer of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 108

[extra]
api = true
+++

# fly.fuzzer

The fuzzer of `fly test --fuzz` (fly-lang/fly#533). A program does not call it: the test
runner the compiler writes for a suite calls it, once for each method whose name ends in
`Fuzz` and takes one `const string`:

```fly
suite HeaderFuzzSuite {
    void parseFuzz(const string data) {
        handle {
            parseHeader(data)
        }
    }
}
```

The method gets inputs, one per call. A failure it handles is an answer like another; a
failure that leaves it, a run-time error or a crash is a **finding**, and its input is saved
in `fuzz/<suite>/<method>/` next to the suite's file.

**`fly test`** (a build without `--fuzz`) runs the method once with each saved input: an
input that found a defect stays as a test that the defect is gone.

**`fly test --fuzz`** (a build with `--fuzz`) fuzzes each method for `FLY_FUZZ_TIME` seconds
(60 by default), in a process of its own that the suite's process watches, so that a
crash, a run-time error or an input that never ends is seen and its input saved. The
fuzzer starts from the inputs kept in `.fly/fuzz/<suite>/<method>/` of the current
directory (an empty one the first time) and from the saved ones, changes them, and keeps
the inputs that make the code run blocks, or block counts, that no input did before. It
also takes the values the code compares the input with (a number, a string `==`, a
`str.startsWith`...) and tries them in the input. It stops at the first finding.

The variables: `FLY_FUZZ_TIME` the seconds of each method; `FLY_FUZZ_SEED` the start of
the random numbers (a number), to run the same inputs again on the same machine.
`FLY_FUZZ_TARGET` and `FLY_FUZZ_STATE` are what the suite's process gives the one that
fuzzes: not to be set by hand.

### `begin`

```fly
public bool begin(const string suiteName, const string method, const string dir, const bool fuzzing)
```

begin — whether this process runs inputs through `method` of the suite `suiteName`, whose file is
in `dir`; `fuzzing` for a build with --fuzz. In the suite's process of such a build it starts
the process that fuzzes the method, waits for it, reports, and says no.

### `more`

```fly
public bool more()
```

more — whether there is another input.

### `input`

```fly
public string input()
```

input — the next input.

### `done`

```fly
public void done(const int code, const pointer msg)
```

done — the input ended, with the failure `code` (0: none) and its message `msg` (a C string)
leaving the method.

### `end`

```fly
public int end()
```

end — the method is done: how many of its inputs failed.

### `inputs`

```fly
public int inputs()
```

inputs — how many inputs the method ran, as cases of the suite.

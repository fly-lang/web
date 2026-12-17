+++
title = "Testing"
description = "First-class, zero-overhead testing built into Fly: inline test blocks, suites, case steps, and the built-in fly --suite runner."
template = "docs-page.html"
weight = 3
+++

# Testing

Fly ships a test system that is intrinsic to the language: tests live directly inside
production code, are invisible in release builds, and require no test harness or separate
build target.

---

## Overview

The system has two complementary halves:

- **`test {}` blocks** — inline observers that live inside production functions and read
  local state. They are completely stripped at the IR level in release builds (zero overhead,
  zero binary size increase).
- **`suite` declarations** — test drivers that supply inputs and activate the blocks in
  test mode.

The guiding principle is that tests are *documentation of the implementation*, not of the
public interface. A `test {}` block sees what the function around it sees, its private
state included; a `suite` is not subject to visibility at all (see
[Visibility](#visibility) below).

---

## Inline test blocks — `test {}`

A `test {}` block can appear anywhere inside a function or method body.

```fly
import fly.assert.*

string classify(const int n) {
    string label = "zero"
    if n > 0 {
        label = "positive"
        test {
            assertTrue(label == "positive", 1)
        }
    } elsif n < 0 {
        label = "negative"
        test {
            assertTrue(label == "negative", 2)
        }
    }
    return label
}
```

### Scope rules

Inside a `test {}` block, three scopes are available:

| Scope | Contents | Access |
|---|---|---|
| 1 | All locals of the enclosing function | **read-only** |
| 2 | All module-level symbols (functions, globals) | read and call |
| 3 | Fields and helper methods of the active suite | read and call |

By design, a `test {}` block is meant to be an **observer**: it should only read locals and
call helpers, never mutate the enclosing computation. Treat enclosing locals as read-only:

```fly
test {
    label = "overridden"   // don't do this — test blocks should only observe
}
```

A value a function is about to return is reachable the same way: keep it in a local, assert
on that local, and `return` it — a test block cannot see the value of a `return` itself.

> ⚠️ Read-only enforcement is **not yet active** in the current compiler. The resolver tracks
> that it is inside a test block (an `InTestBlock` flag) but does not yet reject writes, so
> the example above currently compiles. Follow the convention until the check is wired up.

### Release vs test builds

In a release build (any compile without `--test`/`--suite`), the compiler
strips every `test {}` block at the Sema stage — no IR is emitted, no binary size increase.

In test mode (`fly --test`, implied by `fly --suite`), each block is wrapped
in a TLS-guarded branch:

```
load @__fly_test_ctx_ptr
if null → skip (production call path, no suite active)
if non-null → execute the test block
```

This means production calls to the same function — made from non-suite code even during a
test run — skip the blocks silently.

---

## `suite` declarations

A `suite` is a top-level declaration, syntactically parallel to `class`, that drives test
execution.

```fly
suite MathSuite {

    // lifecycle hooks — recognised by exact name
    void setup()    { /* runs once before all test-methods */ }
    void teardown() { /* runs once after all test-methods */ }

    // helper method — callable from case blocks
    List<int> makeRange(const int from, const int to) { ... }

    // test-method — recognised by the "Test" suffix
    void classifyTest() {
        case "positive": classify(5)
        case "negative": classify(-3)
        case "range": {
            for n in makeRange(1, 10) {
                classify(n)
            }
        }
    }
}
```

### Visibility

Inside a `suite` declaration no visibility check applies (from 0.16.0). A suite may use
every declaration of the namespace it declares, if any, and of the namespaces its file
imports:

- a `private` or `protected` member of a class: field, method, constructor, static or not;
- a `private` function or type of another file;
- a function or type without a modifier of another namespace.

```fly
import lib.shapes

suite ShapesSuite {

    void boxTest() {
        case "the private state of a Box": {
            shapes.Box b = new shapes.Box(8)        // a private constructor
            assert.assertEqI(b.secret, 8, 1)        // a private field
            assert.assertEqI(shapes.hush(), 11, 2)  // a function private to its file
            delete b
        }
    }
}
```

Three things to know:

- The freedom is the suite's own. A function declared in the suite's file outside the
  `suite { … }` is ordinary code, and so is a `test {}` block, which follows the rules of
  the function it sits in.
- A suite reaches what it **imports**. The files with no `namespace` (the default
  namespace) cannot be imported, and a suite with no namespace is not one of them: give the
  code under test a `namespace`.
- When two files of a namespace each have a `private` function with the same name and
  parameter types (or a `private` type of the same name), the name alone does not say
  which file is meant, and the suite gets an error naming both files.

The rule is about code compiled from source with the suite; a library linked from a `-L`
directory shows only what its header declares (of a `public` class: every field, and
the methods that are not `private`). The full rules of `private`, `protected`
and the missing modifier are in the
[Language Reference](@/docs/Fly-Language-Reference.md#11-1-visibility-modifiers).

### Method roles

| Method | Recognition | Executed by runner |
|---|---|---|
| `setup()` | Exact name | Once, before all test-methods |
| `teardown()` | Exact name | Once, after all test-methods (even on failure) |
| `nameTest()` | `Test` suffix | Automatically, in declaration order |
| `nameFuzz(const string data)` | `Fuzz` suffix | Once with each input it saved; fuzzed by `fly test --fuzz` ([Fuzzing](#fuzzing-fuzz), from 0.24.0) |
| Any other name | — | Helper; callable from cases, never run directly |

`setup` and `teardown` are **not** language keywords — they are plain identifiers that the
compiler recognises by their exact name inside a suite. Outside a suite they are ordinary
identifiers.

> `case` blocks are only parsed inside methods whose name ends in `Test` — in
> a helper method, `case` is a syntax error.

### Suite instance state

A suite is a real instance: the runner allocates one zero-initialised object
per suite and passes it as `this` to `setup`, every test-method and
`teardown`. Instance **fields** and **helper methods** work exactly like in a
class:

```fly
suite CounterSuite {
    int calls            // shared across the suite's methods, starts at 0

    int bump() {         // helper — full `this` access
        this.calls = this.calls + 1
        return this.calls
    }

    void stateTest() {
        case "fields persist across cases": {
            this.bump()
            this.bump()
            assertEqI(this.calls, 2, 1)
        }
    }
}
```

### Handled errors inside cases

A `handle {}` block inside a case owns its errors: a failure **caught by a
handle never fails the case** — the per-statement check is suspended inside
the guarded block, exactly matching standalone semantics. Only errors that
escape every handle reach the runner:

```fly
void recoveryTest() {
    case "fallback path": {
        handle {
            mightFail()          // a caught failure stays inside the handle
        }
        if error { useFallback() }
        assertTrue(ok(), 1)      // an UNCAUGHT failure here fails the case
    }
}
```

### Implicit `main()`

A suite file gets a generated `main()` that runs the suite and **reports every
case**:

```
suite <Name>
  <firstTest>
    <case label> ... ok
    <case label> ... FAIL(<code>): <message>
    <case label> ... ok
      warning: 2 objects not deleted (32 B)
  <secondTest>
    ...
suite <Name>: <N> cases, <P> passed, <F> failed
```

A failed case names the constant of its failure when the code comes from an
enum, and the lines of its trace follow, down to the line of the case itself
(from 0.21.0):

```
    an empty port ... FAIL(1): AppError.BAD_PORT: empty port
          at parsePort          (config.fly:5:9)
          at loadConfig         (config.fly:11:13)
          at PortSuite.portTest (PortSuite.fly:5:21)
    the default port ... FAIL(102): assertEqI: got 80, expected 81
          at assertEqI          (assert.fly:21:9)
          at PortSuite.portTest (PortSuite.fly:9:20)
```

The line still starts with `FAIL(<code>)`. A suite built with
`--no-error-trace` prints the first line alone. Up to 0.20.0 a failed case
printed `FAIL(<code>): <message>` and nothing else.

A case that leaves class objects alive gets a `warning:` line under its result
(from 0.16.0): a warning only, the case still passes; what a static field holds
is not counted. At the end the suite's
`main` prints the end-of-program report by class, on stderr, like any program
(Language Reference §6.6).

Flow: `setup()` → each test-method (each `case` reported individually) →
`teardown()` → summary. Rules:

- A failing case does **not** stop the run: the error is reported and the next
  case executes (per-case isolation).
- Within one case the **first** failure wins: the runner checks the error after
  every statement and jumps to the case's report as soon as one is recorded.
  On the way the case's strings and arrays are released, as a `return` releases
  them (from 0.16.0; up to 0.15.x they were left behind). Its objects are not: a
  case that must not leave them for its leak warning deletes them before the
  failure, or catches it with `handle`, deletes and fails again (fly-lang/fly#321).
- A `fail` written directly in a case body, and an index out of range there,
  end the case the same way: the case is reported on its own line and the next
  case runs (from 0.16.0). Up to 0.15.x they returned from the test-method: the
  failure was reported as `body ... FAIL(...)` and the method's later cases were
  skipped.
- If `setup()` fails, it is reported (`setup ... FAIL(...)`), the test-methods
  are **skipped**, and `teardown()` still runs.
- A `fail` that escapes a test-method outside any `case` is reported as
  `body ... FAIL(...)`.
- Exit code: **0** when every case passed, **1** otherwise (the individual
  codes are in the report lines).
- The case label line is printed *before* the body runs and completed by the
  result: if a case crashes the process, the last printed text names it.

---

## `case` blocks in test-methods

Inside a test-method, `case "label": { ... }` defines a named execution step.

```fly
void classifyTest() {
    case "positive": classify(5)
    case "negative": classify(-3)
    case "zero":     classify(0)
}
```

### Semantics vs `switch`

`case` in a test-method is **not** a switch: all cases execute sequentially without
`break`. The label is a plain string used for identification, not a dispatch value.

### Error scope isolation

Each case zeroes the shared error struct on entry and consumes it (reporting
`ok` or `FAIL`) on exit, so an assertion failure in one case does not affect
subsequent cases — each case is an independent unit of verification. Within a
case, the runner checks the error after every statement: the **first** failure
ends the case immediately (later statements do not run).

### Single-statement shorthand

A one-liner body does not need braces:

```fly
case "empty string": process("")
case "nil check": {
    // multi-statement case needs braces
    int r = divide(10, 2)
    assertEqI(r, 5, 1)
}
```

### Validation

Using `case` outside a suite test-method is a compile error.

### Cases that end their process — `expect`

Some outcomes end the whole process: a run-time error such as a division by
zero (exit code 134), an out-of-memory stop, a crash the
language does not check (a stack overflow, a raw pointer that points nowhere),
or a failure that reaches the end of a program. A case cannot watch them from
inside the suite's process, since they would stop it. A case that **must** end
that way says so after its body, on the same line:

```fly
import fly.assert

int split(const int total, const int parts) {
    return total / parts
}

int down(const int n) {
    return down(n + 1) + 1
}

suite TrapSuite {

    void stopTest() {
        case "a division by zero": {
            int n = split(10, 0)
        } expect fail 134, "division by zero at"
        case "a failure that leaves the case": {
            fail 7, "seven"
        } expect fail 7
        case "a stack overflow": {
            int r = down(0)
        } expect crash
        case "an ordinary case": {
            assert.assertEqI(split(10, 2), 5, 1)
        }
    }
}
```

```
suite TrapSuite
  stopTest
    a division by zero ... ok
    a failure that leaves the case ... ok
    a stack overflow ... ok
    an ordinary case ... ok
suite TrapSuite: 4 cases, 4 passed, 0 failed
```

The two forms:

| Form | The case's process must |
|---|---|
| `expect fail <code>` | end with the exit code `<code>`: a run-time error (`134`, `2989`…), an out-of-memory stop, or a failure the case does not handle, which is printed as `main` prints it (`error <code>: <message>`) |
| `expect fail <code>, "<text>"` | the same, and its stderr must contain `<text>`: a fragment of the message, its position included when written (`at <file>:<line>:<col>`, the file as the compiler was given it) |
| `expect crash` | end by a crash: a signal on Linux and macOS, an exception code (`0xC0000000` and up) on Windows. It takes no message: what a crash prints differs from one system to another |

How it runs:

- A case with an `expect` runs in a **process of its own**: the suite's
  program starts itself again, with the environment variable `FLY_SUITE_CASE`
  naming the case. That process runs the suite's field initializers and
  `setup()`, then the test-method that holds the case, with every other case
  skipped, and ends at the end of the case, like a `main`: with the failure
  that left the case (its `error <code>: <message>` on stderr) or with 0. The
  suite's own process runs every other case as before, and `teardown()`.
- The code is compared as the system reports it: all of it on Windows, its low
  8 bits on Linux and macOS (`expect fail 2989` matches the 173 a POSIX shell
  sees).
- A process that does not end as the `expect` says fails the case, with the
  code it ended with and up to 8 lines of its stderr:

```
    a division by zero ... FAIL(0): expected fail 134, the case ended with 0
    a failure that leaves the case ... FAIL(4): expected fail 7, the case ended with 4
      error 4: four
    a stack overflow ... FAIL(5): expected a crash, the case ended with 5
      error 5
    a wrong message ... FAIL(3): stderr does not hold "four"
      error 3: three
```

- The process of a case reads `FLY_SUITE_CASE` and removes it at once, so a
  program the case starts does not see it. Its stdout is not shown.
- `expect` alone, `expect fail` without a code, `expect fail 0` (a case that
  ends normally needs no `expect`) and `expect crash, "…"` are compile errors;
  so is `expect` on the line after the body, which would begin a statement of
  its own.
- A case without `expect` that stops the process still stops the whole suite:
  its line is left without a result, as up to 0.16.0 for every case.

Up to 0.16.0 there was no `expect`: a test of a run-time error was a program of
its own, built and run by a script or by a suite that started `fly`.

---

## Assertions — `fly.assert`

The assertion helpers live in the **`fly.assert`** namespace (standard library file
`std/lib/assert.fly`). Import it explicitly — a wildcard import brings the helpers into
scope so they can be called without a prefix:

```fly
import fly.assert.*     // assertTrue, assertEqI, … directly in scope
// or:
import fly.assert       // call as assert.assertTrue(...), assert.assertEqI(...)
```

Every assertion takes a **trailing `const int code`** argument. When the check
fails, the assertion does `fail code, <message>` — it records a language `error`
(code + descriptive message, e.g. `assertEqI: got 5, expected 7`) in the
caller's error struct. A passing assertion does nothing.

What happens to the recorded error depends on the context:

- **Inside a suite `case`**: the runner detects it right after the failing
  statement, prints `<label> ... FAIL(<code>): <message>`, and moves on to the
  next case.
- **In a plain `main()`-based test**: the error propagates to `main()`, which
  prints `error <code>: <message>` to stderr and exits with `<code>`. From
  0.15.1 a failure cannot be ignored: the test stops at the first failing
  assert, so the reported failure is the FIRST one (up to 0.15.0 execution went
  on and the last failing assert won).

| Function | Signature | Exits with `code` when |
|---|---|---|
| `assertTrue` | `(const bool b, const int code)` | `b` is false |
| `assertFalse` | `(const bool b, const int code)` | `b` is true |
| `assertEqI` | `(const int got, const int exp, const int code)` | `got != exp` |
| `assertEqL` | `(const long got, const long exp, const int code)` | `got != exp` |
| `assertStr` | `(const string got, const string exp, const int code)` | strings differ |
| `assertNotEmpty` | `(const string s, const int code)` | `s` is empty |
| `assertGtI` | `(const int got, const int threshold, const int code)` | `got <= threshold` |
| `assertApprox` | `(const double got, const double exp, const int code)` | `\|got - exp\| > 1e-9` |
| `assertApproxEps` | `(const double got, const double exp, const double eps, const int code)` | `\|got - exp\| > eps` |
| `errExit` | `(const int code)` | always — unconditional `fail code` |

> Use distinct codes per assertion: the code appears in the report line
> (`FAIL(<code>): <message>`) and, for `main()`-based tests, becomes the exit
> code. A suite binary always exits `0`/`1` — the codes live in the report.

```fly
import fly.assert.*

void divideTest() {
    case "basic": {
        int r = divide(10, 2)
        assertEqI(r, 5, 1)
    }
    case "negative dividend": {
        int r = divide(-6, 3)
        assertEqI(r, -2, 2)
    }
}
```

---

## Running tests — `fly --suite`

`fly` compiles a **directory** (never a list of files — see
[Command Line](@/docs/Fly-CLI.md)): the suites are discovered from the source
root, compiled into **one test executable**, and run. `fly` exits with the
run's code: **0** = every case passed, **1** = any failure.

```sh
# Every suite under the current directory, one binary, one run
fly --suite

# Every suite under ./src
fly --suite --src-dir src

# One suite by name
fly --suite=MathSuite

# One suite by fully qualified name
fly --suite=fly.math.test.MathSuite

# Every suite in a NAMESPACE (sub-namespaces included):
fly --suite=fly.math.test

# Run a single test-method ("Prova" matches "Prova" or "ProvaTest")
fly --suite=MathSuite --test=Prova
```

The `--suite=<Sel>` selector accepts three forms:

| Selector | Runs |
|---|---|
| `MathSuite` | the suite with that name |
| `fly.math.test.MathSuite` | that exact suite, disambiguated by namespace |
| `fly.math.test` | **every** suite declared in that namespace or any namespace under it |

Organise suites by namespace and whole areas become runnable in one command
(`--suite=fly.std.test`, `--suite=fly.compiler.codegen.test`, …).

Notes:

- `--suite` implies test mode (`test {}` blocks are compiled in).
- The suites it selects are built into **one** executable, wherever their
  files lie below the source directory. With no `-o` it is named after the
  selector, after the suite when there is one, and after the source directory
  when there are several (`fly --suite` in `myproj/` builds `myproj`); see
  [Output and paths](@/docs/Fly-CLI.md).
- A selector matching **no** suite or namespace is an error.
- A `--test=<Method>` filter matching **zero** test-methods across the
  selected suites is a **compile error** — a typo'd filter cannot produce a
  green "0 cases" run.
- A bare `--test` (no value) compiles in test mode without running anything —
  useful for library builds whose `test {}` blocks are activated by a suite
  linked later.
- The suite/method filters are applied at compile time in the implicit
  `main()`.

---

## Coverage — `--coverage`

Which lines of the project do the suites run? From 0.24.0 `fly test --coverage`
answers. Take a function with a check that no suite reaches:

```fly
namespace shop

public int discount(const int price, const int percent) {
    if percent < 0 || percent > 100 {
        fail 1, "bad percent"
    }
    int cut = price * percent / 100
    return price - cut
}
```

```
> fly test --coverage
…
suite PriceSuite: 1 cases, 1 passed, 0 failed
  PASS  test/PriceSuite
coverage
  src/price.fly   lines 3/4 75.0%   functions 1/1 100.0%   not run: 5
  total           lines 3/4 75.0%   functions 1/1 100.0%
written: .fly/coverage/lcov.info
```

Line 5, the `fail`, has never run. The report is printed whatever the suites
say, and a low number is not a failure: the exit code is that of the suites.

`.fly/coverage/lcov.info` is the same report in the format of `lcov`. Editors
that color the lines (in VS Code, the extensions that read `lcov.info`) and web
services read it, and `genhtml` makes HTML pages of it. It is below `.fly/`,
like everything a build writes: a tool that looks for it elsewhere needs its path.

What is counted:

- **The sources of the targets** of `Manifest.fly`, also the files no suite
  reaches. The suites, the files beside them and the `test { }` blocks are not;
  nor are the dependencies. A project with no target reports every source of its own
  the suites are built with.
- **A line** is one where a statement starts, or an `elsif`. It has run when
  every statement that starts on it has: in `if n > 100 return 3` the line stays
  among those not run until the `return` runs too. Fly says whether a line has
  run, not how many times: in `lcov.info` the count is 1 or 0. Which values a
  condition took is not reported.
- **A function** is each function, method, constructor and destructor with a
  body. A lambda is part of the function that holds it.
- **A template** (`Box<T>`, `pick<T>`) is counted once, whatever its instances.

A line counts as soon as it starts, so what ran before a run-time error, in
another thread or in the process of a case with an `expect` is in the report.

### A program the suites start

A suite may start a program of the same project, with `fly.os.proc`. What it
runs is counted when the program is built with the option too:

```sh
fly build --coverage      # into .fly/coverage/debug
fly test --coverage
```

The suite must start the program in `.fly/coverage/debug`: a build with
`--coverage` never replaces the one in `.fly/debug`. Build it again after a change of
its sources: a source that changed after the build is left out of what the program
ran, and the report says so.

A program built with `--coverage` works everywhere, but the marks go to the
files of the directory it was built in: on another machine they are lost. It is
bigger and slower than a plain one; do not ship it. A build without the option
is the same as ever, byte for byte.

### Without a project

`fly --suite --coverage` reports, after the run, the sources below the source
directories; `--coverage=<dir>`, repeatable, only those below `<dir>`:

```sh
fly --suite --src-dir src --coverage=src/lib --out-dir build
```

The marks and `lcov.info` go to `coverage` in the output directory, or to the
directory `--coverage-data` names. The marks of several runs on the same
directory add up: delete it to start again.

## Fuzzing — `--fuzz`

A suite tests the inputs someone thought of. A fuzzer makes up the others. From
0.24.0 a method of a suite whose name ends in `Fuzz`, and that takes one `const
string`, is a fuzz target:

```fly
namespace shop

import fly.str

// parseHeader — the version after the magic "FLY1"
public int parseHeader(const string data) {
    if str.startsWith(data, "FLY1") && str.len(data) > 4 {
        int n = (int)str.byteAt(data, 4) & 255
        if n > 200 {
            return 1000 / (n - 222)
        }
        return n
    }
    return 0
}
```

```fly
import shop

suite HeaderSuite {

    void parseFuzz(const string data) {
        shop.parseHeader(data)
    }
}
```

`fly test --fuzz` runs the method with inputs it makes up, one after another, for
60 seconds (`--fuzz-time <seconds>` changes it), and stops at the first **finding**:
an input with which a failure leaves the method, a run-time error stops it, it
crashes, or it does not end. A failure the method handles is an answer like any
other: the method says, with `handle`, which failures are fine.

```
> fly test --fuzz
suite HeaderSuite
  parseFuzz
    fuzz 60 s ... FOUND(134): the process ended
      input: /home/me/shop/test/fuzz/HeaderSuite/parseFuzz/d5933b2146ae1950 (15 bytes) 46 4c 59 31 de 61 03 cf d2 35 82 f5 1a 34 8c "FLY1.a...5...4."
      error 134: division by zero at src/shop.fly:10:13
suite HeaderSuite: 1 cases, 0 passed, 1 failed
  FAIL  test/HeaderSuite
```

Changing bytes at random, an input that starts with `FLY1` and has 222 after it
comes once in 2^40 tries. The fuzzer gets there in a second, because the code built
for it tells it two things:

- **which blocks of code each input ran**, and about how many times: an input that
  reaches a block, or a count, that no input reached before is kept, and the next
  inputs are made from those kept;
- **what the code compared the input with**: a number (`n > 200`), two strings
  (`==`), the strings given to a function of `fly.str` that compares or looks for
  one in the other (`startsWith`, `equals`, `indexOf`…). The fuzzer puts those
  values in the input: `FLY1` comes from the `startsWith`.

The input of a finding is saved next to the suite, in
`fuzz/<suite>/<method>/`, named by its hash: commit it. A plain **`fly test`**
runs the method once with each saved input, as a case of the suite:

```
> fly test
suite HeaderSuite
  parseFuzz
    d5933b2146ae1950 ... ok
suite HeaderSuite: 1 cases, 1 passed, 0 failed
```

so the input that found the defect stays as a test that it is gone, in the CI
too. A suite without saved inputs shows nothing for the method. `fly test` does not
fuzz, and a CI should not either: fuzzing takes minutes, and an input found on one
run may not be found on the next.

The inputs kept between runs (the ones that reached something new) are in
`.fly/fuzz/<suite>/<method>/`; the next `fly test --fuzz` starts from them, and
from the saved ones. To give it a start, put some inputs there by hand: a valid
document, a header. The suites are built into `.fly/fuzz-build/`: a fuzz build
never replaces the one of `fly test`. Only the suites that have a fuzz method run.

What to know:

- **The fuzzer sees the code built with `--fuzz`**: the sources of the project and
  the suites. The dependencies and the standard library are libraries already built:
  the fuzzer does not see their blocks, only the strings given to `fly.str`.
- Each method runs in a process of its own, started by the suite's: a crash or a
  run-time error ends that process, and the suite's reports it. A method that runs
  more than 30 seconds past the time given to it is stopped, and its input is a
  finding.
- An input is at most 4096 bytes. It is a `string` of any bytes: not always text.
- A method may keep the input, or change state of the suite: each input should run
  as if it were the first. Objects it leaves are reported at the end, as for a case.
- `FLY_FUZZ_TIME` is the same as `--fuzz-time`; `FLY_FUZZ_SEED` (a number) starts
  the random numbers in the same place, to make the same inputs again on the same
  machine.

### Without a project

`fly --suite --fuzz` builds the suites with `--fuzz` and fuzzes their fuzz methods,
`FLY_FUZZ_TIME` seconds each:

```sh
FLY_FUZZ_TIME=30 fly --suite --fuzz --src-dir src --out-dir build
```

The fuzz methods of the standard library's suites, in `std/test/fuzz`, are fuzzed by
`ci/linux/fuzz_std.sh` (`ci\windows\fuzz_std.ps1` on Windows), which first builds
the standard library itself with `--fuzz`: by hand, never in the CI.

---

## Complete example

**`src/math.fly`** — production code with inline tests:

```fly
namespace math

import fly.assert.*

// Returns a string classification of n.
// test {} blocks observe intermediate state during suite runs.
string classify(const int n) {
    string label = "zero"
    if n > 0 {
        label = "positive"
        test {
            assertTrue(label == "positive", 1)
            assertTrue(n > 0, 2)
        }
    } elsif n < 0 {
        label = "negative"
        test {
            assertTrue(label == "negative", 3)
        }
    } else {
        test {
            assertEqI(n, 0, 4)
        }
    }
    return label
}
```

**`src/MathSuite.fly`** — the test driver:

```fly
import math

suite MathSuite {

    void setup() {
        // Initialise any shared state here.
    }

    void teardown() {
        // Clean up shared state here.
    }

    void classifyTest() {
        case "positive":  math.classify(7)
        case "negative":  math.classify(-4)
        case "zero":      math.classify(0)
    }
}
```

**Running:**

```sh
fly --suite --src-dir src
# → discovers MathSuite.fly, pulls math.fly through the import, compiles in
#   test mode and runs the suite
# → setup → classifyTest (3 cases, each reported) → teardown → summary
# → exits 0 when every case passed
```

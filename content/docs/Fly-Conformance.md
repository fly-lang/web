+++
title = "Conformance"
description = "What Fly actually checks: compile-time rules enforced by the released 0.14.6, by 0.14.7 and by the seed; the run-time behaviour of unsafe operations; and the known limits of the standard library."
template = "docs-page.html"
weight = 6
+++

# Conformance and safety status

The [Language Reference](@/docs/Fly-Language-Reference.md) describes the
language as designed. This page records **what the released compiler enforces
today**, so you know which guarantees you can rely on and which rules you must
keep yourself.

Everything below was observed by compiling and running a probe program. Three
compilers are compared:

- **0.14.6** — the current release of the self-hosted compiler;
- **0.14.7** — the next release of the self-hosted compiler (branch `release/0.14.X`), which
  closes the gaps listed here;
- **Seed** — the C++ bootstrap compiler, 0.13.18.

Status values:

- **Enforced** — violating the rule is a compile error.
- **Checked** — violating the rule is detected at run time.
- **Not enforced** — the compiler accepts the program; the behaviour is
  described. Treat these as rules you must follow by hand.
- **Internal error** — the compiler stops in its back end without a source
  position, instead of reporting a diagnostic.

---

## Compile-time rules

| Rule | 0.14.6 | 0.14.7 | Seed |
|---|---|---|---|
| Every function declares a return type | Enforced | Enforced | Enforced |
| A value function returns on every path | Enforced | Enforced | Enforced |
| The number of returned values matches the declaration | Enforced | Enforced | Enforced |
| An undefined name is an error | Enforced | Enforced | Enforced |
| Argument count and argument types match the callee | Enforced | Enforced | Enforced |
| The returned value's type matches the declared type | Enforced | Enforced | Enforced |
| A class implements every method of its interfaces | Enforced | Enforced | Enforced |
| An unknown command-line option is an error | Enforced | Enforced | Enforced |
| A condition is a `bool` or a number (`if n { }` with `int n` is `n != 0` from 0.16.0; up to 0.15.x an error); a `string`, an array or an object is an error | **Internal error** | Enforced | Enforced |
| Implicit **narrowing** is rejected (`long`→`int`, `int`→`byte`, `double`→`int`) | **Not enforced** | Enforced | Enforced |
| A `private` field is inaccessible from outside its class | **Not enforced** | Enforced | Enforced |
| A `private` method cannot be called from outside its class | **Not enforced** | Enforced | Not enforced |
| An `abstract` class cannot be instantiated | **Not enforced** | Enforced | Enforced |
| A `final` method cannot be overridden; a `final` class cannot be extended | **Not enforced** | Enforced | Enforced |
| `break` only inside a loop or `switch`; `continue` only inside a loop | **Not enforced** | Enforced | Enforced |
| A variable cannot be declared twice in one scope | **Not enforced** | Enforced | Enforced |
| `string + int` is a type error | **Not enforced** | Enforced | Enforced |
| A `const` local or parameter cannot be assigned, incremented or decremented | **Not enforced** | Enforced | Not enforced |
| A `const` field can be assigned only by a constructor of its class (from 0.16.0 also static, bare-name, `super.v`, `delete` and multi-assignment writes; see below) | **Not enforced** | Enforced | Not enforced |
| Two functions of one file cannot share an identical signature | **Not enforced** | Enforced | Not enforced |
| No statement may follow a `return` in the same block | **Internal error** | Enforced | Not enforced |

The released 0.14.6 is **less strict than the seed** on eight rules. 0.14.7
closes all of them and enforces five rules the seed never did.

### The rules in detail

**Narrowing needs a cast.** A number may be stored into a numeric type that can
hold every value of the source type, never a smaller one. Write the cast when
you mean to narrow:

```fly
long big = 5000000000
int n = big          // error from 0.14.7 — 0.14.6 stores 705032704
int m = (int)big     // explicit: accepted everywhere
```

A **literal** is exempt when its value fits the target, so ordinary
initializers need no cast:

```fly
byte b = 200         // fits
short s = -5         // fits
uint u = 3144134277  // fits
float f = 1.5        // a float literal may initialize a float
byte c = 300         // error: 300 does not fit a byte
```

Container sizes are `pointer`, which is wider than `int`:

```fly
int n = (int)list.size()
```

From 0.15.0 the same rule covers every **argument** of a call (`take(aLong)` for
an `int` parameter is an error), a **signed value into an unsigned type** needs
a cast at any width (`uint u = anInt`, `ulong n = anInt`, and `uint u = -1`),
and comparing a signed with an unsigned integer is an error unless the signed
type holds every unsigned value (see the Language Reference §3.1.4). Up to 0.14.x
an argument narrowed silently and a negative value became a huge unsigned one.

One conversion remains implicit on every compiler: any value may be assigned to
a `bool`.

**`const` protects the variable, not the object.** Assigning to a `const`
local or parameter, or applying `++`/`--` to it, is an error from the next
release. Writing a *field* through a `const` reference (`p.x = 1`) is allowed:
`const` does not make the object immutable. A field that is itself declared
`const` is the exception: it is assigned by a constructor of its class and is
read-only everywhere else. From 0.16.0 that rule covers every way of writing the
field. A `static const` field is set by its initializer alone: `K.A = 2`,
`K.A += 1`, `A++` inside the class and a write in a constructor are errors. An
instance `const` field is set once, by a constructor of the class that declares
it, on its own object (`this.v = …` or the bare `v = …`), and only when the
declaration has no initializer. Writing it on another object (`o.v = …`), from a
subclass constructor (`super.v = …`), over an initializer, or with `delete` is an
error. Up to 0.15.x only `obj.v = …` outside a constructor was rejected.
From 0.16.0 a multi-assignment follows the same rule for each receiver:
`a, k = two()` with `k` a `const` local, parameter or field is the same error,
and a constructor may still set its own unset `const` field this way. Up to
0.15.x the receivers of a multi-assignment were not checked.
From 0.18.0 (fly-lang/fly#401) a `const` local, parameter or field passed to a
parameter that is not `const` is the same error: the call passes the variable
itself, so the callee could change it. A note points at the parameter
(`parameter 'x' of 'bump' is not 'const': the call may write 'k'; declare it
'const' or pass a copy`). Up to 0.17.0 the call compiled and the callee changed
the `const`.

```fly
const int k = 1
k = 2                // error from 0.14.7 — 0.14.6 stores 2
```

**Field initializers are checked, from 0.16.0.** An initializer is checked like
the initializer of a declaration (`int f = "abc"` and `int f = aLong` are
errors). A `static` field's that is a constant — literals, enum entries,
`static const` fields and the operators and casts over them
(`static const int B = A * 2 + 1`) — is folded into the field's initial value,
and a constant that overflows its type or divides by zero is an error. Any
other one (`static int n = compute()`) runs before `main` (from 0.24.0; up to
0.23.0 on the first use of such a field of its class). Up to 0.15.x (the v0.15.2 seed included) an initializer was resolved
without these checks and never emitted: the field started at its zero value.

**`private` is per class.** A `private` field can be read and written, and a
`private` method called, only from the class that declares it.

**A top-level `private` is per file, from 0.16.0.** A `private` function or
type (class, struct, interface, enum) declared outside a class can be used
only in the file that declares it. A use from another file, of the same
namespace or of one that imports it, is an error (`'h' is private to
'parts.fly': a private function or type can be used only in the file that
declares it`). Two files of one namespace may each declare a `private`
function or type of the same name: they are two definitions, each used by its
own file, with distinct symbols in the compiled program. A `private` name that
matches a name the whole namespace sees is still a duplicate definition. Up to
0.15.x (the v0.15.2 seed included) a top-level `private` was parsed and not
checked: any file that saw the namespace could call the function or name the
type, and two same-named `private` functions in two files of a namespace
compiled to one symbol, so which body ran depended on the link order. The
symbol of a `private` function or type now carries its file: the base name, or,
for the source files of one namespace that share a base name (`a/p.fly` and
`b/p.fly`), the path that tells them apart. A library whose public generic code
uses a `private` function (the `header-private` warning) and the programs using
it must be compiled by the same release line.

**A declaration without a modifier is per namespace, from 0.16.0.** A function
or a type (class, struct, interface, enum) declared outside a class without a
modifier can be used only in its namespace; `public` is what opens it to the
others. A call or a type use from a file of another namespace is an error that
names the namespace (`'inner' is not public in namespace 'lib.util': a function
or type without a modifier can be used only in its namespace`), whether the
name is written through an import prefix, by its full path, or bare after
`import ns.name` or `import ns.*`. A namespace is its full name (`lib` and
`lib.util` are two), and the files with no `namespace` are one namespace like
any other. The check is on the written name: a value of such a type returned
by a `public` function can be used, with its `public` members, from any
namespace. Up to 0.15.x (the v0.15.2 seed included) the missing modifier was
not checked inside a build: every namespace could call the function or name
the type. Across packages nothing changes: a library header declares only what
is `public`.

**`protected` is per class hierarchy, from 0.16.0.** A `protected` field or
method (constructors included) is reachable from the class that declares it and
from every class derived from it, through any receiver; anywhere else it is an
error (`'v' is protected in 'Base': it can be accessed only from 'Base' and the
classes derived from it`). `protected` may be written only on the methods and
attributes of a class: on a function, a variable, a type or a member of an
interface, struct or suite it is an error. From 0.16.0 both `private` and
`protected` are also checked on **static** members (`A.count`, `A.make()`), on
`super.v`, and on `new` with a non-public constructor. Up to 0.15.x `protected`
was parsed and ignored (every access compiled), and a `private` static member
could be reached from outside its class.

**A suite is not subject to visibility, from 0.16.0.** Inside a `suite`
declaration none of the three checks above applies: a `private` or `protected`
member, a `private` function or type of another file and a function or type
without a modifier of another namespace are usable, in the namespace the suite
declares and in those its file imports. The freedom belongs to the suite
declaration: a function beside it in the same file and a `test {}` block are
ordinary code. A name that is private to two files of a namespace (same
parameter types, for a function) is an error inside a suite too (`'pick' is
private to 'one.fly' and to 'two.fly': inside a suite the name does not say
which file is meant`). Code with no `namespace` is outside a suite's reach:
the default namespace cannot be imported. Up to 0.15.x (the v0.15.2 seed
included) a suite reached all of this only because the checks were missing.

**`this` is only a receiver in a constructor, from 0.16.0.** In a constructor
and in an instance field initializer `this` may read or set a field and call a
method (`this.x`, `this.x = v`, `this.m()`); assigning it, passing it as an
argument, putting it in an array value or comparing it is an error (`'this' can
only be a receiver (this.x, this.m()) in a constructor or a field initializer`):
a constructor that fails releases its object, and a copy of `this` kept
elsewhere would point at released memory. Not covered: a method the constructor
calls can still store `this`. Up to 0.15.x (the v0.15.2 seed included) `this`
was an ordinary value there.

**The files of one namespace see each other without an import, from 0.16.0.**
A file declaring `namespace N` uses the classes, functions and enums of the
other files of `N` by their bare names; the compiler reads those files from
the project's sources because `N` is the file's own namespace. Up to 0.15.x
(the v0.15.2 seed included) they were read only when something imported `N`:
a file of `N` that used a sibling's class without `import N.C` failed with
`unknown type 'C'`. Code the seed compiles keeps its imports.

**`void` is only a return type, from 0.16.0.** `void` is written as the return
type of a function or a method and nowhere else: a variable, a parameter, a
field, an array element, a generic argument or one value of a multi-return
declared `void` is an error (`'void' is not the type of a value: it is written
only as the return type of a function or method`). Up to 0.15.x (the v0.15.2
seed included) `void x` and `void a` compiled with only an unused-variable
warning; the seed crashes on some of these forms instead of rejecting them.

**A `handle` does not return on every path, from 0.16.0.** A failure in the body
of a `handle` skips the rest of it, a final `return` included, so a function
whose body ends in a `handle` needs a `return` after it, or it is an error
(`'h' must return a value on every path`). Up to 0.15.x (the v0.15.2 seed
included) a `handle` whose body ended in `return` counted as returning, and on a
failure the function silently returned zero (fly-lang/fly#342).

**Expressions whose types do not fit are errors, from 0.16.0.** Up to 0.15.x
(the v0.15.2 seed included) each of these compiled, then printed garbage or
stopped at run time (fly-lang/fly#338):

| Program | From 0.16.0 |
|---|---|
| `?:` with two branches of no common type (`int x = c ? 1 : "two"`) | `the two branches of '?:' have no common type: 'int' and 'string'` |
| `==`, `!=` and the other comparisons on two structs (a compare of their addresses) | `two structs ('P') cannot be compared with this operator: compare their fields` |
| A signed and an unsigned integer of one width in arithmetic (`aUint + anInt`, an overflow at run time) | `a signed 'int' and an unsigned 'uint' cannot be mixed in arithmetic`, unless the signed side is a non-negative literal |
| `fail` with two codes or messages, or a `float`, `bool`, struct or array operand (an enum value is a code from 0.20.0) | `fail takes at most one …` / `a 'double' cannot be an operand of fail` |
| `fail` with a code that does not fit an `int` (`fail 3000000000` exited `0`) | `the code of a fail is an 'int': a 'long' needs a cast` |

`s += t` on a string, which 0.15.x refused, appends.

**A struct, an object, a `bool` and an enum value are no numbers, from 0.24.0.** Up to
0.23.0 each of these compiled and computed with an address or a wrong value, or stopped
the compiler in the LLVM verifier (fly-lang/fly#519):

| Program | From 0.24.0 |
|---|---|
| A struct or an object stored into a number, a `pointer` included (`long c = aTime`, `n += obj`, `long[] xs = {obj}`) | `cannot assign a value of type 'Time' to a variable of type 'long'` |
| A number stored into a class or a struct variable (`Node x = 5`, `Node x = aPointer`) | `cannot assign a value of type 'int' to a variable of type 'Node'` |
| An arithmetic, bitwise or logical operator on a struct, an object, an array or an enum value, and on a string but for `+` (`b - a`, `n && obj`, `Color.RED + 1`) | `this operator cannot be applied to operands of type 'Time' and 'Time'` |
| Arithmetic and shifts on a `bool` (`true + true` was `false`); `&`, `\|` and `^` of a `bool` with a number | `this operator cannot be applied to operands of type 'bool' and 'bool'`; two `bool` still go with `&`, `\|` and `^` |
| `-x`, `x++`, `x--` on what is no number, `!x` on what is neither a number nor a `bool` | `this operator cannot be applied to an operand of type 'Time'` |
| An object or a string compared with a value of another kind (`obj == 5`) | `this operator cannot be applied to operands of type 'Node' and 'int'` |

The same release closes the cases left (fly-lang/fly#526); up to 0.23.0 they stopped the
compiler, or compiled and wrote past the end of the variable:

| Program | From 0.24.0 |
|---|---|
| `null` stored into a number, a `bool`, an enum, a struct, a string or an array, also as an argument, a returned value or a default value | `cannot assign a value of type 'null' to a variable of type 'string'` |
| `null` next to any operator but a comparison with an object or a `pointer` (`i + null`, `s == null`, `null && t`) | `this operator cannot be applied to operands of type 'int' and 'null'` |
| `if null`, `case null`, `c ? 1 : null`, `(int)null` | the error of a value of the wrong type there, with `'null'` |
| `&`, `\|`, `^`, `<<`, `>>` on a `float` or a `double` | `this operator cannot be applied to operands of type 'double' and 'int'` |
| An enum compared with a number or another enum, or made from a number (`c == 1`, `Color c = n`) | `this operator cannot be applied to operands of type 'Color' and 'int'`, `cannot assign a value of type 'int' to a variable of type 'Color'` |
| A class without a method its interface or its abstract base asks for, when it has one of the same name (fly-lang/fly#527) | `class 'C' must implement inherited abstract method 'f(int)'` |

`p == null` on a `pointer` and `d++` on a `double` compile.

**Redeclaration versus shadowing.** Declaring a name twice in the same scope is
an error; declaring it again in a nested block shadows the outer variable and
is allowed.

**Overloads must differ in their parameters.** Two functions of the same file
with the same name and parameter types are rejected. The return type does not
distinguish overloads.

**Invalid programs are compile errors, not internal errors (from 0.16.0).**
These used to pass the checks and stop the compiler in the LLVM verifier
(`backend module verification failed`, with no position), the v0.15.2 seed
included; each is now an error at its place in the source, or correct code:

| Program | From 0.16.0 |
|---|---|
| A statement after `break`, `continue`, or a nested `{ }` block that ends in a jump | `unreachable code`, as after a `return` |
| An assignment, a compound assignment, `++` or `--` on something that is not a variable, a field or an array element (`3++`, `f() = 2`, `x + 1 = 2`, `E.A = E.A`) | `cannot assign to …`; `null = null` and `this = other`, accepted up to 0.15.x, too |
| `void main(const int x)` | `'main' takes no parameters` |
| `==`, `<` and the other comparisons on arrays | `this operator cannot be applied to operands of type 'array' and 'array'` |
| `%` on `float` or `double` | the remainder with the sign of the dividend (`7.5 % 2.0` is `1.5`) |
| `!n` on a number | a `bool`, `n == 0` |

**A call through a method table never guesses (from 0.16.0).** A call through
a class or interface reference reads the method from the receiver's method
table. If the compiler finds no entry for the method there, that is a defect of
the compiler, and it stops with `internal: method 'm' has no slot in the vtable
of 'C'` (or `no entry in the itable of 'I'`) instead of emitting the call. Up to
0.15.x (the v0.15.2 seed included) such a call used the first entry of the
table and ran another method without a word (fly-lang/fly#333 for interfaces,
fly-lang/fly#352 for classes).

**Declarations the Language Reference forbids are errors (from 0.16.0).** Up
to 0.15.x, the v0.15.2 seed included, each of these compiled; some then ran the
wrong method or read garbage. Each is now an error at the member, base or
modifier at fault (fly-lang/fly#340):

| Declaration | From 0.16.0 |
|---|---|
| An override, or a method implementing an interface method, with another return type | error, with a note at the method it overrides (up to 0.15.x the call through the interface read the wrong type; through a base class it ran the base's method) |
| Two fields with one name; two methods or two constructors with the same parameter types (also when only the return type differs); two parameters with one name; an enum constant twice | `… is already declared in '<type>'` / `… is declared twice`, with a note at the first (up to 0.15.x the last of three `int k()` won the call) |
| A struct extending a class or an interface; an interface extending a class; anything extending an enum, `int`, `string` or its own type parameter; a base listed twice | `'S': a struct extends only a struct, not the class 'A'` and the like (up to 0.15.x a struct extending a class read garbage) |
| A reserved word as the name of an enum or of a constant (`enum while { new }`) | `'while' is a reserved word and cannot be used as a name` |
| A field in an interface; an interface method with a body; an `abstract` method with a body; a method without a body in a class that is not abstract; a class `final` and `abstract` | error naming the rule |
| `class A<> {}`; `private private`, `public private`; an empty `enum E { }` | error at the `>`, at the second modifier, at the enum's name |

A method may declare several return types, as a function does (`int, int split(const int v)`,
`q, r = p.split(47)`): an instance or `static` method, an interface method, an
override, called on the class, through a base class or an interface, and from a
`-L` library, whose header lists every return type. Up to 0.15.x such a method
was a parse error (`expected an identifier here`) (fly-lang/fly#349).

### Known compiler defects

| Program | Result |
|---|---|
| A build of more than one source file (`fly --suite` over a tree, `--lib`, a module pulled in by an import) | **0.14.6:** a semantic error outside the first input file is reported with the name, line and column of the first file. Compile the single suite (`--suite=<Name>`) to get the right position. **Fixed in 0.14.7.** |
| A class or interface that is its own base, a struct that holds itself by value, or deep nesting (about 450 parentheses, or a chain of about 1,500 operators, on Windows) | **Up to 0.15.x** (the v0.15.2 seed included): `fatal error: stack overflow`. **Fixed in 0.16.0:** a compile error that shows the cycle, and documented limits of 256 levels of nesting and 4096 operators per expression ([Language Reference 8.8](@/docs/Fly-Language-Reference.md#8-8-limits-nesting-and-expression-length)). |
| A struct that reaches itself through an unsized array (`struct P { P[] more }`) | **Up to 0.15.x** (the v0.15.2 seed included): `fatal error: stack overflow`, with `--no-output` too. **Fixed in 0.16.0:** it compiles, and its members are released as deep as the data goes ([Language Reference 6.2](@/docs/Fly-Language-Reference.md#6-2-structure-declaration)) (fly-lang/fly#351). |
| An interface with two or more bases (`interface Widget : Resizable, Serializable`), called through it | **Up to 0.15.x** (the v0.15.2 seed included): only the first base counted, and a call to a method of another base ran a different method. **Fixed in 0.16.0:** the interface has the methods of every base ([Language Reference 6.3](@/docs/Fly-Language-Reference.md#6-3-interface-declaration)) (fly-lang/fly#333). |
| A class with two interfaces of the same name from two namespaces (`class C : a.I, b.I`), called through the second | **Up to 0.23.0**: an invalid memory access. **Fixed in 0.24.0** (fly-lang/fly#520). |
| Methods that differ only by the namespace or the type argument of a parameter (`f(List<int>)`, `f(List<string>)`) | **Up to 0.23.0**: both calls ran the last one. **Fixed in 0.24.0** (fly-lang/fly#520). |
| A generic interface with two type arguments in one class (`Sink<int>, Sink<string>`); a class whose method has the name but not the parameters the interface asks for | Accepted, and a call through the interface gives a meaningless value (open: fly-lang/fly#527). |
| A `fail` with nothing after it on its line | **Up to 0.23.0**: the next line was read as its code or its message. **Fixed in 0.24.0**: it is the whole statement (fly-lang/fly#521). |
| A static field holding a function, called through its class (`T.hello("Fly")`) | **Up to 0.23.0**: `no function or method named 'hello' matches this call`. **Fixed in 0.24.0**: the call goes through the field, as for an object's field; a static method of the same name answers first when the arguments fit it (fly-lang/fly#530). |
| A lambda parameter written without its type (`(s) { … }`) | Refused, as the Language Reference 3.6 says. **Up to 0.23.0** the error named something else (`expected a type`, `cannot find 's'`); **from 0.24.0** it is one error on the parameter, `the lambda parameter 's' has no type` (fly-lang/fly#530). |

### Warnings

From 0.15.0 the self-hosted compiler reports unused variables and imports,
shadowed names, integer-to-float conversions that may round, and a `switch` over
an enum that misses values (see the CLI reference; an error from 0.18.0); from 0.16.0 also a parameter
without `const` that the body never writes (`missing-const`). Up to 0.14.x it
emitted no language warning.

Two command-line options are accepted but have no effect yet: `--ftime-report`
and `--mthread-model`. In 0.14.6 they are ignored silently; from 0.14.7 the
driver prints a warning saying so, which `-w` suppresses. `--debug-symbols` was
the third until 0.14.8, which emits DWARF (line tables, parameters and locals; not yet the fields of a
class).

---

## Run-time behaviour

| Operation | Behaviour |
|---|---|
| Array index out of range | **Checked.** A failure with code 2989, which `handle` can intercept; uncaught, the program stops with `error 2989: index out of range at main.fly:4:5` (the message and position from 0.16; before, `error 2989` alone) and exit code 2989 (173 as a POSIX shell sees it). |
| A sized array declared with a negative size (`int[n] a` with `n < 0`) | **Fails from 0.16.0**, in every build and at every optimization level: code `2992`, `negative array size at main.fly:4:5`, before anything is allocated; a `handle` catches it. Up to 0.15.x: an invalid memory access, or an array of length -1 (fly-lang/fly#320). |
| A sized array whose bytes do not fit the address space, or that the system cannot allocate | **Stops** as out of memory, like any allocation (next row). In 0.16.0: `error 134: out of memory at main.fly:4:5`, exit code 134. Up to 0.15.x: an invalid memory access on the null buffer, and a byte count that overflowed (`long[n]`, `n` near 2^61) wrapped to a small buffer that indices up to the size reached past. |
| Any allocation the system cannot give: a string, an object (`new`), an array, a `fly.data` container growing, `fly.mem.alloc`/`realloc`, the runtime's own, the TLS backend's (`--tls`) | **Stops** with `fatal error: out of memory` on stderr and exit code 134, in every build; not a failure (a `handle` cannot catch it), no position, no end-of-`main` report (fly-lang/fly#359). An allocation never returns a null block. Up to 0.16.0: only a sized array checked; the others went on with a null block and the program ended later on an invalid memory access. The TLS backends from fly-lang/fly#363: up to 0.16.0 Schannel failed the connection when one of its first blocks was missing and wrote through the others, OpenSSL wrote through a null session handle. On Windows the message itself no longer allocates: with the heap exhausted it used to fail into itself until the stack ran out. |
| Access through a `pointer` that points nowhere (`fly.mem` reads and writes) | Not checked: `pointer` is the unchecked part of the language. **From 0.16** the program prints `fatal error: invalid memory access at address 0x…` before it ends; the exit code stays the system's (`0xC0000005` on Windows, 139 for SIGSEGV on Linux and macOS), and a debugger, a core file or a crash dump see the fault as before. Up to 0.15.x: no message. |
| Stack overflow (recursion without end) | Not checked. **From 0.16.0** the main thread reserves 8 MB of stack on every platform (up to 0.15.x 1 MB on Windows, fly-lang/fly#350). **From 0.16** the program prints `fatal error: stack overflow` before it ends, with the system's exit code (`0xC00000FD` on Windows, 139 on Linux and macOS). The main thread only: on Linux and macOS a fault within 64 MB below `main`'s frame is reported as a stack overflow, any other one as an invalid memory access. Up to 0.15.x: no message. |
| Local variable without initializer | Defined: it holds the zero value of its type. A struct then takes the initializers of its fields (from 0.16.0). |
| A field declared with an initializer (`int f = 6`, `static int count = 11`) | **From 0.16.0:** an instance field's initializer runs when the object is created, after the zeroing and before any constructor, inherited fields first, whether or not the constructor calls `super(...)`; a failing initializer fails the `new`. A static field starts at its constant initializer; an initializer that is not a constant **runs before `main` from 0.24.0** (fly-lang/fly#529), used or not: a failing one ends the program with its code, and a field read before its initializer ran is at zero. From 0.16.0 to 0.23.0 it ran on the first read or write of such a field of its class, with the others of the class; a failing one failed that access and ran again at the next, and one that reached a field of its class not yet initialized failed with code 2990 (`static initialization cycle`). Up to 0.15.x the initializer was ignored and the field started at its zero value. |
| Integer overflow of `+`, `-`, `*`, `++`, `--`, unary `-` (signed and unsigned) | **Checked from 0.15.0, in every build:** `error 134: integer overflow in '+' at main.fly:2:5`. Wrapping is explicit: `math.wrapAdd` and its siblings. Not checked: `pointer` arithmetic, shifts, bitwise operators, casts between integer types. Up to 0.14.x: wraps silently. |
| A shift count negative or not less than the width of the type (`1 << 32`, `1 << -1`) | **Fails from 0.16.0**, in every build and at every optimization level: code `2990`, `shift count out of range at main.fly:4:12`; a `handle` catches it. Up to 0.15.x: undefined (the masked count at `-O0`, the optimizer's choice above it). |
| A cast from `float`/`double` to an integer type the value does not fit, or of NaN (`(int)1.0e20`) | **Fails from 0.16.0**, in every build and at every optimization level: code `2991`, `conversion out of range at main.fly:4:12`; a `handle` catches it. A value in range rounds toward zero; an unsigned target takes `(-1, MAX + 1)`. Up to 0.15.x: undefined (the minimum `int` at `-O0`, 0 at `-O3`). |
| An overflow between constants, a division or remainder by the constant 0, a constant shift count out of range (`2147483647 + 1`, `x % 0`, `1 << 40`) | **Compile-time error from 0.16.0** (`integer overflow in '+': the result of these constants does not fit 'int'`, `division by zero in '%'`, `shift count 40 out of range for 'int'`). The operator's type is its operands': `long l = 2147483647 + 1` is the same error, `(long)2147483647 + 1` is `2147483648`. Up to 0.15.x (the v0.15.2 seed included) an overflow between constants wrapped silently (`65536 * 65536` was `0`), and the other two stopped only at run time. |
| Integer division or remainder by zero (`/`, `%`, `/=`, `%=`) | **Checked from 0.15.0, in every build:** the program stops with `error 134: division by zero at main.fly:2:5` and exit code 134. Up to 0.14.x: abnormal termination, with no message. |
| Signed minimum value divided by `-1` (`-2147483648 / -1`) | **Checked from 0.15.0:** `error 134: integer overflow: the minimum value divided by -1 at …`. `%` by `-1` is `0`. |
| Floating-point division by zero | IEEE 754: infinity or NaN, no trap. |
| A comparison with NaN | IEEE 754: `==` `<` `<=` `>` `>=` are `false`, `!=` is `true` (the opposite of `==`). Up to 0.15.x `NaN != NaN` was `false`. |
| `float` arithmetic | 32-bit IEEE 754 single precision. Up to 0.15.x every `float` was a 64-bit `double`. |
| A `bool` cast to a number (`(int)b`, `(double)b`) | `1` for `true`, `0` for `false`, in every numeric type; `false < true`. Up to 0.15.x `true` became `-1` and `true > false` was `false`. |
| `<` `<=` `>` `>=` between strings | **From 0.16.0** byte by byte, unsigned, a prefix first: the order of `str.compare`. Up to 0.15.x they compiled as `==`. |
| Method call or field access on a class or interface reference that is `null` or was never assigned | **A failure since 0.17.0** (fly-lang/fly#367), code 2993: `error 2993: null reference: calling 'size' on a null 'Box' at main.fly:16:5` (or `accessing field 'v' of …`); a `handle` catches it, and in a `nofail` function it stops at the function's edge. No check where the compiler knows the reference is not null (`this`, after `new`, after `if x == null { return }`, inside `if x != null`…), so such a function cannot fail through it. The check is an explicit compare; the message is put together when the failure happens (fly-lang/fly#318). **0.15.0 – 0.16.0:** the program stops with `error 134: null reference: …` and exit code 134, in every build. Up to 0.14.x: segmentation fault, with no message. |
| Use of an object after `delete x` through another reference | **From 0.16.0** a method call stops with `error 134: use of a deleted 'Box'` (exit 134), also through an interface; a field access is not checked, but reaches only an object of the same class: a freed slot is reused by the same class alone (fly-lang/fly#314). Up to 0.15.x: the call followed freed memory, and a field access could reach an object of any class that reused the slot. |
| Use of an object after `delete x` | **Checked from 0.15.0** through the same variable: `delete` sets it to `null`, so a later use stops on the null-reference trap. Another variable that still points at the object: see the row above. |
| A class instance created with a plain `new` that is never deleted | From 0.16.0 leaving the scope of its variable releases nothing (see the Language Reference §6.6), and **at the end of `main` the object is reported** on stderr (`warning: N objects not deleted (B B)` and one line per class) **and released** — its destructors run (up to 0.16.0 they did not, and a class without one ran its `free()`), an object before every object it holds (from 0.23.0 also in a collection, an array, a `struct` field or a lambda), objects that hold each other once each. What a static field refers to (and what is reached from it through fields) is released too and not reported. The exit code does not change; a run-time trap or a crash skips the report. In 0.15.x a local created with `new` that had not escaped was released at the end of its scope, and the rest leaked silently. There is no garbage collector. |
| A second `delete` of an object through another reference (`b = a`, `delete a`, `delete b`) | **Checked from 0.16.0:** `error 134: double delete of a 'Node' at main.fly:4:5`, exit code 134, as long as the freed slot has not been reused. Once a `new` of the same class has taken it, the old reference points at the new object and the second `delete` deletes that one, with no error (only an object of the same class can be reached: fly-lang/fly#314, fly-lang/fly#334). Up to 0.15.x: undefined (a double free). |
| A `delete` reaching the object being deleted from its own destructor (`a.next = a`, or a cycle, with `delete() { delete this.next }`) | **Checked from 0.16.0:** `error 134: double delete of a 'Node'` at the inner `delete`, exit code 134: the object is dying while its destructors run (fly-lang/fly#334). A recursive destructor over a long chain still overflows the stack (a few tens of thousands of nodes): the Language Reference shows the loop that deletes any length. |
| An object in a `fail` (`fail 1, "x", new Ctx()`) | **A compile error from 0.20.0** (fly-lang/fly#445): `a fail carries no object ('Ctx')`. No `handle` could read it. From 0.16.0 to 0.19.0 the handle deleted it; up to 0.15.x it was dropped and never released. |
| `fail 0`, `fail code` with `code` at `0`, an enum constant whose value is `0` | **A failure from 0.20.0** (fly-lang/fly#443): a constant `0` is a compile error (`the code of a fail cannot be 0`), a variable that holds `0` fails with the code `1`. Up to 0.19.0 nothing failed: the program went on and exited with `0`. |
| A program that fails with a code whose low 8 bits are zero (`fail 256`) on Linux and macOS | **Exits with `1` from 0.20.0** (fly-lang/fly#447); the report prints the real code. Up to 0.19.0 it exited with `0`. Windows keeps the whole code. |
| An unhandled failure | **Reported with its enum and its trace from 0.20.0** (fly-lang/fly#444, fly-lang/fly#446): `error AppError.BAD_PORT (1): empty port`, then one line per function it left (`  at parsePort (config.fly:5:9)`); `--no-error-trace` builds without the trace. Up to 0.19.0: `error 1: empty port`. |
| A destructor that fails | **An ordinary failure from 0.16.0**: after `delete` (the object still released, the variable `null`), in the release at the end of `main` (it sets the exit code when `main` ended cleanly). One that fails while another failure is in flight (the elements of a sized array that failed, the release at the end of a `main` that failed) does not replace it: the first stays the failure and the later one is **attached** to it — `main` prints it as `  also: error 43: free`, a `handle` consumes it with the first. Up to 0.15.x a `free()` that failed was not checked after `delete` (it surfaced at a later call or at the end of `main`), dropped in a cleanup or at the end of `main`, and at the end of a `new unique` scope it overwrote the failure in flight. |
| Locals of a `handle` block or a suite `case` (and of the blocks in them) left by a failure | **Strings and arrays released from 0.16.0**, as a `return` releases them, innermost scope first. Objects are never released by a failure: the program deletes them (fly-lang/fly#321). Up to 0.15.x: left behind (strings and arrays leaked). |
| `new unique`, `new shared`, `weak h` | **Compile errors from 0.16.0** that name the replacement (`new` and an explicit `delete`): `'new unique' was removed from the language: …`. From 0.15.0 to 0.15.x: one owner released at the end of its scope, reference-counted holders, weak references; the v0.15.2 seed still accepts `new unique` and `new shared`. |
| A destructor `delete()` | **From 0.16.0**: run by `delete` only, on the dynamic class, then the base classes' destructors up the hierarchy; one that fails is a failure of the `delete` (the bases still run, the object is freed, later failures attached). Not run by a `new` that fails; run by the release at the end of `main` (up to 0.16.0 it was not). Two destructors, a modifier, parameters, a return type, or a destructor in a struct, an interface or an enum are compile errors. `free` is an ordinary method name: up to 0.16.0 `delete` called `free()` for a class with no destructor in its hierarchy; now such a class gets the warning `free-not-destructor`. |
| The fields of an object deleted, or of a `new` that failed | **Not released from 0.16.0**: `delete` runs the class's destructor, which deletes them, and a constructor that fails after it set one deletes it itself. Up to 0.15.x the fields filled with `new unique`, `new shared` or `weak` were released with the object. |
| A `fail` (or an index out of range) written directly in a suite `case` | **Ends the case from 0.16.0**, like a failing call: reported on the case's own line, the next case runs. Up to 0.15.x (and in the v0.15.2 seed): it returned from the test method, reported as `body ... FAIL(...)`, and the method's later cases were skipped. |
| A failure that reaches the edge of a `nofail` function (an index out of range, a failure a call brings back) | **Stops since 0.17.0** (fly-lang/fly#317): the failure is printed (`error 2989: index out of range at main.fly:2:5`), then `error 134: a failure cannot leave the nofail function 'at'`, exit code 134; it never reaches the caller, which does not check for one. A `fail` written in a `nofail` function outside every `handle` is a compile error. Up to 0.16.0 there was no `nofail`. |
| Two files with no `namespace` declaring a class, a function or an enum of the same name | **An error from 0.16.0**: the files without a `namespace` are one namespace, the default one, with the rules of every namespace. They are read together (a file with no namespace brings in the others under the source directories), they see each other's declarations without an `import`, and a function (same name and parameter types) or a type defined in two of them is reported on the second with a note at the first: `'one' is already defined in the default namespace …`. A `private` function or type belongs to its file, so two files may each have one of the same name. Up to 0.15.x (and in the v0.15.2 seed) each such file was a namespace of its own and only the entry was read; compiled together (`--lib`, `--suite` over a tree), two files declaring the same name shared their symbols: the two classes one initializer and one release helper (an object released as the other class, or a crash), the two enums one name table, and of two functions in files with the same base name (`a/p.fly`, `b/p.fly`) the second was renamed without a word. |
| A program with a `main` whose namespace also holds a `suite` (`main.fly` and `test/XSuite.fly`, both in one namespace or both without one) | **Runs its `main` from 0.16.0.** A plain build reads every file of the namespace, the suite's too; up to 0.15.x a suite among the compiled files replaced the entry, and the program ran the tests instead of `main`. Outside test mode a suite is the entry only when the build has no `main`. |
| A multi-return function called in its full form (`divmod(17, 5, q, r)`) from a file with a `namespace` | **Resolves from 0.16.0.** Up to 0.15.x the call was refused (`no function or method named 'divmod' matches this call`) when the function was in a named namespace: it was listed twice, by its file and by its namespace, and taken for two candidates. It resolved only in a file with no namespace. |
| Two source files with the same base name in different directories, each with its `namespace` (`a/p.fly`, `b/p.fly`), or a file in a subdirectory named like the entry file | **Both read from 0.16.0**: a source file is identified by its path. Up to 0.15.x (and in the v0.15.2 seed) the files already read were listed by base name and the second was skipped without a message: what it declared was missing (`unknown type 'P'`, `cannot find 'b' in this scope`). |
| Two source files of one namespace (or both with none) with the same base name in different directories (`a/p.fly`, `b/p.fly`), each declaring a `private` function, class or enum of the same name | **Two definitions from 0.16.0**, each used by its own file: a `private` belongs to its file whatever the file is called. The symbols of such files carry the part of the path that tells the files apart (`a/p`, `b/p`), every other file keeps its base name, and the names do not depend on where the source directory is. Up to 0.15.x (and in the v0.15.2 seed) a top-level `private` was not kept to its file, and same-named ones compiled to one symbol. |
| Two namespaces that read the same with `_` for `.` (`a.b_c` and `a_b.c`), or that end with the same segment (`x.z` and `y.z`), each declaring a function or a class of the same name | **Two definitions from 0.16.0**: a symbol carries the namespace as written, with its dots (`_F5a.b_c1f…`, `vtable.x.z.P`), and a file tag starts after an empty segment (`app..f_p`), which no namespace has. Up to 0.15.x (and in the v0.15.2 seed) the segments were joined with `_` and a class symbol carried the last segment only: the second function was reported as `already defined`, `namespace app._f_p` spelled the `private` symbols of `p.fly` in `namespace app`, and two libraries declaring `x.z.P` and `y.z.P` failed to link (`duplicate symbol: vtable.z.P`). Every symbol of a namespace with more than one segment changed. |
| A library declaring two overloads that differ by which type of one short name a parameter has (`h(left.P)` and `h(right.P)`, `k(Box<int>)` and `k(Box<string>)`, `f(A, int)` and `f(A_i)`), called from a program through the header; a generic specialization next to a class written like its old name (`Box<int>` and `class Box_int`) | **Each call reaches its own function, and the two classes are two, from 0.16.0**: in a symbol a parameter of class, struct or enum type is its full name with the length in front (`_C12probe.left.P`), and a specialization is spelled as it is written (`Box<int>`, `Pair<int,probe.left.P>`), which no class name can be. Up to 0.15.x (and in the v0.15.2 seed) the parameter was the short name alone (`_CP`, `_CBox`) and the two overloads were one symbol: inside one program the second was renamed by a counter and the calls worked, across a library the program failed to link (`undefined symbol: …h_CP_i.8`) as soon as the library held another such pair. A specialization was `Box_int`: next to a class of that name the two shared one initializer and one release helper (`new Box_int()` ran the field initializers of `Box<int>`), and an argument of class type added a number that changed with the path the source directory was given as. Every symbol with a class, struct or enum parameter changed, and every symbol of a specialization: a library built by 0.15.x does not link into a 0.16.0 program. |
| A program using, through `-L`, a library class with `private`, `protected`, `static`, `const`, `final` or `abstract` members | **The rules of the source from 0.16.0**: the header writes each field and each `public` or `protected` method with its modifiers, and a class with `abstract` or `final`. A `private` field is refused (`'secret' is private to 'Box'`), a `protected` member is open only to a class derived from it, a static field is the library's one variable, reached through the class. Up to 0.15.x (and in the v0.15.2 seed) the header wrote a field with no modifier, no `protected` method, and neither `static` nor `final`: the program read and wrote `private` fields, a subclass could not call a `protected` method, a static field could not be reached (`cannot find … in this scope`), and `const`, `final` and `abstract` were not applied. |
| A `static` field of a generic class (`class Tally<T> { static int made = 0 }`), used by several instantiations, in one program or across a static or dynamic library | **One variable for the generic class since 0.17.0** (fly-lang/fly#366): every instantiation reads and writes `Tally.made`, defined where the generic class is; an initializer that is not a constant runs once, in the library that defines the class; a field whose type names a type parameter (`static T last`) is an error. Up to 0.16.0 a program that instantiated the generic class of a library did not link (`duplicate symbol`, or `undefined symbol: staticinit…` with a dynamic library), an initializer that is not a constant did not link even in one program, and `static T last` was accepted, every instantiation writing its own type into the one variable. |
| A program calling, through `-L`, a `public` method of a library class that also declares `private`, `protected` or no-modifier methods or constructors — and a class the program derives from it | **The method the source reaches from 0.16.0**: the method table holds the methods that are not `private` (no constructor, no `private` method: both are called directly), and the header lists exactly those, in declaration order, so both sides number the slots alike. A method or constructor without a modifier is in the header and is called as from source. Up to 0.15.x (and in the v0.15.2 seed) every method and constructor took a slot and the header listed only the `public` ones: a call through the header ran another method with no diagnostic (`v.get()` ran `half()`), a class derived in the program crashed, and a method without a modifier was `no function or method named … matches this call`. |
| `new` on a library class whose constructors are all `private`, through `-L` | **An error from 0.16.0**, the one of the source (`'Only' is private to 'Only'`): the header says `private Only()`. Up to 0.15.x (and in the v0.15.2 seed) the header declared no constructor, the reader gave the class the default one, and the program compiled. |
| A call that leaves out an argument with a default value, to a function, a method or a constructor of a library used through `-L` | **Works from 0.21.0** (fly-lang/fly#486): the header writes the value (`const int factor = 10`). Up to 0.20.0 the header had only type and name, and the call was `no function or method named 'scale' matches this call`. A header written by 0.20.0 is still read: its parameters are mandatory. |
| A default value that is not a constant (a call, `new`, another parameter, a variable), or one of the wrong type | **An error at the declaration from 0.21.0** (fly-lang/fly#486): `'b': its default value is not a constant (…)`, or the error of an assignment. Up to 0.20.0 any expression was accepted and read only by the calls that left the argument out: `const int b = "x"` compiled, and `const int b = a * 2` stopped in the LLVM verifier. |
| A parameter without a default value after one with it (`int f(const int a = 1, const int b)`) | **An error from 0.21.0** (fly-lang/fly#486): `'b': a parameter after one with a default value ('a') needs a default value too`. Up to 0.20.0 it was accepted, and the value could never be used. |
| `new A()`, or a sized array `A[2] xs`, when every constructor of `A` wants an argument | **An error from 0.21.0** (fly-lang/fly#486): `no function or method named 'A' matches this call`; for the array, `'A' has no constructor taking no arguments`. Up to 0.20.0 both compiled and ran no constructor; with a class of a library `new A()` stopped at the linker (`undefined symbol`). |
| A library whose `public` class has a field of a type that is not `public` (a class, a struct or an enum without a modifier, or `private`), or names one in a signature or as a base, used through `-L` | **Usable from 0.16.0**: the header declares each such type, and the ones it names in turn, with its own modifier; the program reads the header, finds every field where the library put it, and uses a value of the type with its `public` members. Writing the type's name is the error of the source build (`'Helper' is not public in namespace 'lib.shapes'`, `'Size' is private to 'shapes.fly'`). A type nothing in a header names is not declared. Up to 0.15.x (and in the v0.15.2 seed) the header named the type without declaring it and could not be read: `unknown type 'Helper'`. |
| An override, or a method implementing an interface method, whose parameter is `const` where the overridden one is not, or the other way round | **An error from 0.16.0**: `parameter 'b' differs in 'const' from the method it overrides of 'Sink'`, with a note at that method. `const` decides how an argument is passed, and a call through the base is built from the base's method. Up to 0.15.x (and in the v0.15.2 seed) it compiled: the override read its arguments one indirection off, and the program lost the writes through them or ended with `invalid memory access`. |
| A `private` method with the name and parameters of a method its class inherits (from a base class or an interface) | **An error from 0.16.0**: `private method 'run' cannot override 'run' of 'Base'`. A `private` method is called directly and never overridden; a subclass may declare one with the signature of a `private` method of its base, and each class calls its own. Up to 0.15.x (and in the v0.15.2 seed) a `private` method overrode and was overridden like any other. |
| A library (`--lib`) built from two source files with the same base name in different directories | **Two headers from 0.16.0**: the files that share a base name put their namespace in the header's name (`a.p.fly.h`, `b.p.fly.h`); with the same namespace, or none, they add the directory that tells them apart (`probe.x.p.fly.h`, `probe.y.p.fly.h`, from 0.18.0; up to 0.17.x the build stopped with an error that named both files). From 0.18.0 the names are compared without case: `x/Util.fly` and `y/util.fly` give two headers; up to 0.17.x, on Windows and macOS, the second replaced the first (exit 0, the declarations of one file missing). Up to 0.15.x (and in the v0.15.2 seed) both wrote `p.fly.h` and the first header was lost without a message. |
| Two functions with the same name and parameter types, or two types (class, struct, interface, enum) with the same name, in one namespace | **An error from 0.16.0**, in one file or across files, with a note at the first definition. Up to 0.15.x (and in the v0.15.2 seed) only two functions in one file were reported: across files the program compiled and the link order chose the body, and a type defined twice was accepted. |
| Two functions whose parameters are classes or enums with the same short name from two namespaces (`h(probe.left.P)`, `h(probe.right.P)`), or specializations over them (`Box<probe.left.P>`, `Box<probe.right.P>`) | **Two overloads from 0.16.0**: a class or an enum type is identified by its namespace and its name, a specialization by its type arguments, and each call picks its own. Up to 0.15.x (and in the v0.15.2 seed) types were compared by their short name: the second function was reported as already defined. |
| A class value assigned where an unrelated class, or a subclass of its own, is expected (`Dog d = new Cat()`), or an enum value where another enum is | **An error from 0.16.0**, in a declaration, an assignment, a `return`, a field initializer and a struct literal: a class value goes where its class, a base or an interface of it is expected. Up to 0.15.x (and in the v0.15.2 seed) only the kind (class, number, string, enum) was checked, and the program read the object as the wrong class. |
| A type written with the prefix of an imported namespace of more than one segment (`left.P` after `import probe.left`), a dotted `new` (`new left.P()`, `new probe.left.P()`), and a dotted type with an unknown prefix (`zzz.P`) | **Resolved from 0.16.0**: the prefix expands through the imports, as for a call; an unknown prefix is an unknown type. Up to 0.15.x (and in the v0.15.2 seed) the first two were errors (`unknown type`, a parse error) and `zzz.P` silently meant any `P` in scope. |
| A local array whose element type is a dotted name (`probe.left.P[2] all`, `left.P[] some = {}`), and an enum value or a static member written with a namespace prefix (`probe.left.Mode.ON`, `left.Mode.ON`, `left.P.count`) | **Resolved from 0.16.0**: the array is a declaration (the name after the brackets tells it from an index into a member), and the prefix reaches the values of a type as it reaches the type. Up to 0.15.x (and in the v0.15.2 seed) the declaration was read as an expression or did not parse, and the value was an error (`'probe' is a namespace, not a value`): the enum or the class had to be imported by name. |
| A namespace prefix that names a namespace of the program in full and, through an import, another one (`util.twice(2)` with `import probe.util` and a namespace `util.extra`) | **An error from 0.16.0** (`'util' is a namespace and also the import of 'probe.util'`), in a call, a type, a `new` and an enum value; the full name says which. Up to 0.15.x (and in the v0.15.2 seed) the namespace written in full won without a word: the call was `no function or method named 'twice'`, and a library written with the short prefix broke in a program that had a namespace of that name (fly-lang/fly#248). |
| On Windows, a file or directory whose path is longer than 260 characters (248 for a directory): `fly.os.fs` (`exists`, `stat`, `readStr`, `writeStr`, `dirRead`, `dirCreate`, `rename`, `del`…), and a source file of a build lying that deep | **Reached from 0.16.0**: the runtime calls the wide Win32 functions and gives a path that is long once made absolute the `\\?\` prefix, whatever the machine's long-path setting; shorter paths go as they are written, and a name is UTF-8 (fly-lang/fly#345, below). Up to 0.15.x (and in the v0.15.2 seed) the ANSI functions were called, which stop at `MAX_PATH`: the file looked absent, `fs` reported nothing, and a build went on without the source file — failing later for another reason (`cannot find 'a' in this scope`), or succeeding without it when nothing referred to it. Still bound by the system: the current directory (`env.cwdSet`) and the executable a process is started from. |
| On Windows, starting a process (`proc.run`, `proc.capture`) whose command line — the executable and every argument — is longer than 8192 bytes | **Started from 0.16.0**, up to what Windows takes: 32767 characters (UTF-16 units, the end of the line included). A longer one is a failed start: no child, `execCapture` leaves the output file alone, and the call fails with `ProcError.NOT_STARTED` (from 0.21.0; it returned `-1` up to 0.20.0). Up to 0.15.x (and in the v0.15.2 seed) the line was assembled in 8192 bytes with no check, and a longer one wrote past them: the program stopped with a heap corruption or an invalid memory access and printed nothing — the compiler too, which starts the linker this way. |
| On Windows, text that crosses the system: an argument of `proc.run` with a space, a tab, a quote or a backslash; the arguments a program reads (`env.argsGet`); a path, the current directory, the executable's path, an environment variable or a directory entry with letters outside ASCII | **As written from 0.16.0**: every argument of a child is quoted with the rules of the Microsoft C runtime and the line goes to the system in UTF-16; a program splits its own command line with the same rules; every text is converted between UTF-8 and UTF-16, never through the ANSI code page. Up to 0.15.x (and in the v0.15.2 seed) only the executable was quoted: `-o "out dir/app"` reached the linker as two arguments, and a project in `C:\Users\First Last` or a toolchain under `C:\Program Files` could not link. A quote counted only at the start of an argument (`--x="a b"` and `\"` were not read back), and the text went through the ANSI code page: a name like `sörc` or `José` was written as another one, a letter outside the code page as `?`. |
| A source directory the compiler cannot list, or an entry of one it cannot reach (a permission, a path past the system's limits), other than a hidden directory | **An error from 0.16.0**: `error: cannot read directory '<path>'` or `error: cannot read '<path>'`, for `fly`, `fly build`, `fly test` and the header directories (`-L`); `fly fmt` prints `fmt: cannot read '<path>'` and exits with 2. Up to 0.15.x (and in the v0.15.2 seed) the walk skipped it without a message. |
| Order of the entries `fs.dirRead` returns, and with it the order in which `fly --suite` and `fly test` run the suites of a directory | **Sorted by name from 0.16.0** (byte by byte), the same on every machine. Up to 0.15.x (and in the v0.15.2 seed) the order was the operating system's: two suites of one directory could run, and print, in either order. |
| `fly test` with two suite files of one name in two directories (`x/FooSuite.fly`, `y/FooSuite.fly`) | **Two executables from 0.16.0**: a suite is named by the path of its file below the project (`.fly/test/x/FooSuite`, fingerprint `.fly/test/.state/x/FooSuite.fp`, result line `PASS  x/FooSuite`). Up to 0.15.x a suite was named by its file name alone: the two shared `target/test/FooSuite` and one fingerprint file, so both were compiled again at every run and the executable left was the last one built. |
| What `fly test` compiles into a suite's executable (`TopSuite.fly` next to the manifest, `x/FooSuite.fly` and `y/FooSuite.fly` below) | **The suite alone from 0.16.0**: each suite file is the only entry of its build (`fly --test --entry <suite file>`), its imports are looked for in the whole project, no other suite's file is read, and a suite file with no `namespace` does not bring in the other files with no namespace. Up to 0.15.x a suite was compiled with its own directory as the source directory and no entry named, so every suite file in that directory and below was compiled in: `t/ASuite` also ran `t/BSuite` and `t/sub/CSuite`, a suite could not import a namespace declared beside its directory (`tests/` → `src/`), and `TopSuite` stopped with `a type named 'FooSuite' is already defined`. `--entry` with `--test`/`--suite` was an error (`cannot specify --entry with --test/--suite`). |
| `fly` with `--out-dir` and no `-o`, when the entry file lies in a subdirectory of the sources (`fly --src-dir . --out-dir out --suite` over `test/OneSuite.fly` and `test/TwoSuite.fly`; `fly --src-dir proj --out-dir out` over `proj/main.fly`) | **Builds from 0.16.0**: under `--out-dir` a default name is a name alone — the entry file's stem (`out/main`), or the source directory's name when several suites share the executable, `.` being the directory it is (`out/myproj`). Up to 0.15.x the name kept the entry's path (`out/./test/OneSuite.o`, `out/proj/main.o`), which does not exist below the output directory, and the build stopped with `error: object emission failed`, naming no path; the message now ends with `cannot write '<path>'`. |
| The `path` of a positional Manifest target (`new Target("a", "src/a.fly", "")`) | **The file built from 0.16.0**: for an executable it is the entry (as `--entry`), its directory the source directory; it must name a `.fly` file that exists inside the project, otherwise `error: target 'a': path '…' does not exist` (`no path`, `is outside the project`). Up to 0.15.x only its directory counted: a missing file built the directory's program, two programs in one directory stopped with `multiple main() functions`, and an empty path built the directory above the project. |
| `fly --entry <file>` when another file under the source directories declares a top-level `main()` | **Left out from 0.16.0**: the named file holds the program's only `main()`, so a second program needs no `namespace` of its own next to the first. |
| `fly test` over a `*Suite.fly` file that declares no `suite` | **Left out from 0.16.0**, with `skip  <path> (no suite)`. Up to 0.15.x it was built as a program, run, and reported `PASS` when it exited with 0. |
| `fly init` where `src/main.fly` exists, or with a `--name`/`--version` the manifest does not accept | **Refused from 0.16.0**, exit 3, nothing written. Up to 0.15.x it replaced `src/main.fly` with the template, and wrote a manifest no command could read. |
| `fly fmt` over a path that does not exist or is not a `.fly` file; a directory below whose name starts with a dot; the comment after the `}` of a block that spans lines; a `switch` | **From 0.16.0**: an error with exit 2; not entered; left in place; laid out, one label per line and its statements below it. Up to 0.15.x: `0 file(s) reformatted` and exit 0; formatted (`.fly/` included); moved to the line of the `{`; left on one line or half expanded. A parse error now names its file. |
| A struct written into an array: as an element of an array literal (`Cell[] cells = {c}`), by assignment to an element (`cells[0] = c`), or read as the item of a `for … in` | **Copied from 0.16.0**: the fields go into the element, as an assignment between two struct variables copies them, and the item of the loop is a copy of the element. Up to 0.15.x (and in the v0.15.2 seed) the element kept the address of the value instead of its fields and read back as something else, and a `for … in` over an array of structs could crash; neither was reported. |
| `for x in c` over an object | **The class must be or implement `Iterable<T>` (fly.data) from 0.18.0** (fly-lang/fly#394): the loop takes `c.iterator()`, calls `hasNext()`/`next()`, and deletes the iterator by every way out of the loop. Up to 0.17.0 the loop walked any class with a `pointer size()` and a `get(pointer)` method, by index (`List` among them); such a class is now `for-in requires an array or a class that implements 'Iterable<T>' (fly.data)`, and `Map`, `Set`, `Tree` could not be walked at all. |
| `for i in a..b` | **A range from 0.18.0** (fly-lang/fly#396): every integer from `a` to `b`, `b` included, the bounds evaluated once, nothing when `a > b`, no overflow when `b` is the largest value of its type; written only after `for x in`. Up to 0.17.0 `0..3` was `invalid number literal '0..3'` and `a..b` a parse error. |
| Assigning the variable of a `for … in` (`x = 10`, `x += 1`, `x++`, a multi-assignment receiver, an argument for a parameter that is not `const`) | **An error from 0.18.0** (fly-lang/fly#397): `cannot assign to 'x': it is the variable of a 'for … in'`; a field or an element written through it, and `delete x`, stay allowed. Up to 0.17.0 it compiled and changed a copy: neither the array nor the list saw it. |
| A struct with a string or array member returned by a method (`Pair q = box.get()`), stored in a `fly.data` container (`List<S>`, `Map<K, S>`, …), or bound from a brace literal (`S s = {a = "x", xs = {1}}`) | **Owned from 0.16.0**: the method result is the caller's own copy, a container stores, hands out and releases its own copy member by member, and a literal hands its strings and arrays to the variable. Up to 0.15.x a method returning a struct could free stack garbage (heap corruption), a container kept the address of the caller's variable (later changes showed through, `delete` of the container corrupted the heap), and a literal's strings and arrays were copied and left behind (a leak per declaration). |
| A multiple assignment whose arguments name its receivers (`p, q = swap(p, q)` with `P, P swap(const P a, const P b)`) | **The receivers take the results after the call from 0.16.0**: `p, q = swap(p, q)` swaps. Up to 0.15.x the first result was written into `p` while `swap` still read `a` through it, and both receivers got `q`'s value. |
| A sized array field (`struct W { int[2] a }`, a class field `Cell[3] cells`) | **Built when the object or struct is created from 0.16.0**, as a sized local is, with the field initializers. Up to 0.15.x (and in the v0.15.2 seed) the size was ignored: the field was an empty array and every subscript failed with `index out of range`. |
| A sized array of more than one dimension (`int[2][3] g`, `Cell[2][2] grid`) | **Built whole from 0.16.0**: 2 rows of 3, the dimensions in the order of the subscripts, every row built as a sized array of one dimension is; an element that fails to build releases the rows already built. Up to 0.15.x (and in the v0.15.2 seed) only the outer array was built and its sizes were read in the opposite order: every subscript failed with `index out of range`. |
| Two generic functions with the same name in two namespaces (`one.a.pick<T>`, `two.b.pick<T>`), called with a namespace (`a.pick(1)`, `b.pick(1)`) | **Each call reaches its own from 0.16.0**: a generic function is found like any other function, in the caller's scope for a bare name and in the named namespace for a qualified one; a generic the named namespace does not have is `no function or method named … matches this call`. Up to 0.15.x (and in the v0.15.2 seed) generic functions were found by name alone: both calls ran the same one, and a call could reach a generic of a namespace it did not name; neither was reported. |
| A call to a generic function whose other arguments do not fit the type its first argument gives `T` (`pick(1, "hello")` for `T pick<T>(const T a, const T b)`), passes a wrong type to a parameter that is not `T`, gives too many or too few arguments, or binds `T` through an array parameter (`T last<T>(const T[] xs)` called with an `int[]`) | **Checked like any call from 0.16.0**: `T` is bound by the first argument that gives it, through `T` or `T[]`, then the count and every argument are checked against the specialized parameters; a mismatch is `no function or method named … matches this call`. Up to 0.15.x (and in the v0.15.2 seed) only the arguments that bound `T` were looked at: `pick(1, "hello")` compiled and read the string as an int, `pick("a", 42)` crashed at run time, a wrong argument count stopped the compiler in the backend, and `T[]` did not bind `T` (`cannot instantiate generic`). |
| A generic instantiated with a type that does not satisfy a constraint of its type parameter (`maxOf<T : Comparable<T>>` called with an object whose class does not implement `Comparable`, `Pen<T : Animal>` named with a class that is not an `Animal`) | **Refused where the instance is named from 0.18.0** (fly-lang/fly#382): `'Socket' does not implement 'Comparable<Socket>'`, `'Socket' is not 'Animal' or a subclass of it`; numbers, `bool`, `pointer`, `string`, enums and structs of them satisfy `fly.data`'s `Equatable`, `Comparable` and `Hashable` on their own ([Language Reference 6.7.5](@/docs/Fly-Language-Reference.md#6-7-5-constraints)). Up to 0.17.0 a constraint was read and dropped: the instance compiled, and a call through the constraint in a generic function did not (`no function or method named 'compare' matches this call`). |
| The body of a generic function or class doing on a `T` what its constraint does not declare: an operator (`a + b`, `a < b`, `a == null`), a conversion (`(int)a`), a method its constraint lacks, a static call through `T` (`T.create()`), a `T` stored where another type goes | **Refused where the template is written from 0.18.0** (fly-lang/fly#383), used or not: `no operator applies to the type parameter 'T'`, `cannot convert 'T' to 'int'`, `no function or method named 'run' matches this call`, `no static method is called through the type parameter 'T'` ([Language Reference 6.7.6](@/docs/Fly-Language-Reference.md#6-7-6-a-template-s-body)). Up to 0.17.0 a generic class's body was checked only in its instances, and a generic function's body could use a `T` as any type. |
| A comparison between a `bool` and a number (`flag == 1`, `a < b > c`) | **Refused from 0.18.0** (fly-lang/fly#384): `this operator cannot be applied to operands of type 'bool' and 'int'`. Up to 0.17.0 it reached the backend, which stopped with `backend module verification failed`. |
| A generic method declared in an interface, `abstract`, or overriding (or overridden by) another | **Refused from 0.18.0** (fly-lang/fly#385): a generic method is not virtual — `a generic method is not virtual, and an interface declares only virtual methods: give the interface the type parameter`, `a generic method is not virtual: it cannot be abstract`, `it is a generic method of 'A', and a generic method is not overridden` ([Language Reference 6.7.4](@/docs/Fly-Language-Reference.md#6-7-4-generic-methods)). Up to 0.17.0 a method could not declare type parameters at all. |
| A method that restricts its class's type parameter (`T max<T : Comparable<T>>()`), called on an instance whose argument does not satisfy it; called from a method of the class that does not restrict `T`; written without a constraint; declared in an interface, `abstract`, overriding or overridden | **Refused from 0.18.0** (fly-lang/fly#386): `'max' needs 'Socket' to implement 'Comparable<Socket>'`, `'max' needs 'T' to implement 'Comparable<T>'`, `'T' is a type parameter of its class: a method restates it only to add a constraint`, `a method that restricts its class's type parameter is not virtual, …`, `it is a method of 'Box' that restricts its class's type parameter, and such a method is not overridden` ([Language Reference 6.7.7](@/docs/Fly-Language-Reference.md#6-7-7-methods-that-restrict-the-class-s-type-parameter)). Up to 0.17.0 a method could not restate its class's type parameter. |
| A named function used as a value (`(int)(const int) f = square`, `twice(square, 3)`), and a call through a variable of a function type | **A value from 0.18.0** (fly-lang/fly#376): function types `(R…)(P…) nofail`, an overloaded or generic name chosen by the target type, a call through a value checked for a failure unless its type is `nofail`, 2993 for a value that holds no function ([Language Reference 3.5](@/docs/Fly-Language-Reference.md#3-5-function-types)). Up to 0.17.0 a function name was not a value: `'square' is a function, not a value`. |
| A lambda `(const int x) { return x + 1 }` given to a variable, a field, a parameter or a return value of a function type | **A value from 0.18.0** (fly-lang/fly#377): its return types and `nofail` from the target type, its parameters those of the type; the locals and parameters of the code around it are captured from 0.18.0 ([Language Reference 3.6](@/docs/Fly-Language-Reference.md#3-6-lambdas)). Up to 0.17.0 it did not parse. |
| A lambda that uses a local or a parameter of the code around it, or the object of its method | **A closure from 0.18.0** (fly-lang/fly#378): each variable it reads is copied into its reference-counted environment when it is created, read-only (`'k' is captured: it cannot be assigned`, also for `++`, a non-`const` parameter, a receiver, `delete`); the object only through `this.`, written (`'n' is a field of the object: inside a lambda write 'this.n'`); `super` is refused ([Language Reference 3.7](@/docs/Fly-Language-Reference.md#3-7-closures)). Up to 0.17.0 a lambda did not parse. |
| Passing a `const` local, parameter or field to a parameter that is not `const` (`bump(k)` with `void bump(int x)`) | **An error from 0.18.0** (fly-lang/fly#401): `cannot assign to 'k': it is declared 'const'` at the argument, with a note on the parameter (`parameter 'x' of 'bump' is not 'const': the call may write 'k'; declare it 'const' or pass a copy`). Passing it to a `const` parameter, a copy (`int c = k`, `bump(c)`) or an expression (`bump(k + 0)`) is allowed. Up to 0.17.0 the call compiled and `bump` changed `k`. |
| A single variable taking a call with several return values (`int q = divmod(17, 5)`, `q = divmod(17, 5)`), such a call as an argument, an operand or a returned value; `_` as a receiver of a multi-assignment (`q, _ = divmod(17, 5)`) | **From 0.18.0** (fly-lang/fly#391) the call is not a value: `'divmod' returns 2 values: receive them with a multi-assignment, and discard with '_' the ones not wanted (a, _ = divmod(…))`. `_` discards the value of its slot, in any position; it is not a variable (`'_' is not a variable: …`) and nothing can be named `_` (`'_' cannot be declared: …`). A call written as a statement of its own still drops every value. Up to 0.17.0 the call was its first value, the others were dropped without a message, and `_` was an ordinary name (`q, _ = …` was `cannot find '_' in this scope` unless a variable `_` was declared). |
| A method (a `static` one too) or a constructor declared in a struct | **A compile error from 0.18.0** (fly-lang/fly#399): `'hasNext': a struct declares only fields, not a method`, `'Pt': a struct declares only fields, not a constructor` ([Language Reference 6.2](@/docs/Fly-Language-Reference.md#6-2-structure-declaration)); a destructor in a struct is an error from 0.16.0. Up to 0.17.0 both compiled and ran, `this` included, and the constructor ran for `new Pt(3, 4)` but not for `Pt p`. |
| Two specializations of one generic class (`Box<int>`, `Box<string>`) | **Released each as itself from 0.16.0.** Up to 0.15.x (the v0.15.2 seed included) they shared the release helper of the first one built: the other was released with its fields, and with a field the release deleted the program could crash. |
| Order in which one scope releases its locals | **Last declared first from 0.16.0**, on every exit (strings and arrays; objects go at the program's `delete`). Up to 0.15.x: declaration order. |
| An object deleted through a base class or interface reference | Defined **from 0.16.0**: destroyed as the class it was created with — that class's destructor and then its bases' run. In 0.15.x only the fields of the reference's type were released: those of the subclass leaked, and a `free()` declared only by the subclass did not run. |
| An object created by a dynamic library (`--lib-dyn`) and deleted by the program that links it | **Works from 0.16.0**: both take the runtime from one shared library, `fly_runtime` (`.dll`, `.so`, `.dylib`), linked next to them; an object nobody deletes is in the report at the end of `main`. Up to 0.15.x each had its own copy of the runtime: on Windows the `delete` corrupted the heap (`0xC0000374`) and the library's objects were not reported; Linux worked because the loader bound both to one copy. |
| A number stored into a `bool` (`bool b = 4`, `return n` from a `bool` function, `(bool)4`) | **Becomes `n != 0` from 0.16.0** (`true` for `4`). Up to 0.15.x (the v0.15.2 seed included) it kept the lowest bit only: `4`, `256` and `(bool)4` were `false`, and a `string` or an object stored into a `bool` compiled. |
| A `string` | Shared by reference count: a store takes a reference to the same buffer, scope exit and reassignment give it back, the last one frees the buffer; a literal is never freed (its count is immortal). The same in a field, an array element and a struct member (from 0.16.0): the container gives its references back when it goes (`delete`, the array's last reference, the struct's scope). Up to 0.16.0 a store copied the bytes into a buffer of its own; up to 0.15.x only a local's was freed. |
| A `struct` | Stack storage, released at scope exit, with the strings and arrays of its members (from 0.16.0). A copy (assignment, element, field, literal) duplicates them member by member. Up to 0.15.x a copy shared them with its source and none was freed. |
| `delete` of an object with `string`, array or `struct` fields | **Releases them from 0.16.0**, after the destructor (the objects its fields refer to stay). Up to 0.15.x they were never released: 2,000,000 objects with one `string` field, created and deleted, reached 59 MB against 4 MB from 0.16.0. |

### Errors that are not handled

**From 0.15.1 a failure cannot be ignored.** When a called function fails, the
caller stops right after the call and returns too, and so on up the stack, until
a `handle` stops the error; an error that nobody handles ends the program from
`main`, which prints it and exits with its code.

```fly
int load() {
    fail 7, "bad"
    return 1
}

void main() {
    int v = load()            // load failed: main stops here
    io.printLn("continued")   // NOT printed
}                             // the process exits with code 7
```

```text
error 7: bad
```

To go on after a failure on purpose, put the call in `handle { }` and test
`error`. Inside a `handle` the rest of the block is skipped too, from the
failing call on.

Since 0.17.0 the check is made only after a call that can bring a failure back:
a call to a function that can never fail — none of its paths fails or calls one
that can — has none, and neither has a call to a function declared `nofail`
(Language Reference, [Functions that cannot fail](@/docs/Fly-Language-Reference.md#functions-that-cannot-fail-nofail);
fly-lang/fly#317). What a program does is the same.

Up to 0.15.0 the call returned, the caller continued with the next statement,
and the value it received was the zero value of the return type: the program
above printed `continued` before reporting `error 7: bad`.

The report names the failure that ended the program. From 0.16 a message built
by an expression (`fail 1, str.concat(what, ": x")`) is reported, and a `handle`
consumes the message along with the code; in 0.15.1 and 0.15.2 such a message was
lost (`error 1`); and up to 0.15.2 a message consumed by an earlier `handle`
reappeared in a later failure that had none of its own.

### `switch` and fall-through

From 0.15.0 a `case` body never continues into the next label: the switch ends
with the body. Several values share a body by being listed, `case 1, 2:`, and a
case with no statements is a compile-time error. Up to 0.14.x a body that did
not end in `break` continued into the next label, `default` included:

```fly
switch a {
    case 1: io.printLn("one")
    default: io.printLn("d")
}
// with a == 1: "one" from 0.15.0; "one" and then "d" up to 0.14.x
```

From 0.16.0 the subject and the labels are checked when the program is
compiled. The subject is an integer, a `bool` or an enum value; each label is a
constant of that type that fits it, and no value is a label twice. Each fault is
an error at the label (a repeated one with a note at the first):

| Program | From 0.16.0 | Up to 0.15.x (the v0.15.2 seed included) |
|---|---|---|
| `case 1:` twice, `case 3:` then `case 1, 3:`, `case E.A:` twice | `the case label 1 appears twice in this switch` | stopped in the LLVM verifier (`Duplicate integer as switch case`) |
| `case k:` with a variable `k` | `a case label must be a constant` | stopped in the LLVM verifier |
| `case L:` with a local `const int L = 4`, or `const int L = K.A * 2` over a `static const` | **A label from 0.18.0** (fly-lang/fly#392): a `const` local whose initializer is a constant is a constant, folded like a `static const`, and its labels are checked for range and repetition like literals; up to 0.17.0 `a case label must be a constant`. A `const` local with any other initializer (`const int L = compute()`) is still that error | stopped in the LLVM verifier |
| `switch s` with a `string` or `double` `s` | `a switch selects on an integer, 'bool' or enum value, not on a 'string'` | stopped in the LLVM verifier |
| `case 300:` over a `byte`, `case 4294967299:` over an `int`, `case -1:` over a `uint` | `the case label 300 does not fit 'byte', the type of the switch value` | the label was cut to the type: a `byte` 44 took `case 300:` |
| `case Color.RED:` over an `int`, `case 1:` over a `Color`, a constant of another enum | `a case label of type 'Color' in a switch over 'int'` | compiled, comparing the enum's number |

From 0.18.0 a switch over an enum with no `default` handles every constant of
the enum (fly-lang/fly#205):

| Program | From 0.18.0 | Up to 0.17.0 |
|---|---|---|
| a switch over `Color` with no `default` and no case for `BLUE` | `switch over 'Color' has no default and does not handle: BLUE` | a warning (`non-exhaustive-switch`); `BLUE` went through the switch doing nothing |
| a function whose only statement is a switch over `Color` handling every constant, each case returning | compiles | `must return a value on every path` |

### Operator precedence

Precedence differs from C in two places:

- Bitwise (`& | ^`) and shift (`<< >>`) operators bind **looser** than
  comparisons: `a & b == c` means `a & (b == c)`.
- `&&` and `||` share **one** level, with the bitwise and shift operators, and
  associate left to right.

From 0.15.0 both are **diagnosed**: two different operators of that level
without parentheses (`a || b && c`), or a comparison as the operand of a bitwise
or shift operator (`flags & mask == 0`), is a compile-time error. Up to 0.14.x
neither was, and the expression silently took the Fly reading.

### String literals

From 0.15.0 an ordinary string literal decodes escape sequences (`\n`, `\t`,
`\\`, `\xHH`, `\u{H…}`; an unknown one is a compile-time error), and `"""…"""`
is a raw literal that keeps backslashes and newlines as written (Language
Reference §2.3.4). Up to 0.14.x escapes were **not translated**: `"\n"` was the
two characters `\` and `n`.

From 0.18.0 an ordinary string literal **interpolates** `{expr}`
(fly-lang/fly#390): a string, an integer, a float or double, a bool or an enum
value is written in it as text. `\{` and `\}` are braces. **Refused at compile
time**: a `}` that closes nothing (`a '}' in a string literal closes nothing`),
a `{` not closed on its line, an empty `{}`, two expressions in one pair of
braces, and a value of any other type, a type parameter's included (`a value
of type 'Point' cannot be interpolated`). Up to 0.17.0 the braces of a literal
were text and `\{` an unknown escape.

From 0.20.0 a **format** may follow the expression, `"{n:08}"`
(fly-lang/fly#454). **Refused at compile time**: a text that is no format
(`':8q' is not a format`) and one that does not fit the value (`the format ':x'
does not fit a value of type 'string': only an integer is written in base 16 or
2`). Up to 0.19.0 the colon was an error.

### Number literals

A number literal is decimal digits with an optional fraction and exponent
(Language Reference §2.3.1); Fly has no hexadecimal, binary or suffixed
literals. From 0.16.0 a literal that is not one, or whose value its type cannot
hold, is a compile-time error naming it. Up to 0.15.x (the v0.15.2 seed
included) the compiler read only the digits it understood (fly-lang/fly#332):

| Literal | Up to 0.15.x | From 0.16.0 |
|---|---|---|
| `0x10`, `0b101`, `12abc`, `7L` | 10, 101, 12, 7 | `invalid number literal '0x10'` |
| `2.5.3`, `3.abc` (and `1..2` up to 0.17.0: from 0.18.0 it is a range out of place, `a range 'a..b' is written only after 'for x in'`) | 0.0 | `invalid number literal '2.5.3'` |
| `99999999999999999999999`, `18446744073709551616` | wrapped: 200376420520689663, 0 | `number literal '…' does not fit 'ulong'` |
| `1e400` | infinity | `number literal '1e400' does not fit 'double'` |

The standard library had three such literals: the SplitMix64 constants that
`math.randSeed` mixes the seed with were written in hexadecimal. From 0.16.0
they have their real values, so a given seed produces a different (the
intended) stream than in 0.15.x.

---

## The standard library

From 0.21.0 the library reports failure in one way (fly-lang/fly#211; see the
[API reference](@/docs/Fly-API.md#conventions-and-guarantees)):

| Case | What happens |
|---|---|
| An operation that does not succeed | it **fails**, with a constant of its module's error enum and a message: `FsError.NOT_FOUND`, `NetError.REFUSED`, `JsonError.BAD_NUMBER`… |
| A question "is it there?" | a `find` form answers `bool, V` and never fails: `str.find`, `Map.find`, `Tree.find`, `JsonValue.find`, `env.find`, `http.findHeader`, `http.findQueryParam` |
| An index out of range, in a string or a container | `RuntimeError.INDEX` (2989), as in an array |
| The end of the data | not a failure: a read returns `0` bytes or `""`, a line read returns `bool, string` |
| `print*`, `fly.log` | never fail |
| A line of `fly.log`, a trace line of `--trace-calls` included | **`[LEVEL] #N file.fly:LINE message` from 0.21.0** (fly-lang/fly#468): the thread that wrote it (`#0` the thread of `main`, then the threads in the order they were started) and the file and line of the call; no indentation; no place with `--no-error-trace`. Up to 0.20.0: `[LEVEL] message`, the trace lines indented by a call depth counted once for the whole program, wrong as soon as it had two threads. |

Up to 0.20.0 the library used five conventions: a sentinel result (`fd < 0`,
`0`, `""`, an empty buffer) in `fly.os.fs`, `fly.os.io`, `fly.net`,
`fly.net.tls` and `fly.os.env`; a `bool` result for the `fly.net` options, the
`fly.net.http` downloads and the `fly.targz` extraction; an `int errOut`
parameter in `fly.codec`, `fly.json` and `fly.targz`; the zero value of the
element type in the `fly.data` containers; `fail` in `fly.assert` and a few
checks. A result nobody tested went on as a value. The
[table of the changes](@/docs/Fly-API.md#from-0-20-to-0-21) lists every form
that changed, and marks those that still compile and now fail at run time.

Consequences worth keeping in mind:

- A failure nobody handles ends the program with its code, its enum constant,
  its message and its trace: a missing file, a refused connection or a text
  that is not a number can no longer go on as `""`, `-1` or `0`.
- `fs.read`, `fs.readStr` and `fs.readBytes` fail with `FsError.NOT_FOUND` for a
  missing file; an empty result means an empty file. Up to 0.20.0 the two looked
  the same.
- `List.get` with an index out of range fails with `RuntimeError.INDEX`,
  `Map.get` and `Tree.get` of a missing key with `DataError.NO_KEY`, and the
  `pop`/`peek`/`dequeue` methods on an empty container with `DataError.EMPTY`.
  Up to 0.20.0 they returned `0`, `""` or `null`. Use `size()`, `isEmpty()`,
  `has()` or `find()` when the element may be missing.
- A few functions still answer with a value that means "none", because the
  answer is not a failure: the host descriptions of `fly.os.env` (`""`).
- `fly.data.Tree` is an AVL tree from 0.16.0: O(log n) whatever order the keys
  arrive in. Up to 0.15.x it did not balance itself, and keys inserted in sorted
  order made every operation linear.
- `Map` and `Set` hash with a key drawn at random once per process from 0.16.0,
  so their key order is unspecified and changes between runs. Up to 0.15.x
  strings were hashed with unseeded 32-bit FNV-1a and integers by their low 32
  bits: keys chosen by an attacker, or spaced by a power of two, collided.
- `json.parse` accepts 512 levels of nested arrays and objects; deeper fails
  with `JsonError.TOO_DEEP` (`json.parseDepth` takes another limit). Up to 0.15.x it had no limit and
  a deeply nested document overflowed the stack.
- `fly.math` random functions are a fast statistical generator
  (xoshiro256**), **not** a cryptographic one. For secrets use `fly.crypto`
  (since 0.17.0, fly-lang/fly#216): `randomBytes` and `randomLong` draw
  from the system's generator (`getrandom`, `getentropy`, `BCryptGenRandom`
  on Windows since 0.18.0), and a system that gives none stops the program instead of falling back to weaker
  bytes; `equalsConstantTime` compares secrets in a time that does not depend on
  their content. `fly.hash` has SHA-256, SHA-512 and HMAC over both. Up to 0.16.0
  the library had no CSPRNG, no SHA-512, no HMAC and no constant-time comparison.
- `fly.net` takes IPv6 and IPv4 from 0.21.0, and tries the addresses of a name in
  turn. Up to 0.20.0 it had IPv4 only.
- `fly.net.http` bounds what a peer can do: a client waits 30 s and keeps at most
  64 MiB of a body, a server 30 s, 64 KB of headers and 10 MiB of a body. The
  limits are fields. Neither sends a header with a line break in it, and a client
  sends `Authorization` and `Cookie` to no other server than the one asked.
- `fly.sync` waits for a thread with `join`, and the end of `main` waits for every
  thread still running (from 0.19.0; up to 0.18.0 there was no `join`). A failure
  of a thread is never lost: `join` fails with it, and a thread nobody joins stops
  the program. Containers are not thread-safe, and the language does not check it:
  two threads share one under a `Mutex` or an `RWMutex`.
- `fly.net.tls` verifies certificates and host names **by default**; only
  a `TlsConnection` made with `verify = false` turns that off.
- `fly.targz` rejects absolute paths and `..` components when extracting.
- `fly.targz` stops at 256 MiB of decompressed output with `TarGzError.TOO_LARGE`
  (`inflateMax`, `gunzipMax`, `extractTarGzMax` take another limit). Up to 0.15.x
  a small "zip bomb" could exhaust memory.

---

## Platforms

| Target | Status |
|---|---|
| Linux x86_64 | built and tested in CI |
| Windows x64 (UCRT, no Visual Studio needed) | built and tested in CI |
| macOS | not supported for now: runtime sources are in the tree, but nothing builds or tests them |
| aarch64 | not built |

### Protections of the programs

From 0.16.0 every program Fly links carries the protections of its system, at no
cost once it runs (fly-lang/fly#320); since 0.17.0 Control Flow Guard too on Windows,
which has a cost (below), and Intel CET on Linux, which has none; since 0.24.0 BTI and PAC on
Linux AArch64. `--no-cf-protection` turns the protection of the control flow off on every
platform (from 0.24.0; it replaces `--no-guard-cf` and `--no-cet`). A guard of the bootstrap (`test_hardening`)
reads the headers of a built program and of the shipped tools and fails the
build when one is missing.

| Protection | Windows | Linux | macOS |
|---|---|---|---|
| Address randomization (ASLR) of the program itself | on, 64-bit range (high entropy) | **on from 0.16.0**: the program is position independent (PIE); up to 0.23.0 `-static` linked it at a fixed address. Up to 0.15.x it was always at a fixed address | on (PIE) |
| Data and stack never executable (NX) | on | on | on |
| Relocated data read-only after start-up (full RELRO) | — | **on from 0.16.0** (up to 0.15.x partial) | — |
| Hardware shadow stack (CET) | **compatible from 0.16.0**: the CPU checks every return, where it can | **on since 0.17.0** (fly-lang/fly#358), x86-64: every program and the shipped tools carry the `IBT, SHSTK` property, so where the CPU, kernel and glibc support it the CPU checks every return against its shadow stack. No measurable cost at run time, +1.5–3% of code. The program keeps the property only when every object linked in has it: a C archive built without `-fcf-protection` drops it, silently, as with gcc and clang. `--no-cf-protection` builds without it (`--no-cet` up to 0.23.0) | — |
| Indirect branch tracking (CET IBT) | — | **marked since 0.17.0** (fly-lang/fly#358), x86-64: every function that can be reached through a pointer starts with `endbr64`. Linux does not enforce IBT for programs yet; the marking is ready for when it does | — |
| Branch target identification (BTI), AArch64 | — | **on since 0.24.0** (fly-lang/fly#538): an indirect branch may land only on a `bti` instruction, which starts every function and every other place reached through a pointer. Every program, the shared runtime and the shipped tools carry the `AArch64 feature: BTI, PAC` property; where the CPU has BTI (Armv8.5 and later) the loader maps their code as guarded pages and a jump elsewhere stops the program (SIGILL). Elsewhere the instruction does nothing. As with CET, the program keeps the property only when every object linked in has it. `--no-cf-protection` builds without it | — |
| Return address signing (PAC), AArch64 | — | **on since 0.24.0** (fly-lang/fly#538): every function that saves its return address on the stack signs it on entry with the A key and checks it before returning, what gcc and clang do with `-mbranch-protection=standard`; a leaf function keeps it in its register, out of reach of a write to memory. A forged return address stops the program where the CPU has PAC (Armv8.3 and later); elsewhere the two instructions do nothing. `--no-cf-protection` builds without it | — |
| A frame larger than a page touches each page (stack-clash probes) | on (`__chkstk`) | **on from 0.16.0** | **on from 0.16.0** |
| Control Flow Guard | **on since 0.17.0** (fly-lang/fly#357), in every program and in the shipped tools: each indirect call (a virtual or interface method, a function pointer) is checked against the table of valid targets. It costs: measured +49% on a loop of virtual calls, +20% on interface calls, +2.3% on the compiler building itself, +1.5–3% of code. `--no-cf-protection` builds without it (`--no-guard-cf` up to 0.23.0) | — | — |

**No stack canaries.** Arrays live on the heap and every subscript is checked,
so a local buffer cannot overflow into the return address; the canaries would run
in nearly every function (an output parameter takes a local's address) and protect
little.

---

## Reporting a difference

If the compiler accepts or rejects something in a way neither this page nor the
Language Reference describes, that is a bug in one of the three. Please report
it at <https://github.com/fly-lang/fly/issues> with the smallest program that
shows it and the output of `fly --version`.

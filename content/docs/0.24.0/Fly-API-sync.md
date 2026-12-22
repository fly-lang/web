+++
aliases = ["/docs/fly-api-sync/"]
title = "fly.sync"
description = "The module fly.sync of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 127

[extra]
api = true
+++

# fly.sync

Threads, and what they share.

```fly
import fly.os.io
import fly.sync

void main() {
    sync.Thread t = sync.spawn(() {
        io.printLn("in a thread")
    })
    t.join()
    delete t
}
```

`spawn` starts one thread, a `Group` starts several and waits for them all. `Mutex` and
`RWMutex` protect data, a `Channel` passes values, `Once`, `Semaphore` and `Condition` make
threads wait for each other, `AtomicInt` and `AtomicLong` are numbers that need no lock.

**What a thread may touch.** Anything can be passed to a thread, by capturing it in the
body. Strings, arrays and closures are safe to share: their reference counts become atomic
when the program starts its first thread, and stay plain before, so a program with one
thread pays nothing. Everything else is the program's to protect: two threads that write
the same object, array element or container without a lock are a data race, and the
language does not check it.

**No type of the library locks itself** (`List`, `Map`, `Deque`, readers and writers, a
`string` variable that two threads assign): share them under a `Mutex` or an `RWMutex`, or
pass values through a `Channel`. The types of this module are the exception: every method
of `Mutex`, `RWMutex`, `Channel`, `Once`, `Semaphore`, `Condition`, `AtomicInt` and
`AtomicLong` may be called by any thread at any time. A `Thread` and a `Group` belong to
the thread that uses them.

**The end of `main`** waits for every thread still running, then releases the objects. A
function marked `wait` does the same for the threads started during one call. A thread
started inside a `wipe` call does not belong to it (see the Language Reference).

**The failure of a thread's body is not lost.** `join` and the `wait` of a `Group` fail
with the body's own failure, not with a `SyncError`. A thread nobody waits for stops the
program when its body fails, as a failure nobody handles stops `main`.

### `SyncError`

```fly
public enum SyncError
```

The failures of `fly.sync`. The failure of a thread's body is not one of them.

- `NOT_STARTED = 1`: the system could not start a thread
- `CLOSED = 2`: `send` on a closed channel
- `BAD_ARGUMENT = 3`: a value that cannot be: a negative capacity, a negative count
- `THREAD_FAILED = 4`: the body of a thread failed, and its own failure could not be carried over

### `Thread`

```fly
public class Thread
```

A thread started by `spawn`. Deleting it without `join` leaves the thread running; if its
body then fails, the program stops with that failure.

#### `new Thread`

```fly
public Thread(const pointer state)
```

Only for `spawn`, which makes every `Thread`: `state` is a block of the runtime, and no
other value is valid.

#### `Thread.join`

```fly
public void join()
```

Wait until the thread's body has returned. A failure of the body becomes the failure of
`join`: its code, its message and what was attached to it. Only when that failure
cannot be carried over does `join` fail with `SyncError.THREAD_FAILED`. A second `join`
returns at once, and does not fail again.

### `spawn`

```fly
public Thread spawn(const (void)() body)
```

Start `body` in a new thread and return at once. The caller deletes the `Thread`. The
thread's stack reserves 8 MiB on every platform; the memory is taken as the thread uses it.
It fails with `SyncError.NOT_STARTED` when the system cannot start a thread.

```fly
public Thread spawn(const (void)() body, const ulong stack)
```

The same with a stack of `stack` bytes, rounded up to a multiple of 64 KiB and to the
system's least (128 KiB on Linux aarch64); 0 reserves 8 MiB.

### `Mutex`

```fly
public class Mutex
```

A lock: one thread holds it at a time. It protects nothing by itself: the program takes it
around the data several threads use. A thread that takes a mutex it already holds waits for
ever.

```fly
import fly.sync

class Total {
    public int n
}

void main() {
    Total total = new Total()           // an object that other threads change too
    sync.Mutex m = new sync.Mutex()
    m.with(() {
        total.n = total.n + 1
    })
    delete m
    delete total
}
```

#### `new Mutex`

```fly
public Mutex()
```

A mutex that nobody holds.

#### `Mutex.lock`

```fly
public void lock()
```

Take the mutex, waiting while another thread holds it.

#### `Mutex.unlock`

```fly
public void unlock()
```

Give the mutex back and wake one thread waiting for it. Only the thread that holds the
mutex may call it; this is not checked.

#### `Mutex.tryLock`

```fly
public bool tryLock()
```

Take the mutex if it is free, without waiting; `false` when it is held.

#### `Mutex.with`

```fly
public void with(const (void)() body)
```

Run `body` holding the mutex. The mutex is given back when the body returns and when it
fails; a failure of the body then goes on as the failure of `with`.

### `Channel`

```fly
public class Channel<T> : Iterable<T>
```

A queue between threads, of any type. At most `capacity` values wait in it: `send` waits
while it is full, `receive` waits while it is empty. With capacity 0 a `send` returns when
a receiver has taken the value. There is no channel without a limit.

`for v in ch` receives until the channel is closed and empty.

```fly
import fly.os.io
import fly.sync

void main() {
    sync.Channel<int> ch = new sync.Channel<int>(8)
    sync.Thread producer = sync.spawn(() {
        for i in 1..100 {
            ch.send(i)
        }
        ch.close()
    })
    for v in ch {
        io.printLn("{v}")
    }
    producer.join()
    delete producer
    delete ch
}
```

`delete` needs that no thread uses the channel any more.

#### `new Channel`

```fly
public Channel(const long capacity)
```

An open and empty channel. A negative capacity fails with `SyncError.BAD_ARGUMENT`.

#### `Channel.send`

```fly
public void send(const T v)
```

Put `v` in the channel, waiting while it is full. It fails with `SyncError.CLOSED` on a
closed channel, also when the channel is closed while it waits for room. With capacity
0, a `send` whose value is in the channel when this is closed returns without waiting
for a receiver.

#### `Channel.receive`

```fly
public bool, T receive()
```

Take the oldest value, waiting while the channel is empty: `true` and the value, or
`false` and the zero value of `T` once the channel is closed and empty. The end of a
channel is not a failure.

#### `Channel.close`

```fly
public void close()
```

Close the channel: no value can be sent any more. The values still inside are received,
then `receive` gives `false`. Every waiting thread wakes. Closing it again does
nothing.

#### `Channel.iterator`

```fly
public Iterator<T> iterator()
```

The iterator that `for v in ch` uses. Whoever calls this method deletes it.

### `ChannelIterator`

```fly
public class ChannelIterator<T> : Iterator<T>
```

The iterator of a `Channel`. It takes the values out of the channel, so each value goes to
one iterator only.

#### `new ChannelIterator`

```fly
public ChannelIterator(const Channel<T> ch)
```

An iterator of `ch`, as `Channel.iterator` makes it.

#### `ChannelIterator.hasNext`

```fly
public bool hasNext()
```

Wait for a value: `false` when the channel is closed and empty.

#### `ChannelIterator.next`

```fly
public T next()
```

The next value, waiting for it if needed. It fails with `DataError.EMPTY` when the
channel is closed and empty.

### `RWMutex`

```fly
public class RWMutex
```

A lock with two ways in: any number of readers together, or one writer alone. For data read
often and written seldom; a `Mutex` is enough otherwise. A waiting writer does not keep new
readers out. A thread must not ask to write while it holds the lock in either way: it would
wait for ever.

#### `new RWMutex`

```fly
public RWMutex()
```

A lock that nobody holds.

#### `RWMutex.readLock`

```fly
public void readLock()
```

Enter as a reader, waiting while a writer holds the lock.

#### `RWMutex.readUnlock`

```fly
public void readUnlock()
```

Leave as a reader; the last one wakes the waiting writers.

#### `RWMutex.writeLock`

```fly
public void writeLock()
```

Enter as the writer, waiting while anyone holds the lock.

#### `RWMutex.writeUnlock`

```fly
public void writeUnlock()
```

Leave as the writer and wake everyone waiting.

#### `RWMutex.withRead`

```fly
public void withRead(const (void)() body)
```

Run `body` as a reader. The lock is given back when the body returns and when it fails;
its failure then goes on as the failure of `withRead`.

#### `RWMutex.withWrite`

```fly
public void withWrite(const (void)() body)
```

Run `body` as the writer, in the same way.

### `Group`

```fly
public class Group
```

Threads started together and waited for together.

```fly
import fly.log
import fly.sync

sync.Group g = new sync.Group()
for i in 0..3 {
    g.spawn(() {
        log.info("part {i}")
    })
}
g.wait()
delete g
```

A group deleted with threads nobody waited for leaves them running; one whose body fails
then stops the program, as for a `Thread` deleted without `join`.

#### `new Group`

```fly
public Group()
```

A group with no thread.

#### `Group.spawn`

```fly
public void spawn(const (void)() body)
```

Start `body` in a new thread of the group. It fails with `SyncError.NOT_STARTED` when
the system cannot start a thread.

```fly
public void spawn(const (void)() body, const ulong stack)
```

The same with a stack of `stack` bytes, rounded up to a multiple of 64 KiB and to the
system's least (128 KiB on Linux aarch64); 0 reserves 8 MiB.

#### `Group.wait`

```fly
public void wait()
```

Wait until every thread of the group has ended. When bodies failed, it fails with the
first failure, in the order the threads were started; the others are attached to it,
and `main` reports them as `also: error …`. The group is then empty and can start
threads again.

### `Once`

```fly
public class Once
```

A body that runs one time, whoever asks first.

#### `new Once`

```fly
public Once()
```

A body not run yet.

#### `Once.run`

```fly
public void run(const (void)() body)
```

Run `body` if no call has run it to its end yet; a thread that arrives while it runs
waits for it. A body that fails is the failure of this call and does not count as done:
the next call runs it again. The body must not call `run` of the same `Once`: it would
wait for itself.

### `Semaphore`

```fly
public class Semaphore
```

A count of permits: `acquire` takes one, waiting while there is none, and `release` gives
one back.

#### `new Semaphore`

```fly
public Semaphore(const int permits)
```

A semaphore with this many permits. A negative count fails with
`SyncError.BAD_ARGUMENT`.

#### `Semaphore.acquire`

```fly
public void acquire()
```

Take a permit, waiting while there is none.

#### `Semaphore.release`

```fly
public void release()
```

Give a permit back and wake one thread waiting for it. The count can grow past the one
the semaphore started with.

#### `Semaphore.tryAcquire`

```fly
public bool tryAcquire()
```

Take a permit if there is one, without waiting. `false` means that there was none.

#### `Semaphore.with`

```fly
public void with(const (void)() body)
```

Run `body` holding a permit, given back when the body returns and when it fails; its
failure then goes on as the failure of `with`.

### `Condition`

```fly
public class Condition
```

A place to sleep until another thread says that the data changed. It belongs to the `Mutex`
that protects that data. Call `wait` in a loop that tests the data again, since a thread
may wake with nothing changed:

```fly
import fly.data.Queue
import fly.sync

// `ready` is made with `m`; whoever adds to `jobs` holds `m` and then signals `ready`
int nextJob(const sync.Mutex m, const sync.Condition ready, const Queue<int> jobs) {
    m.lock()
    while jobs.isEmpty() {
        ready.wait()
    }
    int job = jobs.dequeue()
    m.unlock()
    return job
}

void main() {
    sync.Mutex m = new sync.Mutex()
    sync.Condition ready = new sync.Condition(m)
    Queue<int> jobs = new Queue<int>()
    jobs.enqueue(7)
    int job = nextJob(m, ready, jobs)
    delete jobs
    delete ready
    delete m
}
```

Deleting a `Condition` leaves its mutex.

#### `new Condition`

```fly
public Condition(const Mutex m)
```

A condition on the data that `m` protects. The mutex stays the caller's.

#### `Condition.wait`

```fly
public void wait()
```

Called holding the mutex: give it back, sleep until a `signal` or a `broadcast`, and
take it again.

#### `Condition.signal`

```fly
public void signal()
```

Wake one waiting thread.

#### `Condition.broadcast`

```fly
public void broadcast()
```

Wake every waiting thread.

### `AtomicInt`

```fly
public class AtomicInt
```

An `int` that several threads read and change with no lock: every operation happens whole.

#### `new AtomicInt`

```fly
public AtomicInt(const int value)
```

A number that starts with `value`.

#### `AtomicInt.get`

```fly
public int get()
```

The value now.

#### `AtomicInt.set`

```fly
public void set(const int value)
```

Put `value` in its place.

#### `AtomicInt.add`

```fly
public int add(const int delta)
```

Add `delta`, which may be negative, and return the new value.

#### `AtomicInt.compareAndSet`

```fly
public bool compareAndSet(const int expected, const int desired)
```

Put `desired` only if the value is `expected`; `true` when it was.

### `AtomicLong`

```fly
public class AtomicLong
```

A `long` that several threads read and change with no lock: every operation happens whole.

#### `new AtomicLong`

```fly
public AtomicLong(const long value)
```

A number that starts with `value`.

#### `AtomicLong.get`

```fly
public long get()
```

The value now.

#### `AtomicLong.set`

```fly
public void set(const long value)
```

Put `value` in its place.

#### `AtomicLong.add`

```fly
public long add(const long delta)
```

Add `delta`, which may be negative, and return the new value.

#### `AtomicLong.compareAndSet`

```fly
public bool compareAndSet(const long expected, const long desired)
```

Put `desired` only if the value is `expected`; `true` when it was.

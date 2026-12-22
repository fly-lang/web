+++
aliases = ["/docs/fly-api-data/"]
title = "fly.data"
description = "The module fly.data of the Fly standard library: its types, functions and failures."
template = "docs-page.html"
weight = 106

[extra]
api = true
+++

# fly.data

Generic containers: lists, stacks, queues, sets and maps of any element type.

```fly
import fly.data.List     // one class by name
import fly.data.*        // or all of them

Map<string, int> ages = new Map<string, int>()
ages.put("ada", 36)
List<string> names = ages.keys()
delete names
delete ages
```

Every container is a generic class: `new` makes it, `clear()` empties it, `delete` releases it
with its storage.

| Class | Structure | Cost of the operations |
|---|---|---|
| `List<T>` | growable array | `get`, `set` O(1), `add` O(1) amortised, others O(n) |
| `Stack<T>` | growable array | `push`, `pop` O(1) amortised |
| `Queue<T>` | ring buffer | `enqueue`, `dequeue` O(1) amortised |
| `Deque<T>` | ring buffer | push and pop at both ends O(1) amortised, `has` O(n) |
| `Set<T>` | hash table | `add`, `has`, `remove` O(1) average |
| `Map<K, V>` | hash table | `put`, `get`, `has`, `find`, `remove` O(1) average |
| `Tree<K, V>` | AVL tree, by key | `put`, `get`, `has`, `find`, `remove` O(log n) |
| `Wrapper<T>` | one value | O(1) |

`sort` is O(n log n). `RawList`, `RawRing` and `RawTable` are the internals of these classes, not
containers for a program.

**A container never deletes the objects it holds.** A class instance is stored by reference and
stays yours: `remove`, `pop`, `clear()`, a value replaced and the `delete` of the container leave
it alive, and you `delete` it. What happens to each type of element:

- **Numbers, `bool`, enums**: copied. Nothing to release.
- **Strings and arrays**: the container holds one more reference, and `get` and the like give one
  more. It is released when the element goes. An array in a container is the same array outside
  it: a write to one shows in the other.
- **Structs**: the container holds its own copy, member by member, and `get` and the like give a
  copy. The strings and arrays in it are released when the element goes.
- **Class instances**: the reference is stored, and nothing is released or deleted.

```fly
import fly.data.List

class Job {
    int id

    Job(const int id) {
        this.id = id
    }
}

void main() {
    List<Job> jobs = new List<Job>()
    jobs.add(new Job(1))
    jobs.add(new Job(2))
    for job in jobs {
        delete job          // the objects first
    }
    delete jobs             // then the list
}
```

**Sizes and indices** are `pointer`, the unsigned integer as wide as an address. A negative index
cannot exist.

**A missing element is a failure** (from 0.21.0):

- `RuntimeError.INDEX`, `index out of range`: `List.get`, `set` and `remove` with an index not
  below `size()`, `List.insert` with one above it. The list is unchanged.
- `DataError.NO_KEY`, `no such key`: `get` of a key that is not in a `Map` or a `Tree`.
- `DataError.EMPTY`, `empty container`: `pop`, `dequeue`, `peek` and their forms on a `Deque`, on
  an empty container.

The messages are fixed: they do not hold the index or the key. Ask `size()`, `isEmpty()` or
`has()` first when the element may be missing. On a `Map` or a `Tree`, `find` tells whether the
key is there and gives its value in one lookup, and does not fail. `remove` of a key that is not
in a `Map`, a `Set` or a `Tree` does nothing.

**Keys.** The key of a `Map` and the element of a `Set` implement `Hashable`, the key of a `Tree`
implements `Comparable`. Numbers, `bool`, `pointer`, `string`, enums, and structs whose every
member does, do so on their own; a class does when it implements the interface; an array never
does. Any other key is a compile error: `'Sock' does not implement 'Hashable<Sock>'`. `has` of
`List` and `Deque` needs an `Equatable` element and `sort()` a `Comparable` one, only where they
are called. An object used as a key must keep, while it is in the container, what its `hash`,
`equals` or `compare` read.

**The natural order** is the one of `sort()`, of the keys of a `Tree` and of the equality of
`has`:

- integers by value, the unsigned types (`byte`, `ushort`, `uint`, `ulong`, `pointer`) as
  unsigned
- `float` and `double` by value: `-0.0` equals `0.0`, every NaN equals every other and comes
  after every number
- `bool` with `false` first, enums by their position
- strings byte by byte, a prefix first: `"Z"` comes before `"a"`, `"a"` before `"ab"`
- structs member by member, in the order of their declaration: the first that differs decides
- classes as their own `equals` and `compare` say

**Iteration.** Every container but `Wrapper` is an `Iterable`: `for x in c` walks it without a
copy of the container (from 0.18.0).

| Container | Gives | Order |
|---|---|---|
| `List<T>` | `T` | by index, from 0 |
| `Stack<T>` | `T` | the top first, as `pop()` |
| `Queue<T>` | `T` | the front first, as `dequeue()` |
| `Deque<T>` | `T` | from the front to the back |
| `Set<T>` | `T` | unspecified, the one of `values()` |
| `Map<K, V>` | `Entry<K, V>` | unspecified, the one of `keys()` |
| `Tree<K, V>` | `Entry<K, V>` | ascending keys |

**A container changed while it is walked fails** with `RuntimeError.CONTAINER_CHANGED`,
`container changed during iteration`, at the next step of the loop. A change is an element added
or removed, `clear()` or a `sort`; not `List.set`, nor a `put` or an `add` of a key already
there. A new loop after the change is fine. To change a `Map`, a `Set` or a `Tree` while going
through it, walk the new `List` that `keys()` or `values()` gives.

```fly
import fly.data.List

List<int> xs = new List<int>()
xs.add(1)
xs.add(2)
for x in xs {
    xs.remove(0)            // the next step fails: container changed during iteration
}
```

**After `clear()`** a `List` keeps its storage for the next elements; the other containers give
it back.

**Threads.** A container is not safe to share between threads: guard it with a `Mutex` of
`fly.sync`.

There is no `indexOf` and no slice of a list yet.

### `Comparable`

```fly
public interface Comparable<T>
```

Values in a total order: what `sort()` and the keys of a `Tree` need. Numbers, `bool`, `pointer`,
`string`, enums, and structs whose every member does, have it on their own, in the natural order
of the module: `n.compare(7)` is -1 for an `int n = 3`. A class has it when it implements the
interface.

```fly
import fly.data.Comparable
import fly.data.Equatable
import fly.data.List

class Score : Comparable<Score>, Equatable<Score> {
    int points

    Score(const int points) {
        this.points = points
    }

    public int compare(const Score o) {
        return this.points - o.points
    }

    public bool equals(const Score o) {
        return this.points == o.points
    }
}

void main() {
    Score seven = new Score(7)
    Score two = new Score(2)
    Score other = new Score(7)
    List<Score> scores = new List<Score>()
    scores.add(seven)
    scores.add(two)
    scores.sort()                       // by points: two, seven
    bool there = scores.has(other)      // true: an equal score, not the same object
    delete scores
    delete seven
    delete two
    delete other
}
```

#### `Comparable.compare`

```fly
int compare(const T o)
```

Negative when this value comes before `o`, 0 when the two are equal, positive when it comes
after.

### `DataError`

```fly
public enum DataError
```

The failures of the containers. An index out of range is `RuntimeError.INDEX`, as in an array.

- `NO_KEY = 1`: `get` of a key that is not in a `Map` or a `Tree`
- `EMPTY = 2`: `pop`, `dequeue` or `peek` on an empty container, `next` of an iterator past the end

### `Deque`

```fly
public class Deque<T> : Iterable<T>
```

A queue with two ends: elements are put in, taken out and read at the front and at the back.

```fly
import fly.data.Deque

Deque<int> d = new Deque<int>()
d.pushBack(2)
d.pushBack(3)
d.pushFront(1)              // 1, 2, 3
int first = d.popFront()    // 1
int last = d.popBack()      // 3
int left = d.peekFront()    // 2, still there
delete d
```

#### `new Deque`

```fly
public Deque()
```

A new empty deque.

#### `Deque.pushBack`

```fly
public void pushBack(const T val)
```

Puts `val` at the back.

#### `Deque.pushFront`

```fly
public void pushFront(const T val)
```

Puts `val` at the front.

#### `Deque.popFront`

```fly
public T popFront()
```

Takes the front element out and returns it. An empty deque fails with `DataError.EMPTY`.

#### `Deque.popBack`

```fly
public T popBack()
```

Takes the back element out and returns it. An empty deque fails with `DataError.EMPTY`.

#### `Deque.peekFront`

```fly
public T peekFront()
```

The front element, left in. An empty deque fails with `DataError.EMPTY`.

#### `Deque.peekBack`

```fly
public T peekBack()
```

The back element, left in. An empty deque fails with `DataError.EMPTY`.

#### `Deque.has`

```fly
public bool has<T : Equatable<T>>(const T val)
```

True when an element equal to `val` is in the deque, as `List.has` tells it. It walks the
deque from the front.

#### `Deque.sort`

```fly
public void sort<T : Comparable<T>>()
```

Puts the elements in their natural order (see the module) from the front to the back: after
it `popFront` gives the first in the order. In place and not stable, as `List.sort`. When the
`compare` of a class fails, the sort fails with the same failure, and every element is still
in the deque, in some order.

```fly
public void sort(const (int)(const T, const T) cmp)
```

Puts the elements in the order of `cmp`, from the front to the back: `cmp(a, b)` is negative
when `a` comes first, 0 when the two are equal, positive when `a` comes after. In place and
not stable. When `cmp` fails, the sort fails with the same failure, and every element is
still in the deque, in some order.

#### `Deque.isEmpty`

```fly
public bool isEmpty()
```

True when the deque has no element.

#### `Deque.iterator`

```fly
public Iterator<T> iterator()
```

A new iterator over the elements, from the front to the back: what `for … in` walks. The
caller deletes it.

#### `Deque.size`

```fly
public pointer size()
```

The number of elements.

#### `Deque.clear`

```fly
public void clear()
```

Takes every element out and gives the storage back: the deque is empty, as a new one, and may
be filled again. Objects (class instances) that were in it are not deleted.

### `DequeIterator`

```fly
public class DequeIterator<T> : Iterator<T>
```

The iterator of a `Deque`, from the front to the back. `deque.iterator()` gives one, and
`for … in` uses it.

#### `new DequeIterator`

```fly
public DequeIterator(const Deque<T> deque)
```

A new iterator at the first element of `deque`. It walks the deque itself, not a copy.

#### `DequeIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an element to give. Fails with `RuntimeError.CONTAINER_CHANGED` when
the deque changed since the iterator was made.

#### `DequeIterator.next`

```fly
public T next()
```

The next element; the iterator moves past it. Past the end it fails with `DataError.EMPTY`,
and with `RuntimeError.CONTAINER_CHANGED` when the deque changed since the iterator was made.

### `Entry`

```fly
public struct Entry<K, V>
```

A key with its value: what `for e in m` gives on a `Map` and on a `Tree`. It is a copy: writing
its fields does not change the container.

```fly
import fly.data.Map
import fly.os.io

Map<string, int> ages = new Map<string, int>()
ages.put("ada", 36)
for e in ages {
    io.printLn("{e.key} {e.value}")
}
delete ages
```

- `K key`: the key
- `V value`: the value the container has for it

### `Equatable`

```fly
public interface Equatable<T>
```

Values that tell whether they are equal: what `has` of `List` and `Deque` needs.

`Equatable`, `Comparable` and `Hashable` are the three interfaces the compiler knows, for the
constraint of a type parameter that must be compared or hashed; a type parameter has one
constraint. Numbers, `bool`, `pointer`, `string`, enums, and structs whose every member does,
satisfy all three with no declaration: `x.equals(y)`, `x.compare(y)` and `x.hash()` work on them.
A class satisfies one only by implementing it: two objects with equal fields may be two different
things, and only the class knows. An array satisfies none.

```fly
import fly.data.Comparable
import fly.os.io

T maxOf<T : Comparable<T>>(const T a, const T b) {
    if a.compare(b) < 0 {
        return b
    }
    return a
}

void main() {
    io.printLn("{maxOf(3, 7)}")         // 7
}
```

#### `Equatable.equals`

```fly
bool equals(const T o)
```

True when this value and `o` are equal.

### `Hashable`

```fly
public interface Hashable<T> : Equatable<T>
```

Values with a hash: what the key of a `Map` and the element of a `Set` need. It inherits `equals`
from `Equatable`, and two values equal by `equals` must have the same `hash`.

```fly
import fly.data.Hashable
import fly.data.Set

class Tag : Hashable<Tag> {
    string name

    Tag(const string name) {
        this.name = name
    }

    public bool equals(const Tag o) {
        return this.name.equals(o.name)
    }

    public int hash() {
        return this.name.hash()
    }
}

void main() {
    Tag a = new Tag("red")
    Tag b = new Tag("red")
    Set<Tag> tags = new Set<Tag>()
    tags.add(a)
    bool there = tags.has(b)            // true
    delete tags
    delete a
    delete b
}
```

#### `Hashable.hash`

```fly
int hash()
```

The hash of this value. For the types that have their own it changes from one run of the
program to the next: do not store it.

### `Iterable`

```fly
public interface Iterable<T>
```

What `for x in c` walks: a class that implements `Iterable<T>`. The loop runs

```text
Iterator<T> it = c.iterator()
while it.hasNext() {
    T x = it.next()
    ...
}
```

and deletes `it` when it ends, by a `break`, a `return` or a failure too. An iterator taken by
hand is deleted by whoever took it.

```fly
import fly.data.Iterable
import fly.data.Iterator
import fly.os.io

class Countdown : Iterable<int> {
    int from

    Countdown(const int from) {
        this.from = from
    }

    public Iterator<int> iterator() {
        return new CountIter(this.from)
    }
}

class CountIter : Iterator<int> {
    int left

    CountIter(const int from) {
        this.left = from
    }

    public bool hasNext() {
        return this.left > 0
    }

    public int next() {
        int x = this.left
        this.left = this.left - 1
        return x
    }
}

void main() {
    Countdown c = new Countdown(3)
    for x in c {
        io.printLn("{x}")               // 3, 2, 1
    }
    delete c
}
```

#### `Iterable.iterator`

```fly
Iterator<T> iterator()
```

A new iterator at the first element. Its user deletes it; `for … in` does so on its own.

### `Iterator`

```fly
public interface Iterator<T>
```

Walks the elements of something, once, in its order. See `Iterable` for an example.

#### `Iterator.hasNext`

```fly
bool hasNext()
```

True while `next` has an element to give.

#### `Iterator.next`

```fly
T next()
```

The next element; the iterator moves past it. Call it after `hasNext` answered true: past the
end the iterators of this module fail with `DataError.EMPTY`.

### `List`

```fly
public class List<T> : Iterable<T>
```

A growable array, indexed from 0.

```fly
import fly.data.List
import fly.os.io

List<int> xs = new List<int>()
xs.add(30)
xs.add(10)
xs.insert(1, 20)            // 30, 20, 10
xs.sort()                   // 10, 20, 30
xs.sort((const int a, const int b) {
    return b - a
})                          // 30, 20, 10
bool there = xs.has(20)     // true
xs.set(0, 5)                // 5, 20, 10
xs.remove(1)                // 5, 10
for x in xs {
    io.printLn("{x}")
}
delete xs
```

#### `new List`

```fly
public List()
```

A new empty list.

#### `List.add`

```fly
public void add(const T val)
```

Puts `val` after the last element.

#### `List.get`

```fly
public T get(const pointer idx)
```

The element at `idx`. An index not below `size()` fails with `RuntimeError.INDEX`, as an
array index does.

#### `List.set`

```fly
public void set(const pointer idx, const T val)
```

The element at `idx` becomes `val`. An index not below `size()` fails with
`RuntimeError.INDEX`. It does not count as a change for a loop that walks the list. An object
that was there is not deleted.

#### `List.iterator`

```fly
public Iterator<T> iterator()
```

A new iterator over the elements, from index 0: what `for … in` walks. The caller deletes it.

#### `List.size`

```fly
public pointer size()
```

The number of elements.

#### `List.has`

```fly
public bool has<T : Equatable<T>>(const T val)
```

True when an element equal to `val` is in the list: a string by its content, a struct member
by member, an object by its own `equals`. It walks the list from the start.

#### `List.insert`

```fly
public void insert(const pointer idx, const T val)
```

`val` becomes the element at `idx`, and the elements from `idx` on move up by one.
`insert(size(), val)` appends. An index above `size()` fails with `RuntimeError.INDEX`, and
the list is unchanged.

#### `List.sort`

```fly
public void sort<T : Comparable<T>>()
```

Puts the elements in their natural order (see the module), in place. The sort is not stable:
elements that are equal may change places. It takes O(n log n) whatever the order it starts
from. When the `compare` of a class fails, the sort fails with the same failure, and every
element is still in the list, in some order.

```fly
public void sort(const (int)(const T, const T) cmp)
```

Puts the elements in the order of `cmp`: `cmp(a, b)` is negative when `a` comes first, 0 when
the two are equal, positive when `a` comes after. In place and not stable. When `cmp` fails,
the sort fails with the same failure, and every element is still in the list, in some order.
`cmp` may be a lambda, a closure or the name of a function.

#### `List.map`

```fly
public List<R> map<R>(const (R)(const T) f)
```

A new list, which the caller deletes, of `f` applied to each element in order. When `f` is a
lambda the type of the new elements is written at the call.

```fly
import fly.data.List

List<int> xs = new List<int>()
xs.add(7)
List<string> texts = xs.map<string>((const int x) {
    return "{x}"
})
delete texts
delete xs
```

When `f` fails, `map` fails with the same failure and the new list is deleted; objects that
`f` had already made are not.

#### `List.filter`

```fly
public List<T> filter(const (bool)(const T) keep)
```

A new list, which the caller deletes, of the elements `keep` is true for, in order. Objects
are not copied: both lists hold the same ones. When `keep` fails, `filter` fails with the
same failure and the new list is deleted.

```fly
import fly.data.List

List<int> xs = new List<int>()
xs.add(7)
List<int> even = xs.filter((const int x) {
    return x % 2 == 0
})
delete even
delete xs
```

#### `List.remove`

```fly
public void remove(const pointer idx)
```

Takes out the element at `idx`; the ones after it move down by one. An index not below
`size()` fails with `RuntimeError.INDEX`. An object taken out is not deleted.

#### `List.clear`

```fly
public void clear()
```

Takes every element out. The storage stays for the next `add`. Objects (class instances) that
were in the list are not deleted.

### `ListIterator`

```fly
public class ListIterator<T> : Iterator<T>
```

The iterator of a `List`, from index 0 up. `list.iterator()` gives one, and `for … in` uses it.

#### `new ListIterator`

```fly
public ListIterator(const List<T> list)
```

A new iterator at the first element of `list`. It walks the list itself, not a copy.

#### `ListIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an element to give. Fails with `RuntimeError.CONTAINER_CHANGED` when
the list changed since the iterator was made.

#### `ListIterator.next`

```fly
public T next()
```

The next element; the iterator moves past it. Past the end it fails with `DataError.EMPTY`,
and with `RuntimeError.CONTAINER_CHANGED` when the list changed since the iterator was made.

### `Map`

```fly
public class Map<K : Hashable<K>, V> : Iterable<Entry<K, V>>
```

A hash map: one value for each key, in no order.

```fly
import fly.data.List
import fly.data.Map

Map<string, int> ages = new Map<string, int>()
ages.put("ada", 36)
ages.put("ada", 37)                 // replaces the value
ages.put("alan", 41)
int a = ages.get("ada")             // 37
bool found = false
int bob = 0
found, bob = ages.find("bob")       // false, 0: get("bob") would fail

List<string> names = ages.keys()
names.sort()                        // "ada", "alan"
for name in names {
    int age = ages.get(name)
}
delete names
delete ages
```

**Keys.** A key is found by its value, with `hash` and `equals`: two keys that are equal in the
natural order (see the module) are one key, wherever they were built. `-0.0` and `0.0` are one
key, and so is every NaN; a struct is hashed member by member. A class key implements `Hashable`.
The key already in the map stays when `put` replaces its value.

**The order is unspecified** and changes from one run of the program to the next: no program may
rely on it. Use a `Tree` for an order, or sort the list `keys` gives.

**The hash is keyed** with random bits of the operating system, drawn once when the program
starts. Where a key lands cannot be predicted from outside, so keys chosen to collide (a HashDoS
attack) spread like any others. The `hash` of a class is mixed with the same bits.

#### `new Map`

```fly
public Map()
```

A new empty map.

#### `Map.put`

```fly
public void put(const K key, const V val)
```

Gives `key` the value `val`: a new key goes in, the value of a key already there is replaced.
Only a new key counts as a change for a loop that walks the map. An object that is replaced
is not deleted.

#### `Map.get`

```fly
public V get(const K key)
```

The value of `key`. A key that is not in the map fails with `DataError.NO_KEY`: use `find`
for one that may be missing.

#### `Map.has`

```fly
public bool has(const K key)
```

True when `key` is in the map.

#### `Map.find`

```fly
public bool, V find(const K key)
```

`has` and `get` in one lookup: true and the value when `key` is in the map, false and the
zero value of `V` when it is not. It does not fail for a missing key, and a stored zero comes
back with true, so the two are told apart. `_` discards the value that is not needed.

```fly
import fly.data.Map

Map<string, int> stock = new Map<string, int>()
stock.put("nails", 0)

bool found = false
int n = 0
found, n = stock.find("nails")      // true, 0: in the map, none left
found, n = stock.find("screws")     // false, 0: not in the map
delete stock
```

#### `Map.remove`

```fly
public void remove(const K key)
```

Takes `key` and its value out; does nothing when the key is not there. Objects taken out are
not deleted.

#### `Map.iterator`

```fly
public Iterator<Entry<K, V>> iterator()
```

A new iterator over the entries, each key with its value, in the order of `keys`, which is
unspecified: what `for … in` walks. The caller deletes it.

#### `Map.size`

```fly
public pointer size()
```

The number of keys.

#### `Map.keys`

```fly
public List<K> keys()
```

The keys, in a new list that the caller deletes: it stays valid when the map changes or is
deleted. Their order is unspecified but is the one of `values`: while the map does not
change, the value at index `i` of `values` belongs to the key at index `i` of `keys`.

#### `Map.values`

```fly
public List<V> values()
```

The values, in a new list that the caller deletes, in the order of `keys`.

#### `Map.clear`

```fly
public void clear()
```

Takes every key and value out and gives the storage back: the map is empty, as a new one, and
may be filled again. Objects (class instances) that were in it, keys or values, are not
deleted.

### `MapIterator`

```fly
public class MapIterator<K : Hashable<K>, V> : Iterator<Entry<K, V>>
```

The iterator of a `Map`, in the order of `keys`, which is unspecified. `map.iterator()` gives
one, and `for … in` uses it.

#### `new MapIterator`

```fly
public MapIterator(const Map<K, V> map)
```

A new iterator at the first entry of `map`. It walks the map itself, not a copy.

#### `MapIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an entry to give. Fails with `RuntimeError.CONTAINER_CHANGED` when the
map changed since the iterator was made.

#### `MapIterator.next`

```fly
public Entry<K, V> next()
```

The next entry, a key with its value; the iterator moves past it. Past the end it fails with
`DataError.EMPTY`, and with `RuntimeError.CONTAINER_CHANGED` when the map changed since the
iterator was made.

### `Queue`

```fly
public class Queue<T> : Iterable<T>
```

A queue: the first element put in is the first taken out.

```fly
import fly.data.Queue
import fly.os.io

Queue<string> jobs = new Queue<string>()
jobs.enqueue("build")
jobs.enqueue("test")
while jobs.isEmpty() == false {
    string job = jobs.dequeue()
    io.printLn(job)         // build, test
}
delete jobs
```

#### `new Queue`

```fly
public Queue()
```

A new empty queue.

#### `Queue.enqueue`

```fly
public void enqueue(const T val)
```

Puts `val` at the back.

#### `Queue.dequeue`

```fly
public T dequeue()
```

Takes the front element out and returns it. An empty queue fails with `DataError.EMPTY`.

#### `Queue.peek`

```fly
public T peek()
```

The front element, left in. An empty queue fails with `DataError.EMPTY`.

#### `Queue.isEmpty`

```fly
public bool isEmpty()
```

True when the queue has no element.

#### `Queue.iterator`

```fly
public Iterator<T> iterator()
```

A new iterator over the elements, the front first, the order `dequeue` gives them: what
`for … in` walks. The caller deletes it.

#### `Queue.size`

```fly
public pointer size()
```

The number of elements.

#### `Queue.clear`

```fly
public void clear()
```

Takes every element out and gives the storage back: the queue is empty, as a new one, and may
be filled again. Objects (class instances) that were in it are not deleted.

### `QueueIterator`

```fly
public class QueueIterator<T> : Iterator<T>
```

The iterator of a `Queue`, from the front to the back. `queue.iterator()` gives one, and
`for … in` uses it.

#### `new QueueIterator`

```fly
public QueueIterator(const Queue<T> queue)
```

A new iterator at the first element of `queue`. It walks the queue itself, not a copy.

#### `QueueIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an element to give. Fails with `RuntimeError.CONTAINER_CHANGED` when
the queue changed since the iterator was made.

#### `QueueIterator.next`

```fly
public T next()
```

The next element; the iterator moves past it. Past the end it fails with `DataError.EMPTY`,
and with `RuntimeError.CONTAINER_CHANGED` when the queue changed since the iterator was made.

### `RawList`

```fly
public final class RawList<T>
```

The internals of `List` and `Stack`, not a container for a program: use those. It is public as a
building block for a container: a growable array that has no iterator and does not notice a
change during a walk, which the container around it does.

It holds its elements as every container of the module does: strings and arrays by one more
reference, structs by copy, objects by a reference it never deletes.

#### `new RawList`

```fly
public RawList()
```

A new empty buffer, with no storage yet.

#### `RawList.size`

```fly
public pointer size()
```

The number of elements.

#### `RawList.get`

```fly
public T get(const pointer idx)
```

The element at `idx`. An index not below `size()` fails with `RuntimeError.INDEX`.

#### `RawList.set`

```fly
public void set(const pointer idx, const T val)
```

The element at `idx` becomes `val`. An index not below `size()` fails with
`RuntimeError.INDEX`.

#### `RawList.add`

```fly
public void add(const T val)
```

Puts `val` after the last element.

#### `RawList.insert`

```fly
public void insert(const pointer idx, const T val)
```

`val` becomes the element at `idx`, and the ones from `idx` on move up by one.
`insert(size(), val)` appends. An index above `size()` fails with `RuntimeError.INDEX`.

#### `RawList.removeAt`

```fly
public void removeAt(const pointer idx)
```

Takes out the element at `idx`; the ones after it move down by one. An index not below
`size()` fails with `RuntimeError.INDEX`.

#### `RawList.removeLast`

```fly
public T removeLast()
```

Takes the last element out and returns it. An empty buffer fails with `DataError.EMPTY`.

#### `RawList.has`

```fly
public bool has<T : Equatable<T>>(const T val)
```

True when an element equal to `val` is in the buffer. It walks the buffer from the first
element.

#### `RawList.sort`

```fly
public void sort<T : Comparable<T>>()
```

Puts the elements in their natural order (see the module), in place and not stable, in O(n
log n). When a `compare` fails, the sort fails with the same failure, and every element is
still in the buffer, in some order.

```fly
public void sort(const (int)(const T, const T) cmp)
```

Puts the elements in the order of `cmp`: `cmp(a, b)` is negative when `a` comes first, 0 when
the two are equal, positive when `a` comes after. In place and not stable. When `cmp` fails,
the sort fails with the same failure, and every element is still in the buffer, in some
order.

#### `RawList.clear`

```fly
public void clear()
```

Takes every element out. The storage stays for the next `add`.

#### `RawList.release`

```fly
public void release()
```

Takes every element out and gives the storage back: the buffer is empty, as a new one.

### `RawRing`

```fly
public final class RawRing<T>
```

The internals of `Queue` and `Deque`, not a container for a program: use those. It is public as a
building block for a container: a ring buffer, where elements are added and taken at both ends in
O(1), that has no iterator and does not notice a change during a walk, which the container around
it does.

It holds its elements as every container of the module does: strings and arrays by one more
reference, structs by copy, objects by a reference it never deletes.

#### `new RawRing`

```fly
public RawRing()
```

A new empty buffer, with no storage yet.

#### `RawRing.size`

```fly
public pointer size()
```

The number of elements.

#### `RawRing.get`

```fly
public T get(const pointer idx)
```

The element at position `idx` from the front. A position not below `size()` fails with
`RuntimeError.INDEX`.

#### `RawRing.addLast`

```fly
public void addLast(const T val)
```

Puts `val` after the last element.

#### `RawRing.addFirst`

```fly
public void addFirst(const T val)
```

Puts `val` before the first element.

#### `RawRing.removeFirst`

```fly
public T removeFirst()
```

Takes the first element out and returns it. An empty buffer fails with `DataError.EMPTY`.

#### `RawRing.removeLast`

```fly
public T removeLast()
```

Takes the last element out and returns it. An empty buffer fails with `DataError.EMPTY`.

#### `RawRing.has`

```fly
public bool has<T : Equatable<T>>(const T val)
```

True when an element equal to `val` is in the buffer. It walks the buffer from the front.

#### `RawRing.sort`

```fly
public void sort<T : Comparable<T>>()
```

Puts the elements in their natural order from the front, as `RawList.sort`.

```fly
public void sort(const (int)(const T, const T) cmp)
```

Puts the elements in the order of `cmp` from the front: `cmp(a, b)` is negative when `a`
comes first, 0 when the two are equal, positive when `a` comes after. In place and not
stable. When `cmp` fails, the sort fails with the same failure, and every element is still in
the buffer, in some order.

#### `RawRing.clear`

```fly
public void clear()
```

Takes every element out. The storage stays for the next element.

#### `RawRing.release`

```fly
public void release()
```

Takes every element out and gives the storage back: the buffer is empty, as a new one.

### `RawTable`

```fly
public final class RawTable<K : Hashable<K>, V>
```

The internals of `Map` and `Set`, not a container for a program: use those. It is public as a
building block for a container: a hash table that has no iterator and does not notice a change
during a walk, which the container around it does. The table of a `Set` holds keys alone.

It holds its keys and values as every container of the module does: strings and arrays by one
more reference, structs by copy, objects by a reference it never deletes.

#### `new RawTable`

```fly
public RawTable()
```

A new empty table of keys and values, as a `Map` holds.

```fly
public RawTable(const bool values)
```

A new empty table. With `values` false it holds keys alone, as a `Set` does: fill it with
`add`, and do not call `put`, `get`, `find` or `values` on it.

#### `RawTable.size`

```fly
public pointer size()
```

The number of keys.

#### `RawTable.put`

```fly
public bool put(const K key, const V val)
```

Gives `key` the value `val`: a new key goes in, the value of a key already there is replaced.
True when the key is new.

#### `RawTable.add`

```fly
public bool add(const K key)
```

Puts `key` in a table of keys alone, when it is not there yet. True when it is new.

#### `RawTable.get`

```fly
public V get(const K key)
```

The value of `key`. A key that is not there fails with `DataError.NO_KEY`.

#### `RawTable.has`

```fly
public bool has(const K key)
```

True when `key` is in the table.

#### `RawTable.find`

```fly
public bool, V find(const K key)
```

`has` and `get` in one lookup: true and the value when `key` is there, false and the zero
value of `V` when it is not.

#### `RawTable.remove`

```fly
public bool remove(const K key)
```

Takes `key` and its value out. True when the key was there.

#### `RawTable.keys`

```fly
public List<K> keys()
```

The keys, in a new list that the caller deletes. Their order is unspecified but is the one of
`values`: the value at index `i` belongs to the key at index `i` while the table does not
change.

#### `RawTable.values`

```fly
public List<V> values()
```

The values, in a new list that the caller deletes, in the order of `keys`.

#### `RawTable.clear`

```fly
public void clear()
```

Takes every key and value out and gives the storage back: the table is empty, as a new one.

### `Set`

```fly
public class Set<T : Hashable<T>> : Iterable<T>
```

A set: each element is in it at most once, in no order. Elements are hashed and compared as the
keys of a `Map`: a class element implements `Hashable`.

```fly
import fly.data.Set

Set<string> seen = new Set<string>()
seen.add("a")
seen.add("a")
bool there = seen.has("a")  // true
pointer n = seen.size()     // 1
delete seen
```

#### `new Set`

```fly
public Set()
```

A new empty set.

#### `Set.add`

```fly
public void add(const T key)
```

Puts `key` in the set. When an equal element is already there the set is unchanged, and keeps
the one it has.

#### `Set.has`

```fly
public bool has(const T key)
```

True when an element equal to `key` is in the set.

#### `Set.remove`

```fly
public void remove(const T key)
```

Takes `key` out; does nothing when it is not there. An object taken out is not deleted.

#### `Set.iterator`

```fly
public Iterator<T> iterator()
```

A new iterator over the elements, in the order of `values`, which is unspecified: what
`for … in` walks. The caller deletes it.

#### `Set.size`

```fly
public pointer size()
```

The number of elements.

#### `Set.values`

```fly
public List<T> values()
```

The elements, in a new list that the caller deletes. Their order is unspecified and changes
from one run of the program to the next.

#### `Set.clear`

```fly
public void clear()
```

Takes every element out and gives the storage back: the set is empty, as a new one, and may
be filled again. Objects (class instances) that were in it are not deleted.

### `SetIterator`

```fly
public class SetIterator<T : Hashable<T>> : Iterator<T>
```

The iterator of a `Set`, in the order of `values`, which is unspecified. `set.iterator()` gives
one, and `for … in` uses it.

#### `new SetIterator`

```fly
public SetIterator(const Set<T> set)
```

A new iterator at the first element of `set`. It walks the set itself, not a copy.

#### `SetIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an element to give. Fails with `RuntimeError.CONTAINER_CHANGED` when
the set changed since the iterator was made.

#### `SetIterator.next`

```fly
public T next()
```

The next element; the iterator moves past it. Past the end it fails with `DataError.EMPTY`,
and with `RuntimeError.CONTAINER_CHANGED` when the set changed since the iterator was made.

### `Stack`

```fly
public class Stack<T> : Iterable<T>
```

A stack: the last element pushed is the first popped.

```fly
import fly.data.Stack

Stack<int> s = new Stack<int>()
s.push(1)
s.push(2)
int top = s.pop()           // 2
top = s.peek()              // 1, still there
top = s.pop()               // 1
bool empty = s.isEmpty()    // true: one more pop() fails with DataError.EMPTY
delete s
```

#### `new Stack`

```fly
public Stack()
```

A new empty stack.

#### `Stack.push`

```fly
public void push(const T val)
```

Puts `val` on the top.

#### `Stack.pop`

```fly
public T pop()
```

Takes the top element off and returns it. An empty stack fails with `DataError.EMPTY`.

#### `Stack.peek`

```fly
public T peek()
```

The top element, left on. An empty stack fails with `DataError.EMPTY`.

#### `Stack.isEmpty`

```fly
public bool isEmpty()
```

True when the stack has no element.

#### `Stack.iterator`

```fly
public Iterator<T> iterator()
```

A new iterator over the elements, the top first, the order `pop` gives them: what `for … in`
walks. The caller deletes it.

#### `Stack.size`

```fly
public pointer size()
```

The number of elements.

#### `Stack.clear`

```fly
public void clear()
```

Takes every element out and gives the storage back: the stack is empty, as a new one, and may
be filled again. Objects (class instances) that were in it are not deleted.

### `StackIterator`

```fly
public class StackIterator<T> : Iterator<T>
```

The iterator of a `Stack`, from the top down. `stack.iterator()` gives one, and `for … in` uses
it.

#### `new StackIterator`

```fly
public StackIterator(const Stack<T> stack)
```

A new iterator at the first element of `stack`. It walks the stack itself, not a copy.

#### `StackIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an element to give. Fails with `RuntimeError.CONTAINER_CHANGED` when
the stack changed since the iterator was made.

#### `StackIterator.next`

```fly
public T next()
```

The next element; the iterator moves past it. Past the end it fails with `DataError.EMPTY`,
and with `RuntimeError.CONTAINER_CHANGED` when the stack changed since the iterator was made.

### `Tree`

```fly
public class Tree<K : Comparable<K>, V> : Iterable<Entry<K, V>>
```

An ordered map: one value for each key, with the keys in ascending order.

```fly
import fly.data.Tree
import fly.os.io

Tree<int, string> names = new Tree<int, string>()
names.put(7, "seven")
names.put(2, "two")
for e in names {
    io.printLn("{e.key} {e.value}")     // 2 two, 7 seven
}
delete names
```

Keys are ordered by `compare`, in the natural order (see the module); a class key implements
`Comparable`. Two keys that compare as 0 are the same key, and the first one put stays.

It is an AVL tree: the two subtrees of every node differ in height by at most one level, so `n`
keys take at most about `1.44 * log2(n)` levels whatever order they arrive in, and `put`, `get`,
`has`, `find` and `remove` are O(log n).

#### `new Tree`

```fly
public Tree()
```

A new empty tree.

#### `Tree.put`

```fly
public void put(const K key, const V val)
```

Gives `key` the value `val`: a new key goes in, the value of a key already there is replaced.
Only a new key counts as a change for a loop that walks the tree. An object that is replaced
is not deleted.

#### `Tree.get`

```fly
public V get(const K key)
```

The value of `key`. A key that is not in the tree fails with `DataError.NO_KEY`: use `find`
for one that may be missing.

#### `Tree.has`

```fly
public bool has(const K key)
```

True when `key` is in the tree.

#### `Tree.find`

```fly
public bool, V find(const K key)
```

`has` and `get` in one walk down the tree: true and the value when `key` is there, false and
the zero value of `V` when it is not. It does not fail for a missing key, and a stored zero
comes back with true.

```fly
import fly.data.Tree

Tree<int, string> names = new Tree<int, string>()
names.put(7, "")

bool found = false
string name = ""
found, name = names.find(7)         // true, "": stored, and empty
found, name = names.find(8)         // false, "": not in the tree
delete names
```

#### `Tree.remove`

```fly
public void remove(const K key)
```

Takes `key` and its value out; does nothing when the key is not there. Objects taken out are
not deleted.

#### `Tree.iterator`

```fly
public Iterator<Entry<K, V>> iterator()
```

A new iterator over the entries, each key with its value, in ascending order of the keys:
what `for … in` walks. The caller deletes it.

#### `Tree.size`

```fly
public pointer size()
```

The number of keys.

#### `Tree.keys`

```fly
public List<K> keys()
```

The keys in ascending order, in a new list that the caller deletes.

#### `Tree.values`

```fly
public List<V> values()
```

The values in the order of their keys, in a new list that the caller deletes.

#### `Tree.clear`

```fly
public void clear()
```

Takes every key and value out and gives the storage back: the tree is empty, as a new one,
and may be filled again. Objects (class instances) that were in it, keys or values, are not
deleted.

### `TreeIterator`

```fly
public class TreeIterator<K : Comparable<K>, V> : Iterator<Entry<K, V>>
```

The iterator of a `Tree`, in ascending order of the keys. `tree.iterator()` gives one, and
`for … in` uses it.

#### `new TreeIterator`

```fly
public TreeIterator(const Tree<K, V> tree)
```

A new iterator at the first entry of `tree`. It walks the tree itself, not a copy.

#### `TreeIterator.hasNext`

```fly
public bool hasNext()
```

True while `next` has an entry to give. Fails with `RuntimeError.CONTAINER_CHANGED` when the
tree changed since the iterator was made.

#### `TreeIterator.next`

```fly
public Entry<K, V> next()
```

The next entry, a key with its value; the iterator moves past it. Past the end it fails with
`DataError.EMPTY`, and with `RuntimeError.CONTAINER_CHANGED` when the tree changed since the
iterator was made.

### `Wrapper`

```fly
public class Wrapper<T>
```

A box for one value, which can be read and replaced. An object (class instance) in it is not
deleted with the box.

```fly
import fly.data.Wrapper

Wrapper<int> counter = new Wrapper<int>(42)
counter.set(counter.get() + 1)
int n = counter.get()       // 43
delete counter
```

#### `new Wrapper`

```fly
public Wrapper(T v)
```

A new box that holds `v`.

#### `Wrapper.get`

```fly
public T get()
```

The value in the box.

#### `Wrapper.set`

```fly
public void set(T v)
```

The value in the box becomes `v`. An object that was there is not deleted.

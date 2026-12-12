# Kept — a table the content fills at the boot and every thread reads after it (D28, pf:R22). What the library works
# out from the content, a lineage, a type, a definition, a name, is worked out once and kept; kept by whoever asked
# first, two threads that asked at once wrote the same table at once. So a table has two times:
#
#   open     the boot, on the main thread, with no other thread reading: the catalog compiles the content, and
#            everything it keeps goes in the table of the boot, with no lock;
#   closed   from then on nobody writes the table of the boot, so any thread reads it with no lock. What the boot
#            did not know, an id no module wrote, goes in a small table apart, read and written under a lock.
#
# As Python keeps a class's `__mro__` when the class is made, and RimWorld resolves its Defs when it loads: the
# content is compiled, then only read. Opening it again, the module changed or a type was registered, is the main
# thread's, with no other thread among the Things.
#
# A value is never null: `find` gives null for a key not kept. Keep `false` for "asked, and there is none".
extends RefCounted
class_name Kept

## How much the table apart holds: an id the boot did not know is kept while there is room, and worked out again
## each time after that.
const ROOM: int = 4096

var _boot: Dictionary = {}
var _late: Dictionary = {}
var _lock: Mutex = Mutex.new()
var _open: bool = true

## What was kept for `key`, or null.
func find(key: Variant) -> Variant:
	var found: Variant = _boot.get(key)
	if found != null or _open:
		return found
	_lock.lock()
	found = _late.get(key)
	_lock.unlock()
	return found

## Keeps `value` for `key`: in the table of the boot while it is open, else in the table apart.
func keep(key: Variant, value: Variant) -> void:
	if _open:
		_boot[key] = value
		return
	_lock.lock()
	if _late.size() < ROOM or _late.has(key):
		_late[key] = value
	_lock.unlock()

## Forgets `key`. Only while it is open.
func forget(key: Variant) -> void:
	if _open:
		_boot.erase(key)

## Opens it, with all it kept, what came late too: the main thread is about to compile again.
func open() -> void:
	_lock.lock()
	_boot.merge(_late, true)
	_late = {}
	_lock.unlock()
	_open = true

## Opens it empty.
func wipe() -> void:
	_lock.lock()
	_boot = {}
	_late = {}
	_lock.unlock()
	_open = true

## Closes it: the table of the boot is only read from now on.
func close() -> void:
	_open = false

## Whether it is open.
func is_open() -> bool:
	return _open

## How many keys came late, after it closed: what the boot did not know.
func late() -> int:
	_lock.lock()
	var n: int = _late.size()
	_lock.unlock()
	return n

## The keys that came late, for who asks why.
func late_keys() -> Array:
	_lock.lock()
	var keys: Array = _late.keys()
	_lock.unlock()
	return keys

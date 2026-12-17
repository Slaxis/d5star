# Channel — where code that is no Thing hears events (D5, D7; D27). A Thing never uses a channel: an event finds its
# way through the Things by its route (Event). A channel is for who stands outside them, a screen, a log on disk, a
# test: when an event that went down from a root ends its walk, it is told on the root's channel, named by the root's
# proper name, so a screen hears what happened in a universe with `Channel.of(universe.proper_name)`. A channel is
# asked for by its name, `Channel.of(name)`, and is born the first time someone asks: the class keeps the catalog of
# the named ones, with no autoload.
#
# Two ways to hear. `on_event`, the signal, gives every event of this channel, before anyone else. An ear,
# `subscribe`, hears the events of one id and of its heirs, in the order of its weight, the heaviest first, and the
# same weight in the order the ears came; one may hold it, `e.hold()`, and nobody after it hears it. One callable
# hears an event once, even with two ears that match it (`saque` and `saque.alto`).
#
# The telemetry (D5: "garantir que todos os eventos passando no barramento são visiveis, tipo uma telemetria
# global de eventos de things"): `Channel.tap(callback)` sees every event a Thing sends, once, when its walk ends,
# held or not, with the name of the channel it is told on, before any ear of it; and every event sent on a channel by
# hand. It costs nothing while nobody taps.
#
# A closed channel (`Channel.close(name)`, or the death of the universe whose channel it is) leaves the catalog and
# drops its ears; what is sent on it after that reaches nobody, the telemetry neither. Asking for the name again
# makes a new one. When the game ends, `God` closes them all, `Channel.close_all()` (D24).
#
# A channel holds its ears, and a lambda holds what it uses: a lambda that uses a Thing keeps the Thing alive for
# good, until the channel closes. Subscribe a method instead, which lets its object go: the ear of an object gone is
# dropped the next time its id happens.
#
# A channel hears on the main thread (D34, pf:R22). Inside a tree of Things an event is as it always was, on any
# thread: sent at once, in order, with its answer. What leaves the Things, the ears of a channel, `on_event` and the
# telemetry, is for a screen, a log or a test, and a screen cannot be called on the thread of a composer. So an event
# sent on a thread apart is posted, and the main thread delivers what was posted, in the order it was sent, at
# `Channel.flush()`, which `God` calls each frame; one sent on the main thread is heard at once, as before. A channel
# closed on a thread apart, as the universe that dies there closes its own, closes at the flush too, after what was
# sent before it. Open a channel, subscribe and tap on the main thread: the catalog is under a lock, the ears are
# the main thread's.
extends RefCounted
class_name Channel

# --- Data ---

## Every event that happens here, before any ear: who only reads hears it first, and hears it whole, held or not.
signal on_event(e: Event)

## The id of the ear of every event, whatever its id.
const ANY := &"*"

## Its name in the catalog; empty for a channel made with `Channel.new()`, which no one asks for by name.
var name: StringName = &""
## Whether it was closed: it hears nothing more.
var closed: bool = false

# The catalog of the named channels, and the taps of the telemetry: read and written under the lock (D34).
static var _named: Dictionary = {}
static var _taps: Array[Callable] = []
static var _lock: Mutex = Mutex.new()
# What the threads apart posted, in the order it came: [what, the name of the channel or the channel, the event].
static var _posted: Array = []
const _TOLD: int = 0
const _PUBLISH: int = 1
const _SEND: int = 2
const _DISPATCH: int = 3
const _CLOSE: int = 4

# The ears of each id, a StringName, each list by weight, the heaviest first, then by arrival. A list is never changed in place: a
# new ear, or one that leaves, makes a new list, so an event that is happening goes on with the ears it found.
var _ears: Dictionary = {}
var _arrivals: int = 0

# One ear: what it calls, its weight, or what weighs each event, and when it came.
class Ear extends RefCounted:
	var callback: Callable
	var weight: int
	var weigh: Callable
	var arrival: int

	func _init(to_call: Callable, heavy: int, weighs: Callable, came: int) -> void:
		callback = to_call
		weight = heavy
		weigh = weighs
		arrival = came

	func weight_of(e: Event) -> int:
		return int(weigh.call(e)) if weigh.is_valid() else weight

# --- The catalog ---

## The channel of `channel_name`, born the first time someone asks for it.
static func of(channel_name: StringName) -> Channel:
	_lock.lock()
	var found: Channel = _named.get(channel_name)
	if found == null:
		found = Channel.new()
		found.name = channel_name
		_named[channel_name] = found
	_lock.unlock()
	return found

## The channel of `channel_name` when someone asked for it, else null: a look that makes none.
static func find(channel_name: StringName) -> Channel:
	_lock.lock()
	var found: Channel = _named.get(channel_name)
	_lock.unlock()
	return found

## Whether a channel of `channel_name` is open.
static func has(channel_name: StringName) -> bool:
	return find(channel_name) != null

## Closes the channel of `channel_name`: it leaves the catalog and hears nothing more. On a thread apart it is
## posted: it closes at the flush, after what that thread sent before (D34).
static func close(channel_name: StringName) -> void:
	if _apart():
		_post(_CLOSE, channel_name, null)
		return
	var found: Channel = find(channel_name)
	if found != null:
		found._close()

## Closes every channel and drops the telemetry, and what was posted. The library does it when the game ends (D24,
## sw1:R13), while the classes still stand: what an ear held, as the Thing a lambda uses, dies there, in order, and
## not when Godot takes the classes down, where a Thing that closes its channel finds no `Channel` any more.
static func close_all() -> void:
	_lock.lock()
	var open: Array = _named.values()
	_posted = []
	_lock.unlock()
	for found: Channel in open:
		found._close()
	_lock.lock()
	_taps.clear()
	_lock.unlock()

## The names of the open channels, sorted.
static func names() -> Array[StringName]:
	var out: Array[StringName] = []
	_lock.lock()
	out.assign(_named.keys())
	_lock.unlock()
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out

## Makes `e` happen on the channel of `channel_name`: the telemetry sees it even when no one opened that channel,
## and then its ears hear it, when it is open. On a thread apart it is posted (D34).
static func send(channel_name: StringName, e: Event) -> void:
	if e == null or e.__name__ == "":
		return
	if _apart():
		_post(_SEND, channel_name, e)
		return
	var found: Channel = find(channel_name)
	if found != null:
		found.dispatch(e)
	elif not _taps.is_empty():
		_tell(e, channel_name)

## Tells `e` to the telemetry alone, as happening on `channel_name` (D27): a Thing's event, when it is sent, in the
## order the events are sent. On a thread apart it is posted, when someone taps (D34).
static func told(channel_name: StringName, e: Event) -> void:
	if e == null or e.__name__ == "":
		return
	if _apart():
		_post(_TOLD, channel_name, e)
	elif not _taps.is_empty():
		_tell(e, channel_name)

## Tells `e` to who hears the channel of `channel_name`, `on_event` and the ears, with no telemetry (D27): a Thing's
## event that was not held, when its walk ends, with its marks as they were left. On a thread apart it is posted,
## when that channel is open (D34).
static func publish(channel_name: StringName, e: Event) -> void:
	if e == null or e.__name__ == "":
		return
	if _apart():
		_post(_PUBLISH, channel_name, e)
		return
	var found: Channel = find(channel_name)
	if found == null or found.closed:
		return
	e.channel = channel_name
	found.on_event.emit(e)
	found._deliver(e)

# --- The threads (D34) ---

## Delivers what the threads apart posted, in the order it came: the main thread's. `God` calls it each frame; a
## test, or a tool with no frames, calls it when the thread is done. On a thread apart it does nothing.
static func flush() -> void:
	if _apart():
		return
	_lock.lock()
	var posted: Array = _posted
	if not posted.is_empty():
		_posted = []
	_lock.unlock()
	for one: Array in posted:
		match int(one[0]):
			_TOLD:
				if not _taps.is_empty():
					_tell(one[2] as Event, one[1] as StringName)
			_PUBLISH:
				publish(one[1] as StringName, one[2] as Event)
			_SEND:
				send(one[1] as StringName, one[2] as Event)
			_DISPATCH:
				(one[1] as Channel).dispatch(one[2] as Event)
			_CLOSE:
				close(one[1] as StringName)

## How much is posted, waiting for the flush.
static func pending() -> int:
	_lock.lock()
	var n: int = _posted.size()
	_lock.unlock()
	return n

# Whether who calls is on a thread apart, not the main one.
static func _apart() -> bool:
	return OS.get_thread_caller_id() != OS.get_main_thread_id()

# Posts it for the flush, when someone is there to hear it: the telemetry, when someone taps; the ears, when the
# channel is open; an event sent by hand, either.
static func _post(what: int, to: Variant, e: Event) -> void:
	_lock.lock()
	var open: bool = to is Channel or _named.has(to)
	var tapped: bool = not _taps.is_empty()
	if (what == _TOLD and tapped) or (what == _SEND and (open or tapped)) or (what != _TOLD and what != _SEND and open):
		_posted.append([what, to, e])
	_lock.unlock()

# --- The telemetry ---

## Sees every event of every channel, `callback(e: Event, channel: StringName)`, before any ear, held or not.
static func tap(callback: Callable) -> void:
	_lock.lock()
	if not _taps.has(callback):
		_taps.append(callback)
	_lock.unlock()

## Stops seeing.
static func untap(callback: Callable) -> void:
	_lock.lock()
	_taps.erase(callback)
	_lock.unlock()

# --- An ear ---

## Hears the events of `id` and of its heirs, `callback(e: Event)`: an ear of `attack` hears `attack.melee`. `ANY`
## hears every event. The heavier, the sooner it hears; the same weight, in the order the ears came. `weigh`, when
## given, weighs each event in the place of `weight` (D18). A whole id, `event.attack`, is heard by its name. A
## closed channel takes no ear.
func subscribe(id: StringName, callback: Callable, weight: int = 0, weigh: Callable = Callable()) -> void:
	if closed:
		return
	var key: StringName = _key(id)
	var ears: Array = (_ears.get(key, []) as Array).duplicate()
	var at: int = ears.size()
	while at > 0 and (ears[at - 1] as Ear).weight < weight:
		at -= 1
	ears.insert(at, Ear.new(callback, weight, weigh, _arrivals))
	_arrivals += 1
	_ears[key] = ears

## The ear of `callback` stops hearing `id`.
func unsubscribe(id: StringName, callback: Callable) -> void:
	var key: StringName = _key(id)
	if not _ears.has(key):
		return
	var kept: Array = []
	for ear: Ear in _ears[key]:
		if ear.callback != callback:
			kept.append(ear)
	if kept.is_empty():
		_ears.erase(key)
	else:
		_ears[key] = kept

## Makes `e` happen here: the telemetry and `on_event` first, then each ear of its id, of the ids it inherits and
## of `ANY`, by weight, until one holds it. A closed channel lets it go by.
func dispatch(e: Event) -> void:
	if closed or e == null or e.__name__ == "":
		return
	if _apart():
		_post(_DISPATCH, self, e)
		return
	e.channel = name
	if not _taps.is_empty():
		_tell(e, name)
	on_event.emit(e)
	_deliver(e)

# --- Library ---

func _deliver(e: Event) -> void:
	if _ears.is_empty():
		return
	var gone: Array[Ear] = []
	for ear: Ear in _ears_of(e):
		if not ear.callback.is_valid():
			gone.append(ear)
			continue
		ear.callback.call(e)
		if e.held:
			break
	for ear: Ear in gone:
		_drop(ear)

static func _tell(e: Event, channel_name: StringName) -> void:
	for tap_callback: Callable in _taps.duplicate():
		if tap_callback.is_valid():
			tap_callback.call(e, channel_name)

# Its ears are let go last, out of it already: one of them may hold the Thing whose channel this is, which closes
# it again as it dies.
func _close() -> void:
	if closed:
		return
	closed = true
	_lock.lock()
	if name != &"" and _named.get(name) == self:
		_named.erase(name)
	_lock.unlock()
	var held: Dictionary = _ears
	_ears = {}
	held.clear()

# The ears that hear `e`, by weight, then by arrival, each callable once. One list, as it is kept; several, the
# lists of its lineage and of `ANY`, merged. A weight that weighs each event is asked here.
func _ears_of(e: Event) -> Array:
	var any: Variant = _ears.get(ANY)
	if any != null and _ears.size() == 1:
		return _weighed(any as Array, e)
	var found: Array = []
	var lists: int = 0
	for id: StringName in e._names_up():
		var ears: Variant = _ears.get(id)
		if ears != null:
			found = ears as Array if lists == 0 else found + (ears as Array)
			lists += 1
	if any != null:
		found = any as Array if lists == 0 else found + (any as Array)
		lists += 1
	return _once(_weighed(found, e)) if lists > 1 else _weighed(found, e)

# Each callable once, at the first of its ears in the order given.
static func _once(ears: Array) -> Array:
	var seen: Array[Callable] = []
	var out: Array = []
	for ear: Ear in ears:
		if not seen.has(ear.callback):
			seen.append(ear.callback)
			out.append(ear)
	return out

# The ears by the weight each gives `e`, the heaviest first, then by arrival; as they are when one ear is all, or
# every ear weighs the same and they came in order.
static func _weighed(ears: Array, e: Event) -> Array:
	if ears.size() < 2:
		return ears
	var weights: Dictionary = {}
	var first: int = (ears[0] as Ear).weight_of(e)
	var same: bool = true
	var ordered: bool = true
	var last: int = -1
	for ear: Ear in ears:
		var w: int = ear.weight_of(e)
		weights[ear] = w
		same = same and w == first
		ordered = ordered and ear.arrival > last
		last = ear.arrival
	if same and ordered:
		return ears
	var out: Array = ears.duplicate()
	out.sort_custom(func(a: Ear, b: Ear) -> bool:
		var wa: int = weights[a]
		var wb: int = weights[b]
		return wa > wb or (wa == wb and a.arrival < b.arrival))
	return out

# An ear whose object is gone leaves every list it is in.
func _drop(ear: Ear) -> void:
	for key: StringName in _ears.keys():
		if (_ears[key] as Array).has(ear):
			var kept: Array = (_ears[key] as Array).duplicate()
			kept.erase(ear)
			if kept.is_empty():
				_ears.erase(key)
			else:
				_ears[key] = kept

static func _key(id: StringName) -> StringName:
	return id if id == ANY else StringName(Thing.name_of(String(id)))

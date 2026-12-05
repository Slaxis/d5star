# Channel — where events happen (D5, D7: "Channel", in the place of the Bus, the Air and the Radio). A channel is
# asked for by its name, `Channel.of(name)`, and is born the first time someone asks: the class keeps the catalog
# of the named ones, with no autoload, so the channel sits under the Thing and above nothing (the layer 0.1). Every
# Thing has its own, by its proper name (`Thing.proper_name`, D6), where its mechanics hear what is sent to it; a group
# of Things shares a public one, a table's space; and the world is the one named `air`, where a Thing on no space
# sends.
#
# Two ways to hear. `on_event`, the signal, gives every event of this channel, before anyone else, to whoever only
# reads: a log, a record, a screen. An ear, `subscribe`, hears the events of one id and of its heirs, in the order
# of its weight, the heaviest first, and the same weight in the order the ears came (D18); an ear may change the
# marks of the event, or hold it, `e.hold()`, and nobody after it hears it, as a handler of Caves of Qud that
# returns false. The weight is a number, or a callable that weighs each event, `weigh.call(e) -> int`, asked every
# time the event happens. One callable hears an event once, even with two ears that match it (`saque` and
# `saque.alto`). `relay(e)` delivers an event to the ears again, with no telemetry and with the channel it came by:
# a Thing passes on to its own channel what it hears in its space (D18, the mind).
#
# The telemetry (D5: "garantir que todos os eventos passando no barramento são visiveis, tipo uma telemetria
# global de eventos de things"): `Channel.tap(callback)` sees every event of every channel, named or not, before
# any ear, held or not, with the name of the channel it happens on. It costs nothing while nobody taps.
#
# A closed channel (`Channel.close(name)`, or the death of the Thing whose channel it is) leaves the catalog and
# drops its ears; what is sent on it after that reaches nobody, the telemetry neither. Asking for the name again
# makes a new one. When the game ends, `God` closes them all, `Channel.close_all()` (D24).
#
# A channel holds its ears, and a lambda holds what it uses: a lambda that uses a Thing, subscribed on that
# Thing's channel, keeps the Thing alive for good, until the channel closes. Subscribe a method instead
# (`mechanic._received`), which lets its object go: the ear of an object gone is dropped the next time its id happens.
extends RefCounted
class_name Channel

# --- Data ---

## Every event that happens here, before any ear: who only reads hears it first, and hears it whole, held or not.
signal on_event(e: Event)

## The id of the ear of every event, whatever its id.
const ANY := &"*"
## The world: the channel a Thing on no space sends in.
const AIR := &"air"
## What a Thing that opens a space for its group adds to its own name to name it: `quadra#1/space`.
const SPACE := "/space"

## Its name in the catalog; empty for a channel made with `Channel.new()`, which no one asks for by name.
var name: StringName = &""
## Whether it was closed: it hears nothing more.
var closed: bool = false

# The catalog of the named channels, and the taps of the telemetry.
static var _named: Dictionary = {}
static var _taps: Array[Callable] = []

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
	var found: Channel = _named.get(channel_name)
	if found == null:
		found = Channel.new()
		found.name = channel_name
		_named[channel_name] = found
	return found

## The channel of `channel_name` when someone asked for it, else null: a look that makes none.
static func find(channel_name: StringName) -> Channel:
	return _named.get(channel_name)

## Whether a channel of `channel_name` is open.
static func has(channel_name: StringName) -> bool:
	return _named.has(channel_name)

## Closes the channel of `channel_name`: it leaves the catalog and hears nothing more.
static func close(channel_name: StringName) -> void:
	var found: Channel = _named.get(channel_name)
	if found != null:
		found._close()

## Closes every channel and drops the telemetry. The library does it when the game ends (D24, sw1:R13), while the
## classes still stand: what an ear held, as the Thing a lambda uses, dies there, in order, and not when Godot takes
## the classes down, where a Thing that closes its channel finds no `Channel` any more.
static func close_all() -> void:
	for found: Channel in _named.values():
		found._close()
	_taps.clear()

## The names of the open channels, sorted.
static func names() -> Array[StringName]:
	var out: Array[StringName] = []
	out.assign(_named.keys())
	out.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	return out

## Makes `e` happen on the channel of `channel_name`: the telemetry sees it even when no one opened that channel,
## and then its ears hear it, when it is open.
static func send(channel_name: StringName, e: Event) -> void:
	if e == null or e.thing_id == "":
		return
	var found: Channel = _named.get(channel_name)
	if found != null:
		found.dispatch(e)
	elif not _taps.is_empty():
		_tell(e, channel_name)

# --- The telemetry ---

## Sees every event of every channel, `callback(e: Event, channel: StringName)`, before any ear, held or not.
static func tap(callback: Callable) -> void:
	if not _taps.has(callback):
		_taps.append(callback)

## Stops seeing.
static func untap(callback: Callable) -> void:
	_taps.erase(callback)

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
	if closed or e == null or e.thing_id == "":
		return
	e.channel = name
	if not _taps.is_empty():
		_tell(e, name)
	on_event.emit(e)
	_deliver(e)

## Delivers `e` to the ears here again, by weight, until one holds it: no telemetry, no `on_event`, and `e.channel`
## stays the channel it came by. What a Thing does with what it hears in its space, for its mechanics (D18).
func relay(e: Event) -> void:
	if closed or e == null or e.thing_id == "":
		return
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
	if name != &"" and _named.get(name) == self:
		_named.erase(name)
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
	for id: StringName in e.lineage():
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

# Mechanic — a Thing that plugs into another Thing and gives it a behavior
# (J188: "Mechanic -> Thing pq a Mechanic pode ter estado"). It is inherited
# like any Thing: same catalog, same ancestor chain, same ThingVariant merge.
#
# Writing a mechanic (J189) is writing its JSON and, when it does something,
# its `<id>.gd`, a script that extends Mechanic and overrides the hooks below,
# and only them; the boot warns of a hook that does not exist and of a method
# of the library a script overrides.
#
#   {
#     "id": "mechanic.armor",
#     "priority": 10,              lower hears sooner; 0 when it says none
#     "listens": ["event.attack", "event.dawn"],   what it hears (D10b)
#     "on": ["radio.global"],      public channels it hears them on too
#     "armor": 2
#   }
#
#   extends Mechanic
#   func _on_received(e: Event) -> void:
#       e.data["damage"] = maxi(0, int(e.data["damage"]) - int(attr("armor")))
#
# A mechanic acts directly only on its Thing, `host`; to reach another
# Thing it sends (D10c): `send_to(thing, id, marks)`, directed, or
# `send(id, marks, about)`, a fact in public, which the other's mechanics
# hear. Both speak as its Thing.
#
# What it hears is one list, `listens` (D10b), read when it plugs in: a name
# catches its heirs, `attack` hears `attack.melee`. It hears each event once,
# where the event passes first: on its Thing's own channel what is addressed
# to its Thing, a thought or a fact about it, before the fact happens in the
# space, when it may change `e.data` or `e.hold()` it; on the space of its
# Thing every other. `on` names public channels it also hears them on; and a
# mechanic that listens writes `_on_received`, or the boot warns.
#
# Lightweight RefCounted: no scene tree, no _process, and no channel of its
# own: it hears on the channel of its Thing and watches its Thing's space, so
# many mechanics per Thing are cheap. The Thing
# owns its mechanics and a mechanic only points back weakly, so dropping the
# last reference to a Thing frees the Thing and its mechanics with no detach.
# A mechanic someone else still holds can outlive its Thing: `host` just
# reads null from then on.
extends Thing
class_name Mechanic

# --- Data ---

# What it read of its data when it plugged in: its priority, the names it
# listens to, and the public channels it listens on too.
var _priority: int = 0
var _listens: Array[StringName] = []
var _on: Array[StringName] = []
# The space it listens on, while it listens.
var _watching: StringName = &""
# The instance id of the last event it heard: it hears an event once (D10b).
var _last_heard: int = 0
# The table it plays on, kept for one epoch (D16): `table()`.
var _table: WeakRef = null
var _table_epoch: int = -1

# --- Hooks: override these, and only these ---

## Runs once it plugs into its Thing, `host` already set.
func _on_attach() -> void:
	pass

## Runs once before it leaves its Thing, `host` still set.
func _on_detach() -> void:
	pass

## The one hook (D10a): every event it listens to, once, by priority,
## `e.channel` the channel it came by: its Thing's own channel for what is
## addressed to its Thing, before the space, when it may change `e.data` or
## `e.hold()` it; the space, or a channel of `on`, for the rest. `e.hold()`
## stops it: the mechanics after this one do not hear it.
func _on_received(_e: Event) -> void:
	pass

# --- Tools ---

## What a field of it reads: its own value and effects, with the effects that
## reach its Thing over them, where they name it or a mechanic it inherits
## from: `"mods": { "mechanic.birth": { "max": "-1" } }`.
func attribute(key: String, default_value: Variant = null) -> Variant:
	var value: Variant = super(key, default_value)
	var t: Thing = host
	if t == null:
		return value
	var union: Effect = t.effect()
	return value if union == null else format_attr(union.over_mechanic(lineage(), key, value))

## Whether an effect that reaches its Thing blocks it: a mechanic blocked hears
## nothing.
func is_blocked() -> bool:
	var t: Thing = host
	return t != null and t.blocked(thing_id if ancestor == "" else ancestor + ID_DOT + thing_id)

## The table its Thing plays on: the first Table up its hosts, its Thing
## included; null when it plays on none. Kept until a Thing goes in or out
## of another (`Effect.epoch`, D16), and pointed to weakly, as a host is.
func table() -> Table:
	if _table_epoch == Effect.epoch:
		return null if _table == null else _table.get_ref() as Table
	var at: Thing = host
	var seen: int = 0
	while at != null and seen < 64 and not at is Table:
		at = at.host
		seen += 1
	var found: Table = at as Table if at is Table else null
	_table = null if found == null else weakref(found)
	_table_epoch = Effect.epoch
	return found

## Both sides throw the dice of its table, with the table's rng: the margin is
## the actor's, and a tie goes to who resists. Null, after saying so, when its
## Thing plays on no table.
func versus(actor: int, resister: int) -> D5.Outcome:
	var at: Table = table()
	if at == null or at.dice == null:
		push_warning("Mechanic.versus: %s plays on no table." % thing_id)
		return null
	return at.dice.versus(actor, resister, at.rng)

## `base` and a throw of the dice of its table against a fixed `difficulty`.
## Null, after saying so, when its Thing plays on no table.
func against(base: int, difficulty: int) -> D5.Outcome:
	var at: Table = table()
	if at == null or at.dice == null:
		push_warning("Mechanic.against: %s plays on no table." % thing_id)
		return null
	return at.dice.against(base, difficulty, at.rng)

## Its Thing sends it to `thing`, directed (`Thing.send_to`). With no Thing,
## it sends as a Thing of its own.
func send_to(thing: Thing, id: String, marks: Dictionary = {}) -> Event:
	var t: Thing = host
	return super(thing, id, marks) if t == null else t.send_to(thing, id, marks)

## Its Thing sends it in public, in its Thing's space (`Thing.send`). With no
## Thing, it sends as a Thing of its own.
func send(id: String, marks: Dictionary = {}, about: Thing = null) -> Event:
	var t: Thing = host
	return super(id, marks, about) if t == null else t.send(id, marks, about)

## Plugs it into `t`, its host already: it listens on the channel of `t`, on
## its space and on its `on`, then its `_on_attach` runs. Called by
## `Thing.add`.
func attach(t: Thing) -> void:
	if t == null:
		return
	_read_ears()
	if not _listens.is_empty():
		_subscribe(t.own_channel())
		for named: StringName in _on:
			_subscribe(Channel.of(named))
	_watch()
	_attached()
	_on_attach()

## Unplugs it from its host: its `_on_detach` runs, then it hears the host no
## more. Harmless when its host is gone. Called by `Thing.remove`, before the
## host lets it go.
func detach() -> void:
	var t: Thing = host
	if t == null:
		return
	_on_detach()
	_detaching()
	_unwatch()
	if t.has_own_channel():
		_unsubscribe(Channel.find(t.proper_name))
	for named: StringName in _on:
		_unsubscribe(Channel.find(named))

# --- Library ---

# Whether it joins `t` when plugged in; an Effect may refuse, by its `stack`.
func _joins(_t: Thing) -> bool:
	return true

# What the library does when it plugs in, before `_on_attach`, and when it
# leaves, after `_on_detach`; an Effect lends and counts here.
func _attached() -> void:
	pass

func _detaching() -> void:
	pass

# An event on its way to the hook: once, where it passes first, unless an
# effect blocks it.
func _received(e: Event) -> void:
	var id: int = e.get_instance_id()
	if id == _last_heard:
		return
	_last_heard = id
	if not is_blocked():
		_on_received(e)

func _read_ears() -> void:
	_priority = int(data.get("priority", 0))
	_listens = _names(data.get("listens", []))
	_on.clear()
	var named: Variant = data.get("on", [])
	for one: Variant in (named as Array if named is Array else [named]):
		if String(one).strip_edges() != "":
			_on.append(StringName(String(one).strip_edges()))

func _subscribe(on: Channel) -> void:
	for id: StringName in _listens:
		on.subscribe(id, _received, _priority)

func _unsubscribe(on: Channel) -> void:
	if on == null:
		return
	for id: StringName in _listens:
		on.unsubscribe(id, _received)

# Listens on the space of its Thing, the public channel of its group or the
# air.
func _watch() -> void:
	var t: Thing = host
	if t == null or _listens.is_empty():
		return
	_unwatch()
	_watching = t.space
	_subscribe(Channel.of(_watching))

func _unwatch() -> void:
	if _watching == &"":
		return
	_unsubscribe(Channel.find(_watching))
	_watching = &""

# The names of a list of ids, as the channels keep them: `attack` for
# `event.attack`.
static func _names(listed: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if listed is Array:
		for one: Variant in (listed as Array):
			var name: String = Thing.name_of(String(one))
			if name != "":
				out.append(StringName(name))
	elif listed is String and String(listed) != "":
		out.append(StringName(Thing.name_of(String(listed))))
	return out

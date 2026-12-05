# Mechanic — a Thing that plugs into another Thing and gives it a behavior
# (J188: "Mechanic -> Thing pq a Mechanic pode ter estado"). It is inherited
# like any Thing: same catalog, same ancestor chain, same Species merge.
#
# Writing a mechanic (J189) is writing its JSON and, when it does something,
# its `<id>.gd`, a script that extends Mechanic and overrides the hooks below,
# and only them; the boot warns of a hook that does not exist and of a method
# of the library a script overrides.
#
#   {
#     "id": "Mechanic.armor",
#     "listens": ["event.attack", "event.dawn"],   what it hears (D10b)
#     "order": { "event.attack": 10 },   its place for each, among the Things
#                                  inside its host (D27): 0 the next, 100 the
#                                  farthest; 0 when unsaid, or what `"*"` says
#     "armor": 2
#   }
#
#   extends Mechanic
#   func _on_received(e: Event) -> void:
#       e.data["damage"] = maxi(0, int(e.data["damage"]) - int(attr("armor")))
#
# A mechanic acts directly only on its Thing, `host`; to reach another
# Thing it sends, `send(id, marks, about)`, as its Thing, and the event finds
# its way (D27).
#
# What it hears is one list, `listens` (D10b), read when it plugs in: a name
# catches its heirs, `attack` hears `attack.melee`. It hears only what reaches
# its Thing and goes down to it (D27, "eu deveria só ouvir meu host"): the
# Things inside a host hear in the order the host gave them (`priority`, then
# `order`, then as declared), and each may change `e.data`, `e.hold()` it, or
# send it on, `e.now(thing)` or `e.later(thing)`. A mechanic that listens
# writes `_on_received`, or the boot warns.
#
# A mechanic of `route`, written in an event's `route`, writes `_on_sent`
# instead: where the event starts (Mechanic.route).
#
# Lightweight RefCounted: no scene tree, no _process, and no channel, so many
# mechanics per Thing are cheap. The Thing
# owns its mechanics and a mechanic only points back weakly, so dropping the
# last reference to a Thing frees the Thing and its mechanics with no detach.
# A mechanic someone else still holds can outlive its Thing: `host` just
# reads null from then on.
extends Thing
class_name Mechanic

# --- Data ---

# The universe it is in, kept for one epoch (D16): `universe()`.
var _universe: WeakRef = null
var _universe_epoch: int = -1

# --- Hooks: override these, and only these ---

## Runs once it plugs into its Thing, `host` already set.
func _on_attach() -> void:
	pass

## Runs once before it leaves its Thing, `host` still set.
func _on_detach() -> void:
	pass

## The one hook (D10a): every event it listens to that reaches its Thing, once,
## in its place among the Things inside its Thing (D27). It may change
## `e.data`, send it on, `e.now(thing)` or `e.later(thing)`, or stop it,
## `e.hold()`: nobody after it hears it.
func _on_received(_e: Event) -> void:
	pass

## The hook of a mechanic of `route` (D27): an event it starts was sent; it
## puts where the event starts in its route, `e.later(thing)`.
func _on_sent(_e: Event) -> void:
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
	if union == null:
		return value
	var kind: Species = species_of(key)
	var over: Variant = union.over_mechanic(lineage(), key, value)
	return format_attr(over if kind == null else kind.settle(over))

## Whether an effect that reaches its Thing blocks it: a mechanic blocked hears
## nothing.
func is_blocked() -> bool:
	var t: Thing = host
	return t != null and t.blocked(thing_id if ancestor == "" else ancestor + ID_DOT + thing_id)

## The universe its Thing is in: the first Universe up its hosts, its Thing
## included; null when it is in none (D11a). Kept until a Thing goes in or out
## of another (`Effect.epoch`, D16), and pointed to weakly, as a host is.
func universe() -> Universe:
	if _universe_epoch == Effect.epoch:
		return null if _universe == null else _universe.get_ref() as Universe
	var at: Thing = host
	var seen: int = 0
	while at != null and seen < 64 and not at is Universe:
		at = at.host
		seen += 1
	var found: Universe = at as Universe if at is Universe else null
	_universe = null if found == null else weakref(found)
	_universe_epoch = Effect.epoch
	return found

## Its Thing sends it (`Thing.send`). With no Thing, it sends as a Thing of its
## own.
func send(id: String, marks: Dictionary = {}, about: Thing = null) -> Event:
	var t: Thing = host
	return super(id, marks, about) if t == null else t.send(id, marks, about)

## Plugs it into `t`, its host already: it reads what it listens to, then its
## `_on_attach` runs. Called by `Thing.add`.
func attach(t: Thing) -> void:
	if t == null:
		return
	_read_ears()
	_attached()
	_on_attach()

## Unplugs it from its host: its `_on_detach` runs. Harmless when its host is
## gone. Called by `Thing.remove`, before the host lets it go.
func detach() -> void:
	var t: Thing = host
	if t == null:
		return
	_on_detach()
	_detaching()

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

# An event that reached it, on its way to the hook, unless an effect blocks it.
func _hear(e: Event) -> void:
	if listens_to(e) and not is_blocked():
		_on_received(e)

# Event — what a Thing sends, and the Thing that carries it (J189). A Thing
# sends with one verb, `send(id, marks, about)`, and the event finds its own
# way (D27, sw1:R9): it carries a list of addresses, its route, and walks it at
# once, inside `send`.
#
#   - Where it starts is its definition's `route`, the mechanics of `route`
#     that fill it, in order (Mechanic.route): by default its definition, where
#     its effect lands, then the root of the sender's tree. `Mechanic.route.other`
#     puts its target first, as a Caves of Qud handler that may return false.
#   - From each Thing it reaches, that Thing hears it, when it listens, and the
#     Things inside it that listen go in front of the route, by `priority`,
#     then `order`, then as declared: a Thing and what is inside it hear
#     before the next Thing of its host.
#   - Who hears it may change its marks, send it on, `now(thing)`, next, or
#     `later(thing)`, last, or stop it, `hold()`. It reaches each Thing once,
#     and goes nowhere nothing listens.
#   - It reaches who is still, at its turn, in a tree it went in by (D72,
#     D81): one taken out before its turn, alone or inside a Thing that left,
#     does not hear; one moved inside the tree hears, once, where it is now.
#     Sent on to, `now` or `later`, a Thing hears wherever it is.
#   - It goes into no Thing that is going, `self_destruct`, nor into what is
#     inside one (D81): only the event that tells that going does.
#   - The telemetry sees it when it is sent, in the order the events are sent.
#     When the walk ends, a fact that went down from a root is told on the
#     root's channel, `Channel.of(root.proper_name)`, where a screen hears
#     what happened in a universe; a held one is not.
#
#   { "id": "Event.attack", "route": ["Mechanic.route.other", "Mechanic.route"] }
#
# An event is a Thing: its id says what happened, `event.born`, or a word of
# before such as `leader_died`; its data are its marks, the values its text
# fills; `source` is the Thing that made it happen, and `target` the one it is
# about. Whoever hears an event hears its heirs too: `attack` hears
# `attack.melee`.
#
# An event of the content, a Thing whose chain goes up to the native `event`,
# is its definition, one per id, and each time it happens points to it:
#
#   {
#     "id": "Event.heatwave",
#     "text": { "pt": "Calorão em {region}.", "en": "Heatwave in {region}." },
#     "effect": { "on": "region", "turns": 4, "mods": { "housing": "*0.75" } },
#     "has": ["mechanic.panic"]
#   }
#
# Its marks are declared as the fields of any Thing are (D12b, "evento é
# basicamente uma thing de campos"), in `fields`:
#
#   { "id": "Event.chegada", "fields": { "lado": "text", "y": "int", "bola": "thing" } }
#
# The boot warns of a `{mark}` of its text or an `effect.on` it does not declare
# (FieldValidator); and the first time a mark is sent that its definition does
# not declare, or that is not of its Field, it warns, once.
#
# `told()` is its text with the marks filled. When the walk reaches its
# definition, its effect lands, an Effect written inline or the id of one, on
# `on`: the target, the default, the source, or the Thing a mark holds; then
# the mechanics of the definition hear it, in `_on_received`, in order.
#
# An event lives while someone holds it: GDScript frees it the moment the last
# one lets go, so there is no pool to fill, as Caves of Qud keeps against the
# pauses of its collector. Nothing keeps one that nobody heard, and its route
# is empty once it is walked, so an event someone keeps holds no Thing of the
# way.
extends Thing
class_name Event

## The native at the root of every event of the content.
const NATIVE := "Event"
## The field of a definition that says where it starts: mechanics of `route`.
const ROUTE := "route"

# The marks already looked at, by the id as it was sent, then by the mark: each
# is warned of once, for the Fields known (D12b).
static var _looked: Dictionary = {}
static var _looked_epoch: int = -1
# One thread at a time reads and writes them (D28): a mark is warned of once,
# whichever thread sends it first.
static var _looked_lock: Mutex = Mutex.new()

# --- Data ---

## The Thing that made it happen: the Thing of the mechanic that sent
## it, or the Thing that thought it.
var source: Thing = null
## The Thing it is about; null for a fact about nobody, such as a phase of the
## match.
var target: Thing = null
## Whether someone held it: nobody after them hears it, and it does not land.
var held: bool = false
## The channel it is told on, for who hears a channel (a screen): the proper
## name of the root it went down from.
var channel: StringName = &""

# The Things it is still to reach, the next last: read it with `route()`.
var _ahead: Array[Thing] = []
# The Things it went in by, each sent on to, `now` or `later`.
var _entered: Array[Thing] = []
# The top of the tree of the first of them, and the changes it had counted
# (D33) when the walk listed what is inside its first Thing, -1 until then:
# while it counts no other, nothing came into that tree or left it, and every
# Thing ahead is where the walk found it, for one comparison (D81).
var _top: Thing = null
var _top_at: int = -1
# Whether the walk asks of each Thing ahead where it is: that tree counted
# another change, or the event went in by a second tree.
var _ask: bool = false
# The Thing whose going it tells (D81), the one going Thing it goes into.
var _exit_of: Thing = null
# The Things it reached, each once.
var _reached: Dictionary = {}
# The root it went down from, the first one, whose channel tells it.
var _from_root: Thing = null
# Its definition, while it is sent.
var _defined: Thing = null
# The place each Thing took for it (D27), asked once on its walk.
var _place_of: Dictionary = {}

# --- Tools ---

## An event that has not happened yet. Its qualname is the one its id finds
## (D60), `Event.born` for `born`; an id no module wrote stays as it was sent.
static func make(id: String, marks: Dictionary = {}, from: Thing = null, about: Thing = null) -> Event:
	var made := Event.new()
	made.__qualname__ = catalog.qualname_of(id) if catalog != null else id
	made.data = marks
	made.source = from
	made.target = about
	if not marks.is_empty():
		for line: String in warn_marks(id, made):
			push_warning(line)
	return made

## What is wrong with the marks of `e`, sent as `id`, that was not said before:
## a mark its definition does not declare, or one of another Field, each
## once. Its definition declares no Field: nothing.
static func warn_marks(id: String, e: Event) -> Array[String]:
	var fresh: Dictionary = {}
	_looked_lock.lock()
	if _looked_epoch != Field.epoch:
		_looked.clear()
		_looked_epoch = Field.epoch
	var seen: Variant = _looked.get(id)
	if seen == null:
		seen = {}
		_looked[id] = seen
	for mark: Variant in e.data:
		if not (seen as Dictionary).has(mark):
			(seen as Dictionary)[mark] = true
			fresh[mark] = e.data[mark]
	_looked_lock.unlock()
	if fresh.is_empty():
		return [] as Array[String]
	return marks_wrong(e, fresh)

## What is wrong with `marks` of `e` by the Field its definition declares,
## one line each; nothing when it declares none.
static func marks_wrong(e: Event, marks: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var defined: Thing = e.definition()
	if defined == null or not defined.data.get(Field.KEY) is Dictionary:
		return out
	for mark: Variant in marks:
		var kind: Field = defined.field_of(String(mark))
		if kind == null:
			out.append("Event '%s': the mark '%s' is not declared in its fields" % [defined.__name__, mark])
		elif marks[mark] != null and not kind.fits(marks[mark]):
			out.append("Event '%s': the mark '%s' is %s, which is no %s" % [defined.__name__, mark, _shown(marks[mark]), kind.__name__])
	return out

## Stops the event where it is: nobody after hears it, and it does not land.
## Its route empties.
func hold() -> void:
	held = true
	_ahead.clear()

## Sends it on to `thing` next, before every Thing still ahead (D27), when
## `thing` or a Thing inside it listens to it and it has not reached `thing`.
func now(thing: Thing) -> void:
	_mark_root(thing)
	if _goes(thing) and _enter(thing):
		_ahead.append(thing)

## Sends it on to `thing` last, after every Thing still ahead (D27), when
## `thing` or a Thing inside it listens to it.
func later(thing: Thing) -> void:
	_mark_root(thing)
	if _goes(thing) and _enter(thing):
		_ahead.push_front(thing)

## The Things it is still to reach, the next first.
func route() -> Array[Thing]:
	var out: Array[Thing] = _ahead.duplicate()
	out.reverse()
	return out

## The root of the tree of the Thing that sent it, else of the Thing it is
## about: the universe it plays in, or the Thing itself when it is in none.
func root() -> Thing:
	var from: Thing = source if source != null else target
	return null if from == null else from.top()

# Its name and the names it inherits, the closest first, up to `event`; only
# its name when it is no event of the content, as the facts of before. Shared:
# read it, never change it.
func _names_up() -> Array[StringName]:
	if _lineage_id != __qualname__:
		_lineage = catalog.lineage(__qualname__, NATIVE)
		_lineage_id = __qualname__
	return _lineage

## The Thing of the content that defines it, shared by every time it happens;
## null for a fact of before.
func definition() -> Thing:
	return catalog.definition(__qualname__)

## Its text, in the language of the game, with each mark in its place: a Thing
## by its name, anything else as it reads. "" when it has no text.
func told() -> String:
	var defined: Thing = definition()
	if defined == null or not defined.data.has("text"):
		return ""
	var shown: Dictionary = {}
	for mark: Variant in data:
		var value: Variant = data[mark]
		if value is Thing:
			var named: Thing = value as Thing
			shown[mark] = named.text("name", named.__name__) if named.data.has("name") else named.__name__
		else:
			shown[mark] = value
	return Lang.format(defined.text("text"), shown)

# --- Library ---

# Sends it (D27): its route fills, by the mechanics of `route` of its
# definition, or else its definition and then the root; then it walks it; then
# it is told on the channel of the root it went down from.
func _send() -> void:
	var defined: Thing = definition()
	_defined = defined
	var starts: Array = _starts(defined)
	if starts.is_empty():
		later(defined)
		later(root())
	else:
		for start: Variant in starts:
			(start as Mechanic)._on_sent(self)
	var told_on: Thing = _from_root
	if told_on == null:
		told_on = target if target != null else source
	channel = told_on.proper_name if told_on != null else &""
	if channel != &"":
		Channel.told(channel, self)
	_walk(defined)
	_ahead.clear()
	_entered.clear()
	_top = null
	_top_at = -1
	_ask = false
	_exit_of = null
	_reached.clear()
	_place_of.clear()
	_defined = null
	if channel != &"" and not held:
		Channel.publish(channel, self)

# Walks the route: each Thing it reaches hears it, after the Things inside it
# that listen go in front; its definition, when reached, is where it lands. A
# Thing ahead that is in no tree it went in by any more is not reached (D72,
# D81).
func _walk(defined: Thing) -> void:
	while not _ahead.is_empty() and not held:
		var at: Thing = _ahead.pop_back()
		if at == null or _reached.has(at):
			continue
		if at != defined and (_ask or _top.changes != _top_at):
			if _top_at < 0 and not _ask:
				_top_at = _top.changes
			else:
				_ask = true
			if not _under(at):
				continue
		_reached[at] = true
		if at == defined:
			_land(defined)
			continue
		var below: Array[Thing] = at._ordered_has(self)
		for n: int in range(below.size() - 1, -1, -1):
			if not _reached.has(below[n]):
				_ahead.append(below[n])
		at._hear(self)

# Goes in by `thing`, sent on to, and keeps the top of its tree: its definition
# is in no tree. Whether it went in: not into a Thing that is going, nor into
# one inside it (D81), but for the event that tells that going.
func _enter(thing: Thing) -> bool:
	if thing == _defined:
		return true
	var top: Thing = thing
	var seen: int = 0
	while seen < 256:
		if top.destructing and top != _exit_of:
			return false
		var above: Thing = top.host
		if above == null:
			break
		top = above
		seen += 1
	if _top == null:
		_top = top
	elif top != _top:
		_ask = true
	if not _entered.has(thing):
		_entered.append(thing)
	return true

# Whether `at`, at its turn, is one of the Things it went in by, or is inside
# one, and neither is going nor is inside a Thing that is (D81), but for the
# event that tells that going.
func _under(at: Thing) -> bool:
	var up: Thing = at
	var inside: bool = false
	var seen: int = 0
	while up != null and seen < 256:
		if up.destructing and up != _exit_of:
			return false
		inside = inside or _entered.has(up)
		up = up.host
		seen += 1
	return inside

# A root put in its route is the one it is told on, the first, even when nothing
# in it listens: a screen hears the universe on its channel.
func _mark_root(thing: Thing) -> void:
	if _from_root == null and thing != null and thing != _defined and thing.host == null:
		_from_root = thing

# Whether it goes to `thing`: a Thing it has not reached, where something
# listens to it; its definition, always, until it is reached.
func _goes(thing: Thing) -> bool:
	if thing == null or _reached.has(thing):
		return false
	if thing == _defined:
		return true
	return thing.hears_below(self)

# The mechanics of `route` of its definition, made once for each definition and
# kept on it: they keep no state of an event.
static func _starts(defined: Thing) -> Array:
	if defined == null or not defined.data.has(ROUTE):
		return []
	if defined.has_meta(ROUTE):
		return defined.get_meta(ROUTE) as Array
	var made: Array = []
	var listed: Variant = defined.data[ROUTE]
	for one: Variant in (listed as Array if listed is Array else [listed]):
		var start: Variant = Thing.catalog.create(Thing.name_of(String(one))) if Thing.catalog != null else null
		if start is Mechanic:
			made.append(start)
	defined.set_meta(ROUTE, made)
	return made

func _land(defined: Thing) -> void:
	var written: Variant = defined.data.get("effect")
	if written != null:
		var on: String = String((written as Dictionary).get("on", "target")) if written is Dictionary else "target"
		var lands_on: Thing = _thing_at(on)
		var made: Effect = _effect(written, defined)
		if lands_on != null and made != null:
			lands_on.add(made)
	for one: Thing in defined._ordered_has(self, true):
		if not one is Mechanic or (one as Mechanic).is_blocked():
			continue
		one._on_received(self)
		if held:
			return

# A value as a line of a warning says it.
static func _shown(value: Variant) -> String:
	return (value as Thing).__name__ if value is Thing else JSON.stringify(value)

# The Thing a word of `on` names: the target, the source, or a mark that holds one.
func _thing_at(on: String) -> Thing:
	match on:
		"target":
			return target
		"source":
			return source
	var marked: Variant = data.get(on)
	return marked as Thing if marked is Thing else null

# The effect an event leaves: the id of an Effect of the content, or one
# written inline, which takes the name of the event, so that it renews when the
# event happens again.
static func _effect(written: Variant, defined: Thing) -> Effect:
	if written is String:
		return Thing.catalog.create(String(written)) as Effect
	if not written is Dictionary:
		return null
	var made := Effect.new()
	made.__qualname__ = defined.__qualname__
	made.data = (written as Dictionary).duplicate(true)
	made.data.erase("on")
	made._bring(made.data.get(ThingCatalog.KEY_HAS, []))
	made.data.erase(ThingCatalog.KEY_HAS)
	return made

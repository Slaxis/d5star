# Event — what a Thing sends, and the Thing that carries it (J189). One object
# travels both ways a Thing sends, and the verb says the way (D10c):
#
#   - `send_to(thing, id, marks)`: directed, on the channel of `thing`, which
#     only the mechanics inside it that listen hear (Mechanic._on_received).
#   - `send(id, marks, target)`: a fact the Thing makes happen in the space it
#     shares with others. It reaches first its target, on its channel, whose
#     mechanics that listen may change its marks or hold it, as a Caves of Qud
#     handler returns false; then, if nobody held it, its definition lands,
#     and then the space (Mechanic._on_received).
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
#     "id": "event.heatwave",
#     "text": { "pt": "Calorão em {region}.", "en": "Heatwave in {region}." },
#     "effect": { "on": "region", "turns": 4, "mods": { "housing": "*0.75" } },
#     "inside": ["mechanic.panic"]
#   }
#
# Its marks are declared as the fields of any Thing are (D12b, "evento é
# basicamente uma thing de campos"), in `species`:
#
#   { "id": "event.chegada", "species": { "lado": "text", "y": "int", "bola": "thing" } }
#
# The boot warns of a `{mark}` of its text or an `effect.on` it does not declare
# (SpeciesValidator); and the first time a mark is sent that its definition does
# not declare, or that is not of its species, it warns, once.
#
# `told()` is its text with the marks filled. When it happens and nobody held
# it, its effect lands, an Effect written inline or the id of one, on `on`: the
# target, the default, the source, or the Thing a mark holds; then the
# mechanics of the definition hear it, in `_on_received`, by weight; then the
# space.
#
# An event lives while someone holds it: GDScript frees it the moment the last
# one lets go, so there is no pool to fill, as Caves of Qud keeps against the
# pauses of its collector.
extends Thing
class_name Event

## The native at the root of every event of the content.
const NATIVE := "event"

# The marks already looked at, by the id as it was sent, then by the mark: each
# is warned of once, for the species known (D12b).
static var _looked: Dictionary = {}
static var _looked_epoch: int = -1

# --- Data ---

## The Thing that made it happen: the Thing of the mechanic that sent
## it, or the Thing that thought it.
var source: Thing = null
## The Thing it is about; null for a fact about nobody, such as a phase of the
## table.
var target: Thing = null
## Whether someone held it: nobody after them hears it, and it does not land.
var held: bool = false
## The channel it came by, as the one who hears it reads it (D10a): the name
## of a Thing's own channel, of a space, or of a public channel; the proper
## name of the Thing that defines it, while its definition's mechanics hear it.
var channel: StringName = &""

# --- Tools ---

## An event that has not happened yet. A whole id, `event.born`, names it by
## its name, `born`; an id of before, with no dot, stays as it was written.
static func make(id: String, marks: Dictionary = {}, from: Thing = null, about: Thing = null) -> Event:
	var made := Event.new()
	if id.contains(ID_DOT):
		made.thing_id = Thing.name_of(id)
		made.ancestor = Thing.parent_of(id)
	else:
		made.thing_id = id
	made.data = marks
	made.source = from
	made.target = about
	if not marks.is_empty():
		for line: String in warn_marks(id, made):
			push_warning(line)
	return made

## What is wrong with the marks of `e`, sent as `id`, that was not said before:
## a mark its definition does not declare, or one of another species, each
## once. Its definition declares no species: nothing.
static func warn_marks(id: String, e: Event) -> Array[String]:
	if _looked_epoch != Species.epoch:
		_looked.clear()
		_looked_epoch = Species.epoch
	var seen: Variant = _looked.get(id)
	if seen == null:
		seen = {}
		_looked[id] = seen
	var fresh: Dictionary = {}
	for mark: Variant in e.data:
		if not (seen as Dictionary).has(mark):
			(seen as Dictionary)[mark] = true
			fresh[mark] = e.data[mark]
	if fresh.is_empty():
		return [] as Array[String]
	return marks_wrong(e, fresh)

## What is wrong with `marks` of `e` by the species its definition declares,
## one line each; nothing when it declares none.
static func marks_wrong(e: Event, marks: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var defined: Thing = e.definition()
	if defined == null or not defined.data.get(Species.KEY) is Dictionary:
		return out
	for mark: Variant in marks:
		var kind: Species = defined.species_of(String(mark))
		if kind == null:
			out.append("Event '%s': the mark '%s' is not declared in its species" % [defined.thing_id, mark])
		elif marks[mark] != null and not kind.fits(marks[mark]):
			out.append("Event '%s': the mark '%s' is %s, which is no %s" % [defined.thing_id, mark, _shown(marks[mark]), kind.thing_id])
	return out

## Stops the event where it is: nobody after hears it, and it does not land.
func hold() -> void:
	held = true

## Its name and the names it inherits, the closest first, up to `event`; only
## its name when it is no event of the content, as the facts of before. Shared:
## read it, never change it.
func lineage() -> Array[StringName]:
	if _lineage_id != thing_id or _lineage_ancestor != ancestor:
		_lineage = God.things.lineage(thing_id if ancestor == "" else ancestor + ID_DOT + thing_id, NATIVE)
		_lineage_id = thing_id
		_lineage_ancestor = ancestor
	return _lineage

## The Thing of the content that defines it, shared by every time it happens;
## null for a fact of before.
func definition() -> Thing:
	return God.things.definition(lineage())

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
			shown[mark] = named.text("name", named.thing_id) if named.data.has("name") else named.thing_id
		else:
			shown[mark] = value
	return I18n.format(defined.text("text"), shown)

# --- Library ---

# Makes the fact happen: the target first, then, if nobody held it, its
# definition, its effect landing and its mechanics hearing it, then the space,
# the public channel named `space`, the air when the Thing is in no group.
func _happen(space: StringName) -> void:
	if target != null:
		Channel.send(target.proper_name, self)
		if held:
			return
	var defined: Thing = definition()
	if defined != null:
		_land(defined)
		if held:
			return
	Channel.send(space, self)

func _land(defined: Thing) -> void:
	var written: Variant = defined.data.get("effect")
	if written != null:
		var on: String = String((written as Dictionary).get("on", "target")) if written is Dictionary else "target"
		var lands_on: Thing = _thing_at(on)
		var made: Effect = _effect(written, defined)
		if lands_on != null and made != null:
			lands_on.add(made)
	channel = defined.proper_name
	var ears: Array[Mechanic] = []
	for mechanic: Mechanic in defined.mechanics:
		var heavy: int = mechanic.weight(self)
		var at: int = ears.size()
		while at > 0 and ears[at - 1].weight(self) < heavy:
			at -= 1
		ears.insert(at, mechanic)
	for mechanic: Mechanic in ears:
		if not mechanic.is_blocked():
			mechanic._on_received(self)
			if held:
				return

# A value as a line of a warning says it.
static func _shown(value: Variant) -> String:
	return (value as Thing).thing_id if value is Thing else JSON.stringify(value)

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
		return God.things.create(Thing.name_of(String(written))) as Effect
	if not written is Dictionary:
		return null
	var made := Effect.new()
	made.thing_id = defined.thing_id
	made.data = (written as Dictionary).duplicate(true)
	made.data.erase("on")
	return made

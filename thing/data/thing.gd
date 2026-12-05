# Thing — everything the library holds is a Thing: its data, as its JSON
# wrote it over its ancestors', the Things inside it, and the spaces it talks
# in. A Mechanic is a Thing too, one that gives its host a behavior, and so is
# an Event, a fact that happens (J188, J189).
#
# Any Thing goes inside any Thing (D9a, sw1:R2, "sem me preocupar se é thing
# ou thingpart"): `host.add(thing)` puts it in, and from then on `thing.host`
# is the Thing it is inside and `host.inside` holds it. One relation, in the
# place of a mechanic's `big_thing` and a Thing's `above`: a mechanic inside a
# Thing plugs into it, and an effect on a host reaches every Thing inside it,
# at any depth. The host owns what is inside it; a Thing points to its host
# weakly.
#
# Every living Thing has a proper name, `scrapper#12` (D6): God gives it when
# it makes the Thing, and it does not change while the Thing lives. Its name is
# its channel, `Channel.of(proper_name)`, born the first time a mechanic plugs
# in, and closed when the Thing dies (D7: no Thing keeps a channel object).
#
# A Thing sends in two ways, and the verb says the way (D10c, sw1:R5):
#
#   - `send_to(thing, id, marks)` — directed, the Cmd: it goes on the channel
#     of `thing`, its own, and only who listens there hears it, the mechanics
#     inside `thing` that listen to `id`, in `_on_received`, by weight. A
#     Thing nobody listens to has no channel, and it reaches only the
#     telemetry. `send_to(self, ...)` is a thought.
#   - `send(id, marks, about)` — public, a fact: the Thing it is about hears it
#     first, on its own channel, and may change its marks or hold it; then, if
#     nobody held it, its definition lands; then the space: the public channel
#     named by `space`, the space of its group, such as the Things of one
#     match, or `air`, the world, when it is in no group.
#
# A mechanic acts directly only on its own Thing; to reach another Thing it
# sends, and the other's mechanics hear it. Reading another Thing is free.
#
# Pure RefCounted, no Node. When something needs to be visible in the scene
# tree, an upstream layer wraps a Thing in a Node-based adapter (e.g. H3X4X's
# `Piece extends Node2D` holds a Thing ref). Keeping the brain out of the scene
# tree gives clean refcount-based lifetime, no _process overhead, no scene
# tree noise, and makes the Model/View separation explicit.
extends RefCounted
class_name Thing

# The id of a Thing writes its whole chain (D9b, sw1:R4): its def, the Things
# it inherits from, and its name, `thing.raquete.esquerda` is the Thing
# `esquerda`, a heir of `raquete`, a heir of the native `thing`. The name is
# unique, as a class_name is, so a Thing is found by its name or by its whole
# id. An id with no dot is a name.
#
# The format is the content's (`Content`, D14d): a Thing reads its id as the
# Drive reads the files of the modules.
const ID_DOT := Content.ID_DOT

## The catalog of the module, which God hands at boot (D14a): what a Thing
## inherits, and what makes a Thing of a name. The Thing reads it, and never
## calls God, a layer above it.
static var catalog: ThingCatalog = null

# --- Data ---

## Its name: `loot` for the Thing written `card.loot`.
var thing_id: String = ""
## The Thing it inherits from: `card` for `card.loot`.
var ancestor: String = ""
## The canonical payload: the data of the JSON, merged over the ancestors'.
var data: Dictionary = {}
## The Things inside it, in the order they came: it owns them.
var inside: Array[Thing] = []
## The mechanics among them, in the same order: read it, never change it.
var mechanics: Array[Mechanic] = []
## Its proper name, which is also the name of its channel (D6): `scrapper#12`,
## given by God when it makes the Thing, and fixed from then on. A Thing made
## some other way takes one the first time it is read, its name and its
## object's number, `bola@12345`.
var proper_name: StringName:
	get:
		if _proper_name == &"":
			_proper_name = StringName("%s@%d" % [thing_id if thing_id != "" else "thing", get_instance_id()])
		return _proper_name
	set(value):
		if _proper_name != &"" and value != _proper_name:
			push_warning("Thing.proper_name: %s keeps its name while it lives." % _proper_name)
			return
		_proper_name = value
## The name of the public channel it shares with its group: whoever opens the
## space of a group sets it on each of its Things; `air`, the world, by
## default. It hears there what its mechanics listen to (D18), and moves
## with it. A clone comes in the air.
var space: StringName = Channel.AIR:
	set(value):
		var named: StringName = value if value != &"" else Channel.AIR
		if named == space:
			return
		space = named
		_relisten()
## The Thing it is inside, whose effects reach it too: a scrapper's tribe, a
## hexel's owner, the match; null when it is inside none, or its host is gone.
## Set by `add` and `remove`.
var host: Thing:
	get:
		return null if _host == null else _host.get_ref() as Thing

var _proper_name: StringName = &""
# Whether its own channel was opened, so its death closes it.
var _own_open: bool = false
var _host: WeakRef = null
# The union of the effects that reach it, and the epoch it was worked out at.
var _union: Effect = null
var _union_epoch: int = -1
# What it hears for its mechanics, the mind (D18): channel name -> the ids.
var _hearing: Dictionary = {}
# Its own channel, while it hears for its mechanics.
var _mind: Channel = null
# The species of its fields, read once from `species` (D12a): field -> Species.
var _declared: Dictionary = {}
var _declared_epoch: int = -1
# Its lineage, worked out once for the id and the ancestor it has (D16): an
# instance keeps the one it was born with, across a change of module too.
var _lineage: Array[StringName] = []
var _lineage_id: String = "
"
var _lineage_ancestor: String = "
"
# The name of each id asked, as `is_a` reads it (D16): a few ids, asked often.
static var _name_keys: Dictionary = {}

# --- Tools ---

## The name in an id: `esquerda` in `thing.raquete.esquerda`, and the id
## itself when it has no dot.
static func name_of(id: String) -> String:
	return Content.name_of(id)

## The name in an id as a StringName, `&"esquerda"`, kept once worked out:
## what `is_a` and a lineage compare.
static func key_of(id: String) -> StringName:
	var known: Variant = _name_keys.get(id)
	if known != null:
		return known
	var key := StringName(name_of(id))
	if _name_keys.size() < 4096:
		_name_keys[id] = key
	return key

## The name of the parent an id says: `raquete` in `thing.raquete.esquerda`,
## `card` in `card.loot`; "" when it has no dot.
static func parent_of(id: String) -> String:
	return Content.parent_of(id)

## Normalises leaf values so consumers don't have to handle case / whitespace
## differences on every read. Static, so ThingType and others can call it
## without owning a Thing. An id with its type (D21, sw1:R10), a word with a
## dot and no space whose first letter is a capital, `Event.phase.act`, keeps
## its type as content writes it, and only the rest goes to lower case:
## `MapTemplate.Ilha` reads `MapTemplate.ilha`, the same id read raw.
static func format_attr(value: Variant) -> Variant:
	if value is String:
		var text: String = String(value).strip_edges()
		if text.contains(ID_DOT) and not text.contains(" ") and text[0] != text[0].to_lower():
			return Content.written(text)
		return text.to_lower()
	return value

## What a field reads (J189): its value in `data`, the raw one, with the
## effects that reach the Thing over it, its own and those of the Things above
## it, combined and settled by the species of the field (D12a). Normalised
## through `format_attr`, so callers can assume canonical form for strings.
func attribute(key: String, default_value: Variant = null) -> Variant:
	if key == "":
		return default_value
	var value: Variant = data.get(key, default_value)
	if _declared_epoch != Species.epoch:
		_read_declared()
	var kind: Species = _declared.get(key)
	var union: Effect = effect()
	if union != null:
		value = union.over(key, value, kind)
	if kind != null:
		value = kind.settle(value)
	return format_attr(value)

## The species of a field, as the Thing declares it in `species` (D12a); null
## for a field it does not declare, which is of the native species.
func species_of(key: String) -> Species:
	if _declared_epoch != Species.epoch:
		_read_declared()
	return _declared.get(key)

## The alias of `attribute`.
func attr(key: String, default_value: Variant = null) -> Variant:
	return attribute(key, default_value)

## The union of the effects that reach it (`Effect.union`): those inside it
## and inside each of its hosts, up the chain, each that reaches what it is
## (`Effect.reaches`); null when none does. Worked out again only
## when an effect comes or goes, or a Thing moves under another.
func effect() -> Effect:
	if _union_epoch == Effect.epoch:
		return _union
	var reaching: Array[Effect] = []
	var at: Thing = self
	var seen: Array[Thing] = []
	while at != null and not seen.has(at):
		seen.append(at)
		for mechanic: Mechanic in at.mechanics:
			if mechanic is Effect and (mechanic as Effect).reaches(self):
				reaching.append(mechanic as Effect)
		# A mechanic reads its host's effects by name (`Mechanic.attribute`), not
		# as its own fields: the chain stops at it.
		at = null if at is Mechanic else at.host
	reaching.sort_custom(func(a: Effect, b: Effect) -> bool:
		return Effect._sooner([a._rank(), a._arrival], [b._rank(), b._arrival]))
	_union = Effect.union_of(reaching)
	_union_epoch = Effect.epoch
	return _union

## Whether an effect that reaches it blocks the mechanic `id`, or one it
## inherits from: blocking `job` blocks every job.
func blocked(id: String) -> bool:
	var union: Effect = effect()
	return union != null and union.blocks_one_of(catalog.lineage(id))

## The one hook of every Thing (D10a, sw1:R5): an event that reached it,
## `e.channel` the channel it came by. In this major only a mechanic is wired
## to the channels, so a Thing that is no mechanic hears nothing yet.
func _on_received(_e: Event) -> void:
	pass

## How much `e` weighs to it (D18): the heaviest hears first, the same
## weight in the order they came. Its own, from `"weights": { "event.x": n }`
## as written, the closest id of the event's lineage that it names; when it
## names none, what it writes for every event, `"*": n` (D25, sw1:R14), an
## event of the content or not, and 0 with no `*`. And a Thing hears for its
## mechanics as heavy as the heaviest of those that listen to `e` (D26): one
## that does not listen to it weighs nothing here, so a Thing whose only ear
## for `e` weighs -5 weighs -5, and hears after the ones that say nothing. Its
## own counts when its `weights` names `e`; 0 when nothing in it hears `e`.
## Override it to weigh by the event's marks or the Thing's state; never by a
## draw, so the same seed plays the same game.
func weight(e: Event) -> int:
	var heaviest: Variant = _named_weight(e)
	for mechanic: Mechanic in mechanics:
		if mechanic.listens_to(e):
			var heavy: int = mechanic.weight(e)
			heaviest = heavy if heaviest == null else maxi(int(heaviest), heavy)
	return 0 if heaviest == null else int(heaviest)

## Whether it is `id`: `id` is in its chain, or a tag inside it is `id`, or
## one of its heirs (D9d). `coisa.is_a(&"metal")`.
func is_a(id: String) -> bool:
	var name: StringName = Thing.key_of(id)
	if lineage().has(name):
		return true
	for one: Thing in inside:
		if one is Tag and one.lineage().has(name):
			return true
	return false

## Its name and the names it inherits, the closest first, up to the native at
## the root of its chain. Shared: read it, never change it.
func lineage() -> Array[StringName]:
	if _lineage_id != thing_id or _lineage_ancestor != ancestor:
		_lineage = catalog.lineage(thing_id if ancestor == "" else ancestor + ID_DOT + thing_id)
		_lineage_id = thing_id
		_lineage_ancestor = ancestor
	return _lineage

## Bilingual text resolution: `data[key]` is either a raw string or an
## `{ "pt": ..., "en": ... }` dict; Lang reads it in the language of now (D14b).
func text(key: String, default_value: String = "") -> String:
	if key == "":
		return default_value
	var value: Variant = data.get(key, default_value)
	return Lang.text(value, default_value)

## Its own channel, `Channel.of(proper_name)`, opened if it was not: where
## its mechanics hear what is sent to it.
func own_channel() -> Channel:
	_own_open = true
	return Channel.of(proper_name)

## Whether its own channel is open.
func has_own_channel() -> bool:
	return _own_open and Channel.has(proper_name)

## Puts `thing` inside this one, out of the host it was in: from then on it
## is its host. A mechanic plugs in: it hears this Thing's channel, watches its
## space, and its `_on_attach` runs; an effect may refuse, by its `stack`. A
## Thing never goes inside itself, nor inside a Thing inside it. Whether it
## went in.
func add(thing: Thing) -> bool:
	if thing == null or thing == self or inside.has(thing):
		return false
	var at: Thing = self
	while at != null:
		if at == thing:
			return false
		at = at.host
	if thing is Mechanic and not (thing as Mechanic)._joins(self):
		return false
	var was: Thing = thing.host
	if was != null:
		was.remove(thing)
	inside.append(thing)
	thing._host = weakref(self)
	Effect.epoch += 1
	if thing is Mechanic:
		mechanics.append(thing as Mechanic)
		(thing as Mechanic).attach(self)
	return true

## Takes `thing` out of this one: a mechanic's `_on_detach` runs, with its host
## still set, and it hears this Thing no more; then it is inside nothing.
func remove(thing: Thing) -> void:
	if thing == null or not inside.has(thing):
		return
	if thing is Mechanic:
		(thing as Mechanic).detach()
		mechanics.erase(thing)
		if not (thing as Mechanic)._listens.is_empty():
			_relisten()
	inside.erase(thing)
	thing._host = null
	Effect.epoch += 1

## Sends `id` to `thing`, directed (D10c): on its own channel, where the
## mechanics inside it that listen to `id` hear it, the heaviest first, until one
## holds it; nobody else, and nothing lands. With no channel of its own yet,
## nobody listens, and it reaches only the telemetry, without opening one.
## Returns the event, with the marks as they were left; null when `thing` is.
func send_to(thing: Thing, id: String, marks: Dictionary = {}) -> Event:
	if thing == null:
		return null
	var sent: Event = Event.make(id, marks, self, thing)
	Channel.send(thing.proper_name, sent)
	return sent

## Sends `id` in public, a fact (D10c): `about`, the Thing it is about, hears
## it first, on its own channel, and may change its marks or hold it; then, if
## nobody held it, its definition lands; then its space, the public channel of
## its group or the air. Returns the event, with its marks as they were left,
## and whether someone held it.
func send(id: String, marks: Dictionary = {}, about: Thing = null) -> Event:
	var fact: Event = Event.make(id, marks, self, about)
	fact._happen(space)
	return fact

## Shallow clone, for the catalog's prototype pattern: a fresh Thing of the
## same script with the same id / ancestor / data, inside nothing. What is
## inside it is NOT copied
## (the assembler attaches a fresh set on the clone, so each instance owns its
## own behavior state), and neither is the space nor the proper name: whoever
## makes the clone names it, and whoever puts it in a group tunes it.
func clone() -> Thing:
	var copy: Thing = (get_script() as Script).new()
	if copy == null:
		return null
	copy._apply_data(thing_id, ancestor, data)
	return copy

# --- Library ---

# Its channel dies with it.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _own_open:
		Channel.close(_proper_name)

# Called by the catalog after instantiation to seed the Thing with its
# resolved id / ancestor / merged data. Kept as a method (not a constructor
# arg) so the catalog can clone prototypes via the script-less `script.new()`
# path and then populate them.
func _apply_data(new_id: String, new_ancestor: String, new_data: Dictionary) -> void:
	thing_id = new_id
	ancestor = new_ancestor
	data = new_data.duplicate(true)
	_declared_epoch = -1

# Reads the species of its fields from `species`, once for the species known. A
# value that is no text names no species (D20): the boot says it, and the field
# is of the native species.
func _read_declared() -> void:
	_declared = {}
	var written: Variant = data.get(Species.KEY)
	if written is Dictionary:
		for field: Variant in (written as Dictionary):
			var named: Variant = (written as Dictionary)[field]
			if named is String or named is StringName:
				_declared[str(field)] = Species.find(String(named))
	_declared_epoch = Species.epoch

# Its own weight for `e`, from its `weights`: the closest name of the event's
# lineage that it names, else what it writes for every event, `"*"` (D25);
# null when it names neither, which is not the same as weighing 0 (D26).
func _named_weight(e: Event) -> Variant:
	var written: Variant = data.get("weights")
	if not written is Dictionary or (written as Dictionary).is_empty():
		return null
	var by_name: Dictionary = {}
	for key: Variant in (written as Dictionary):
		by_name[Thing.key_of(String(key))] = int((written as Dictionary)[key])
	for name: StringName in e.lineage():
		if by_name.has(name):
			return by_name[name]
	return by_name.get(Channel.ANY)

# The mind (D18): it hears in its space, and on each channel of `on`, what its
# mechanics listen to, and passes it on on its own channel, where they listen.
# Only what changed moves, so an ear it keeps keeps its place in the order.
func _relisten() -> void:
	var wanted: Dictionary = {}
	for mechanic: Mechanic in mechanics:
		if mechanic._listens.is_empty():
			continue
		for named: StringName in [space] + mechanic._on:
			var ids: Array = wanted.get(named, [])
			for id: StringName in mechanic._listens:
				if not ids.has(id):
					ids.append(id)
			wanted[named] = ids
	for named: Variant in _hearing:
		var was: Channel = Channel.find(named)
		if was == null:
			continue
		for id: StringName in _hearing[named]:
			if not (wanted.get(named, []) as Array).has(id):
				was.unsubscribe(id, _relayed)
	for named: Variant in wanted:
		var on: Channel = Channel.of(named)
		for id: StringName in wanted[named]:
			if not (_hearing.get(named, []) as Array).has(id):
				on.subscribe(id, _relayed, 0, weight)
	_hearing = wanted
	_mind = Channel.find(proper_name) if not wanted.is_empty() else null

# What it hears for its mechanics, passed on to them; a fact about it came on
# its own channel already, first.
func _relayed(e: Event) -> void:
	if e.target != self and _mind != null:
		_mind.relay(e)

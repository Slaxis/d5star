# Thing — everything the library holds is a Thing: its data, as its JSON
# wrote it over its ancestors', and the Things inside it, which hear what reaches
# it. A Thing reads three ways (D31, sw1:R15, "a distinção do que a coisa é e do
# que a coisa tem"): its id, what it is by nature; `is`, the Tags it carries,
# what it is by role; and `has`, what it has:
#
#   { "id": "Thing.jaguar", "is": ["Tag.wild"], "has": { "Thing.health_box": {} } }
#
# Its thing methods (D30, D31) end in `_` and only ask what it is or has:
# `is_(name)` and `has_(name)`. They answer and change nothing. A Mechanic is a Thing too, one that gives its host a behavior, and so is
# an Event, a fact that happens (J188, J189).
#
# Any Thing goes inside any Thing (D9a, sw1:R2, "sem me preocupar se é thing
# ou thingpart"): `host.add(thing)` puts it in, and from then on `thing.host`
# is the Thing it is inside and the host has it (D30, sw1:R16, "has" é
# melhor que inside pra clareza): `host.has_()` lists it. One relation, in the
# place of a mechanic's `big_thing` and a Thing's `above`: a mechanic inside a
# Thing plugs into it, and a Tag on it, in its `is`, brings it what the Tag
# does (Tag). The host owns what is inside it; a Thing points to its host
# weakly.
#
# Every living Thing has a proper name, `scrapper#12` (D6): God gives it when
# it makes the Thing, and it does not change while the Thing lives.
#
# A Thing hears only what an event addresses to it (D27, sw1:R9, "eu deveria
# só ouvir meu host"). It sends with one verb, `send(id, marks, about)`, and
# the event finds its way: its `route` says where it starts, the root of the
# sender's tree by default, and from each Thing it reaches it goes down to the
# Things inside it that listen, in the order their host gave them (`priority`,
# then `order`, then as declared). No Thing knows a channel: a screen hears the
# facts of a universe on the universe's channel (Event).
#
#   { "id": "Thing.tribe", "listens": ["Event.phase.pre"],
#     "has": { "Mechanic.orders": { "priority": 0 }, "Mechanic.mate": { "priority": 30 } } }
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
# The format is the content's (`Id`, D14d, D65): a Thing reads its id as the
# Drive reads the files of the modules.
const ID_DOT := Id.DOT
## The fields of what it hears and of its place among the Things inside its
## host (D27): `listens`, a list, or a map of each event to its place, and
## `priority`; both places from 0, the next, to ORDER_MAX, the farthest.
const LISTENS := "listens"
const PRIORITY := "priority"
const ORDER_MAX := 100
## What a frozen Thing says when something would change it (D28).
## The event a Thing tells its going with, `self_destruct` (D81).
const EXIT := "Event.self_destruct"
const FROZEN := "Thing '%s' is the definition of an event, shared by every time it happens: it %s no Thing (D28)"

## The catalog of the module, which God hands at boot (D14a): what a Thing
## inherits, and what makes a Thing of a name. The Thing reads it, and never
## calls God, a layer above it.
static var catalog: ThingCatalog = null

# --- Data ---

## Who it is (D60, SPEC 25): its whole chain as content writes it,
## `Groove.polka.light`, Python's `__qualname__`. The engine writes it, as it
## writes every name `__x__`; content never does.
var __qualname__: String = "":
	set(value):
		__qualname__ = value
		_short = Id.name_of(value)
## Its name, the last word of its qualname: `light`. Only its siblings need
## another one.
var __name__: String:
	get:
		return _short
## What it inherits from, the second of its `__mro__`: `Groove.polka`,
## `mechanic`; "" when it inherits from nothing.
var __base__: String:
	get:
		var whole: Array[String] = __mro__
		return whole[1] if whole.size() > 1 else ""
## The qualnames it inherits, itself first, as content writes them, up to the
## native at the root of its chain: Python's `__mro__`,
## `["Groove.polka.light", "Groove.polka", "Groove"]`. Shared: read it, never
## change it.
var __mro__: Array[String]:
	get:
		if _mro_of != __qualname__:
			_mro = [] as Array[String]
			if catalog != null:
				_mro.assign(catalog.mro(__qualname__))
			_mro_of = __qualname__
		return _mro
## The module that wrote it first (D60); "" for a Thing no module wrote.
var __module__: String:
	get:
		return catalog.names.module_of(__qualname__) if catalog != null else ""
## The canonical payload: the data of the JSON, merged over the ancestors'.
var data: Dictionary = {}
## The mechanics among them, in the same order: read it, never change it.
var mechanics: Array[Mechanic] = []
## Its proper name (D6): `scrapper#12`, given by God when it makes the Thing,
## and fixed from then on. A Thing made some other way takes one the first
## time it is read, its name and its object's number, `bola@12345`.
var proper_name: StringName:
	get:
		if _proper_name == &"":
			_proper_name = StringName("%s@%d" % [_short if _short != "" else "thing", get_instance_id()])
		return _proper_name
	set(value):
		if _proper_name != &"" and value != _proper_name:
			push_warning("Thing.proper_name: %s keeps its name while it lives." % _proper_name)
			return
		_proper_name = value
## The Thing it is inside, or that carries it, when it is a Tag: a scrapper's
## tribe, a hexel's owner, the match; null when it is inside none, or its host is gone.
## Set by `add` and `remove`.
var host: Thing:
	get:
		return null if _host == null else _host.get_ref() as Thing

var _proper_name: StringName = &""
var _short: String = ""
var _mro: Array[String] = []
var _mro_of: String = "\n"
var _host: WeakRef = null
# What it has, the Things inside it, in the order they came: it owns them
# (D30). Only `add` and `remove` change it; the library reads it, a game asks
# `has_()`, which gives a copy.
var _has: Array[Thing] = []
# What it is by role, the Tags it carries, an Effect among them, in the order
# they came (D31): it owns them. Only `add` and `remove` change it.
var _is: Array[Tag] = []
# The union of the Tags that reach it, and whether it stands: a Thing or a Tag
# that comes or goes says it of the Things it changes, those of its tree, and
# of no other (D33).
var _union: Tag = null
var _union_ok: bool = false

## How many times a Thing or a Tag came into it or left it, or into or out of
## anything inside it (D33): what a game keeps of a tree, a price, a reach,
## holds while this stays the same, `[proper_name, changes]`. It counts who
## came and went, not what a field holds; and each tree counts its own.
var changes: int = 0
## Whether it is going out of its host, or went, by `self_destruct` (D81): no
## event goes into it, nor into what is inside it, but the one that tells its
## going. A host that takes it in clears it.
var destructing: bool = false
# What it listens to, read from `listens` once (D10b): the names, whether `*`
# is one of them, and the place of each name a map gives (D27).
var _listens: Array[StringName] = []
var _heard: Dictionary = {}
var _hears_all: bool = false
var _ears_read: bool = false
var _places: Dictionary = {}
# What it and the Things inside it listen to, at any depth (D27): name -> true,
# and whether one of them listens to every event. An event skips a Thing where
# nothing listens; worked out again when a Thing comes in or goes out below it.
var _below: Dictionary = {}
var _below_all: bool = false
var _below_ok: bool = false
# Whether it, or a Thing inside it, writes a place above 0 in its `listens`:
# with none, its place for every event is 0, asked of no one.
var _below_placed: bool = false
# The Things inside it where something listens, by the name they listen to, in
# the order they came, and those where something listens to every event: what
# an event goes down to, as a channel kept its ears.
var _kids: Dictionary = {}
var _kids_all: Array[Thing] = []
# The Field of its fields, read once from `fields` (D12a): field -> Field.
var _declared: Dictionary = {}
var _declared_epoch: int = -1
# Its lineage, worked out once for the qualname it has (D16, D60): an
# instance keeps the one it was born with, across a change of module too.
var _lineage: Array[StringName] = []
var _lineage_id: String = "
"
# Whether it is frozen (D28): the definition of an event, which every time the
# event happens shares, on any thread. All it reads of itself was read when it
# froze, and it takes no Thing and loses none.
var _frozen: bool = false
# The name of each id asked, as `is_` reads it (D16): the ids and the names of
# the content, learned at the boot, and a few others, kept apart (D28).
static var _name_keys: Kept = Kept.new()
# Whether a chain ends with a path, by the path and the qualname (D70): what `is_` with a dot asks on every event,
# worked out once per boot. A match on a thread asks it too, so it is a Kept, as the names are (D28): a plain table
# written by two threads at once took Godot down.
static var _path_ends: Kept = Kept.new()

# --- Tools ---

## The name in an id: `esquerda` in `thing.raquete.esquerda`, and the id
## itself when it has no dot.
static func name_of(id: String) -> String:
	return Id.name_of(id)

## The name in an id as a StringName, `&"esquerda"`, kept once worked out:
## what `is_` and a lineage compare.
static func key_of(id: String) -> StringName:
	var known: Variant = _name_keys.find(id)
	if known != null:
		return known
	var key := StringName(name_of(id))
	_name_keys.keep(id, key)
	return key

## The name of the parent an id says: `raquete` in `thing.raquete.esquerda`,
## `card` in `card.loot`; "" when it has no dot.
static func parent_of(id: String) -> String:
	return Id.parent_of(id)

## Normalises leaf values so consumers don't have to handle case / whitespace
## differences on every read. Static, so Type and others can call it
## without owning a Thing. An id with its root type (D21, sw1:R10, D70), a word
## with a dot and no space whose first letter is a capital, `Event.phase.act`,
## reads as content writes it.
static func format_attr(value: Variant) -> Variant:
	if value is String:
		var text: String = String(value).strip_edges()
		if text.contains(ID_DOT) and not text.contains(" ") and Id.is_absolute(text):
			return text
		return text.to_lower()
	return value

## What a field reads (J189): its value in `data`, the raw one, with the
## effects that reach the Thing over it, its own and those of the Things above
## it, combined and settled by the Field of the field (D12a). Normalised
## through `format_attr`, so callers can assume canonical form for strings.
func attribute(key: String, default_value: Variant = null) -> Variant:
	if key == "":
		return default_value
	var value: Variant = data.get(key, default_value)
	if _declared_epoch != Field.epoch:
		_read_declared()
	var kind: Field = _declared.get(key)
	var union: Tag = effect()
	if union != null:
		value = union.over(key, value, kind)
	if kind != null:
		value = kind.settle(value)
	return format_attr(value)

## The Field of a field, as the Thing declares it in `fields` (D12a); null
## for a field it does not declare, which is of the native Field.
func field_of(key: String) -> Field:
	if _declared_epoch != Field.epoch:
		_read_declared()
	return _declared.get(key)

## The alias of `attribute`.
func attr(key: String, default_value: Variant = null) -> Variant:
	return attribute(key, default_value)

## The union of the Tags that reach it (`Effect.union`): the Tags it carries,
## an Effect among them, and the effects `around` of each of its hosts, up the
## chain, each that reaches it (D31); null when none does. Worked out again
## only when a Thing or a Tag comes or goes in its tree, above it or on it (D33).
func effect() -> Tag:
	if _union_ok:
		return _union
	var reaching: Array[Tag] = _is.duplicate()
	# A mechanic reads its host's Tags by name (`Mechanic.attribute`), not as its
	# own fields, and a Tag has no fields of its host: the chain stops at them.
	var at: Thing = null if self is Mechanic or self is Tag else host
	var seen: Array[Thing] = [self]
	while at != null and not seen.has(at):
		seen.append(at)
		for tag: Tag in at._is:
			if tag is Effect and (tag as Effect).around() and tag.reaches(self):
				reaching.append(tag)
		at = null if at is Mechanic else at.host
	reaching.sort_custom(func(a: Tag, b: Tag) -> bool:
		return Tag._sooner([a._rank(), a._arrival], [b._rank(), b._arrival]))
	_union = Effect.union_of(reaching)
	_union_ok = true
	return _union

## Whether a Tag that reaches it blocks the mechanic `id`, or one it
## inherits from: blocking `job` blocks every job.
func blocked(id: String) -> bool:
	var union: Tag = effect()
	return union != null and union.blocks_one_of(catalog.lineage(id))

## The one hook of every Thing (D10a, sw1:R5): an event that reached it, one
## of those its `listens` names (D27). A Thing hears it before the Things
## inside it.
func _on_received(_e: Event) -> void:
	pass

## The first of the two numbers its host orders the Things inside it by (D27):
## from 0, the next, to 100, the farthest; 0 when unsaid. The host gives it
## where it declares the Thing, `"has": { "Mechanic.mate": { "priority": 30 } }`,
## or the Thing writes its own.
func priority() -> int:
	var written: Variant = data.get(PRIORITY, 0)
	return clampi(int(written), 0, ORDER_MAX) if written is int or written is float else 0

## The second, its place for one event (D27, the `weights` of before turned
## around), from 0, the next, to 100, the farthest. A Thing that listens writes
## it in its `listens`, a map, `{ "Event.x": 5, "*": 50 }`: the place of the
## closest name of the event's lineage, else of `*` (D25); a list is place 0.
## A Thing takes the nearest place of what listens to the event in it, itself
## or a Thing inside it, as the heaviest mechanic gave its weight (D26): the
## places its Things write in their `listens`, once on the event's walk.
## Override it to order by the event's marks or the Thing's state; never by a
## draw, so the same seed plays the same game.
func order(e: Event) -> int:
	if not _below_ok:
		_read_below()
	if not _below_placed:
		return 0
	var known: Variant = e._place_of.get(self)
	if known != null:
		return known
	var best: int = ORDER_MAX + 1
	if listens_to(e):
		best = _own_place(e)
	if best > 0:
		for one: Thing in _listening(e):
			best = mini(best, one.order(e))
			if best == 0:
				break
	best = best if best <= ORDER_MAX else 0
	e._place_of[self] = best
	return best

## Whether it listens to `e`: its `listens` names the event, a name the event
## inherits, or every event, `*`.
func listens_to(e: Event) -> bool:
	if not _ears_read:
		_read_ears()
	if _heard.is_empty():
		return false
	if _hears_all:
		return true
	var names: Array[StringName] = e._names_up()
	for i: int in names.size():
		var heard: Variant = _heard.get(names[i])
		if heard == null:
			continue
		if heard is bool:
			return true
		# A path, `phase.end`, hears only the events whose chain ends with it (D60).
		var whole: Array[String] = catalog.mro(e.__qualname__) if catalog != null else [] as Array[String]
		for path: String in (heard as Array):
			for q: String in whole:
				if Id.matches(q, path):
					return true
	return false

## Whether it, or a Thing inside it at any depth, listens to `e`: an event goes
## into it only then (D27).
func hears_below(e: Event) -> bool:
	if not _below_ok:
		_read_below()
	if _below.is_empty():
		return false
	if _below_all:
		return true
	for name: StringName in e._names_up():
		if _below.has(name):
			return true
	return false

## A thing method (D30, sw1:R16): what it has, at the first level, that is
## `name` (`is_`), the parts its Tags brought among them, or all it has when `name` is empty; a copy, so changing the
## list changes nothing, and empty, never null, when it has none. Each Thing
## answers only for itself: to go down, ask the `has_` of each.
func has_(name: StringName = &"") -> Array[Thing]:
	if name == &"":
		return _has.duplicate()
	var out: Array[Thing] = []
	for one: Thing in _has:
		if one.is_(name):
			out.append(one)
	return out

## A thing method (D31, sw1:R15): whether it is `name`, by its chain, the
## name of its id or one it inherits; or by a Tag it carries, an Effect while
## it lasts, the Tag's name or one the Tag inherits, or the group the Tag
## joined (`Tag.join_group`, D48), short of the native at the root of the
## Tag's chain: a Thing that carries a Tag is no Tag. `coisa.is_(&"wild")`.
## `is` is a word of GDScript, hence the `_`.
## With no name (D32), what it carries in its `is`: a copy of its Tags and its
## Effects, in the order they came, as `has_()` with no name is all it has;
## empty, never null, when it carries none.
func is_(name: StringName = &"") -> Variant:
	if name == &"":
		var carried: Array[Tag] = _is.duplicate()
		return carried
	if String(name).contains(ID_DOT):
		return _is_path(String(name).strip_edges())
	var key: Variant = _name_keys.find(name)
	if key == null:
		key = Thing.key_of(String(name))
		_name_keys.keep(name, key)
	if _names_up().has(key):
		return true
	for tag: Tag in _is:
		var chain: Array[StringName] = tag._names_up()
		var at: int = chain.find(key)
		if at >= 0 and (at < chain.size() - 1 or chain.size() == 1):
			return true
	return false

# Whether a path is one of its chain, or of a Tag it carries (D60): with a
# capital, `Groove.polka`, that qualname (D70); else one its chain ends with,
# `polka.light`.
func _is_path(path: String) -> bool:
	if catalog == null:
		return false
	var asked: String = path + "\n" + __qualname__
	var ends: Variant = _path_ends.find(asked)
	if ends == null:
		ends = false
		for q: String in catalog.mro(__qualname__):
			if Id.matches(q, path):
				ends = true
				break
		_path_ends.keep(asked, ends)
	if ends:
		return true
	for tag: Tag in _is:
		for q: String in catalog.mro(tag.__qualname__):
			if Id.matches(q, path) and not Drive.is_native(q):
				return true
	return false

# Its name and the names it inherits, the closest first, up to the native at
# the root of its chain: the last words of its `__mro__`, what `is_`, the ears
# and the Tags compare. Shared: read it, never change it.
func _names_up() -> Array[StringName]:
	if _lineage_id != __qualname__:
		_lineage = catalog.lineage(__qualname__)
		_lineage_id = __qualname__
	return _lineage

## Bilingual text resolution: `data[key]` is either a raw string or an
## `{ "pt": ..., "en": ... }` dict; Lang reads it in the language of now (D14b).
func text(key: String, default_value: String = "") -> String:
	if key == "":
		return default_value
	var value: Variant = data.get(key, default_value)
	return Lang.text(value, default_value)

## Puts `thing` in this one, out of the host it was in: from then on it is its
## host. A Tag, an Effect among them, goes in its `is` (D31): it may refuse, by
## its `reaches`, and an Effect by its `stack`; then it brings what it does.
## Any other Thing goes in its `has`, and hears what reaches this Thing and goes
## down to it (D27); a mechanic plugs in: its `_on_attach` runs. A Thing never
## goes inside itself, nor inside a Thing inside it. Whether it went in.
func add(thing: Thing) -> bool:
	if thing == null or thing == self or _has.has(thing) or (thing is Tag and _is.has(thing as Tag)):
		return false
	if _frozen or thing._frozen:
		push_error(FROZEN % [(self if _frozen else thing).__name__, "takes" if _frozen else "goes in"])
		return false
	var at: Thing = self
	while at != null:
		if at == thing:
			return false
		at = at.host
	if thing is Mechanic and not (thing as Mechanic)._joins(self):
		return false
	if thing is Tag and not (thing as Tag)._joins(self):
		return false
	var was: Thing = thing.host
	if was != null:
		was.remove(thing)
	thing.destructing = false
	if thing is Tag:
		_is.append(thing as Tag)
		thing._host = weakref(self)
		_tree_changed()
		_changed_inside()
		(thing as Tag)._attached()
		return true
	_has.append(thing)
	thing._host = weakref(self)
	thing._tree_changed()
	_changed_inside()
	if thing is Mechanic:
		mechanics.append(thing as Mechanic)
		(thing as Mechanic).attach(self)
	_below_changed()
	return true

## Takes `thing` out of this one: a Tag off its `is`, with what it brought; a
## mechanic's `_on_detach` runs, with its host still set; then it is inside
## nothing, and hears this Thing no more.
func remove(thing: Thing) -> void:
	if thing == null:
		return
	if _frozen and (_has.has(thing) or (thing is Tag and _is.has(thing as Tag))):
		push_error(FROZEN % [__name__, "loses"])
		return
	if thing is Tag and _is.has(thing as Tag):
		(thing as Tag)._detaching()
		_is.erase(thing)
		thing._host = null
		_tree_changed()
		_changed_inside()
		return
	if not _has.has(thing):
		return
	if thing is Mechanic:
		(thing as Mechanic).detach()
		mechanics.erase(thing)
	_has.erase(thing)
	thing._host = null
	thing._tree_changed()
	_changed_inside()
	_below_changed()

## Leaves its host for good, whole (D81). It marks itself, and from then on no
## event under way goes into it, nor into what is inside it: who was still to
## hear one does not. It tells its going, `Event.self_destruct`, about itself:
## what is inside it hears, then its host and what is inside that, while it is
## still there. Then it goes, with all it has. The going goes up no further by
## itself: its host decides what follows, its own going among it. Inside
## nothing, or going already, it does nothing.
func self_destruct() -> void:
	var from: Thing = host
	if destructing or from == null:
		return
	if from._frozen:
		push_error(FROZEN % [from.__name__, "loses"])
		return
	destructing = true
	_changed_inside()
	var notice: Event = Event.make(EXIT, {}, self, self)
	notice._exit_of = self
	notice._send()
	if destructing and host == from:
		from.remove(self)

## Sends `id` (D27): an event `about` a Thing, or about nobody, that finds its
## own way. Its `route` says where it starts: by default the root of the
## sender's tree, the universe it is in, from where it goes down to every Thing
## that listens to it; `Mechanic.route.about` makes it reach `about` first, and
## alone. Returns the event, with its marks as they were left, and whether
## someone held it.
func send(id: String, marks: Dictionary = {}, about: Thing = null) -> Event:
	var sent: Event = Event.make(id, marks, self, about)
	sent._send()
	return sent

## The Thing at the top of its tree: the last host up its chain, itself when it
## is inside nothing.
func top() -> Thing:
	var at: Thing = self
	var seen: int = 0
	while at.host != null and seen < 256:
		at = at.host
		seen += 1
	return at

## Shallow clone, for the catalog's prototype pattern: a fresh Thing of the
## same script with the same id / ancestor / data, inside nothing. What is
## inside it is NOT copied
## (the assembler attaches a fresh set on the clone, so each instance owns its
## own behavior state), and neither is the proper name: whoever makes the clone
## names it.
func clone() -> Thing:
	var copy: Thing = (get_script() as Script).new()
	if copy == null:
		return null
	copy._apply_data(__qualname__, data)
	return copy

# --- Library ---

# Called by the catalog after instantiation to seed the Thing with its
# qualname and merged data (D60). Kept as a method (not a constructor arg) so
# the catalog can clone prototypes via the script-less `script.new()` path and
# then populate them.
func _apply_data(new_qualname: String, new_data: Dictionary) -> void:
	__qualname__ = new_qualname
	data = new_data.duplicate(true)
	_declared_epoch = -1
	_ears_read = false
	_below_changed()

# Reads the Field of its fields from `fields`, once for the Fields known. A
# value that is no text names no Field (D20): the boot says it, and the field
# is of the native Field.
func _read_declared() -> void:
	_declared = {}
	var written: Variant = data.get(Field.KEY)
	if written is Dictionary:
		for field: Variant in (written as Dictionary):
			var named: Variant = (written as Dictionary)[field]
			if named is String or named is StringName:
				_declared[str(field)] = Field.find(String(named))
	_declared_epoch = Field.epoch

# Reads what it listens to from `listens` (D10b): a name catches its heirs,
# `attack` hears `attack.melee`; `*` hears every event. A map gives each name
# its place (D27).
func _read_ears() -> void:
	var written: Variant = data.get(LISTENS, [])
	_listens = _names(written)
	_heard.clear()
	_places.clear()
	for id: StringName in _listens:
		_heard[id] = true
	# A path, `phase.end`, hears only the events whose chain ends with it (D60):
	# its name keeps the paths instead of `true`, unless the name is heard alone too.
	var paths: Dictionary = {}
	var alone: Dictionary = {}
	for one: Variant in ((written as Dictionary).keys() if written is Dictionary else (written as Array if written is Array else [written])):
		var text: String = String(one)
		var path: String = _path_of(text) if text.contains(ID_DOT) else ""
		var id := StringName(Thing.name_of(text))
		if path == "":
			alone[id] = true
		else:
			if not paths.has(id):
				paths[id] = []
			(paths[id] as Array).append(path)
	for id: StringName in paths:
		if not alone.has(id):
			_heard[id] = paths[id]
	if written is Dictionary:
		for key: Variant in (written as Dictionary):
			var value: Variant = (written as Dictionary)[key]
			var name: String = Thing.name_of(String(key))
			if name != "" and (value is int or value is float):
				_places[StringName(name)] = clampi(int(value), 0, ORDER_MAX)
	_hears_all = _heard.has(Channel.ANY)
	_ears_read = true

# Its own place for `e`, from its `listens` map: the closest name of the
# event's lineage, else `*`, else 0.
func _own_place(e: Event) -> int:
	if _places.is_empty():
		return 0
	for name: StringName in e._names_up():
		if _places.has(name):
			return _places[name]
	return _places.get(Channel.ANY, 0)

# What it and the Things inside it listen to, worked out from its own ears and
# what each Thing inside it says of itself.
func _read_below() -> void:
	if not _ears_read:
		_read_ears()
	_below = _heard.duplicate()
	_below_all = _hears_all
	_below_placed = _places.values().any(func(place: int) -> bool: return place > 0)
	_kids = {}
	_kids_all = []
	for one: Thing in _has:
		if not one._below_ok:
			one._read_below()
		_below_all = _below_all or one._below_all
		_below_placed = _below_placed or one._below_placed
		_below.merge(one._below)
		if one._below_all:
			_kids_all.append(one)
		for name: Variant in one._below:
			if not _kids.has(name):
				_kids[name] = [] as Array[Thing]
			(_kids[name] as Array[Thing]).append(one)
	_below_ok = true

# Freezes it (D28): it and every Thing in it read now all they read of
# themselves once, what they listen to, the Field of their fields, their
# lineage, the union of their Tags, so that no thread writes them after; and
# from here on `add` and `remove` refuse. The catalog freezes the definition
# of an event, and the mechanics of its `route`.
func _freeze() -> void:
	var all: Array = [self]
	var at: int = 0
	while at < all.size():
		var one: Thing = all[at]
		at += 1
		for inside: Thing in one._has:
			all.append(inside)
		for tag: Tag in one._is:
			all.append(tag)
	for one: Thing in all:
		one._read_ears()
		one._read_declared()
		if catalog != null:
			one._names_up()
		one.effect()
		if one is Tag:
			(one as Tag)._work()
		if one is Mechanic:
			(one as Mechanic).universe()
		var _named: StringName = one.proper_name
	_read_below()
	for one: Thing in all:
		one._frozen = true

# The path a listened id says (D60, D70): `phase.end`, heard in every chain
# that ends so; `Event.phase.end` or `Event.end`, anchored at the root by its
# capital, heard only as itself; "" for a name, which hears every Thing of it.
static func _path_of(id: String) -> String:
	var text: String = id.strip_edges()
	return text if text.contains(ID_DOT) else ""

# The names the content writes, learned at the boot (D28): each id and each
# name, by its text and by its StringName, as `is_` and `key_of` ask them.
static func _learn(ids: Array[String]) -> void:
	for id: String in ids:
		var key := StringName(name_of(id))
		_name_keys.keep(id, key)
		_name_keys.keep(StringName(id), key)

static func _names_open() -> void:
	_name_keys.open()
	_path_ends.wipe()

static func _names_close() -> void:
	_name_keys.close()
	_path_ends.close()

## The names asked that the content does not write, kept apart (D28).
static func late_names() -> Array:
	return _name_keys.late_keys()

# What reaches it changed (D33): a Tag came to it or left it, or it went in or
# out of a host. It and every Thing below it, in a `has` or an `is`, work out
# their union again the next time it is read, and a mechanic among them the
# universe it is in. No Thing of another tree hears of it.
func _tree_changed() -> void:
	var todo: Array = [self]
	while not todo.is_empty():
		var at: Thing = todo.pop_back()
		at._union_ok = false
		if at is Mechanic:
			(at as Mechanic)._universe_ok = false
		for one: Thing in at._has:
			todo.append(one)
		for tag: Tag in at._is:
			todo.append(tag)

# Something came into it or left it (D33): it, and each Thing up its chain,
# counts one more change.
func _changed_inside() -> void:
	var at: Thing = self
	var seen: int = 0
	while at != null and seen < 256:
		at.changes += 1
		at = at.host
		seen += 1

# What listens below it changed: it, and each Thing up its chain, works it out
# again the next time an event asks.
func _below_changed() -> void:
	var at: Thing = self
	var seen: int = 0
	while at != null and seen < 256:
		if not at._below_ok and at != self:
			return
		at._below_ok = false
		at = at.host
		seen += 1

# The Things inside it that `e` goes down to (D27): those where something
# listens to it, or `every` one, by `priority`, then by `order` for `e`, then
# as declared.
func _ordered_has(e: Event, every: bool = false) -> Array[Thing]:
	var out: Array[Thing] = []
	var keys: Array[int] = []
	var plain: bool = true
	for one: Thing in (_has if every else _listening(e)):
		var key: int = one.priority() * (ORDER_MAX + 1) + one.order(e)
		plain = plain and key == 0
		out.append(one)
		keys.append(key)
	if plain or out.size() < 2:
		return out
	var at: Array[int] = []
	for n: int in out.size():
		at.append(n)
	at.sort_custom(func(a: int, b: int) -> bool: return keys[a] < keys[b] or (keys[a] == keys[b] and a < b))
	var sorted: Array[Thing] = []
	for n: int in at:
		sorted.append(out[n])
	return sorted

# The Things inside it where something listens to `e`, in the order they came.
func _listening(e: Event) -> Array[Thing]:
	if not _below_ok:
		_read_below()
	var found: Array[Thing] = _kids_all
	var lists: int = 0 if _kids_all.is_empty() else 1
	for name: StringName in e._names_up():
		var kids: Variant = _kids.get(name)
		if kids == null:
			continue
		found = kids if lists == 0 else found + (kids as Array[Thing])
		lists += 1
	if lists < 2:
		return found
	var out: Array[Thing] = []
	for one: Thing in _has:
		if found.has(one):
			out.append(one)
	return out

# What the walk of an event does where it reaches it (D27): it hears, when it
# listens; a mechanic blocked hears nothing.
func _hear(e: Event) -> void:
	if listens_to(e):
		_on_received(e)

# The names of a list of ids, as an event's lineage reads them: `attack` for
# `event.attack`.
static func _names(listed: Variant) -> Array[StringName]:
	var out: Array[StringName] = []
	if listed is Dictionary:
		listed = (listed as Dictionary).keys()
	if listed is Array:
		for one: Variant in (listed as Array):
			var name: String = Thing.name_of(String(one))
			if name != "" and not out.has(StringName(name)):
				out.append(StringName(name))
	elif listed is String and String(listed) != "":
		out.append(StringName(Thing.name_of(String(listed))))
	return out

# Tag — what a Thing is by its role (D9d, D31, sw1:R15, "a distinção do que a
# coisa é e do que a coisa tem"): a Thing reads by its id, what it is by
# nature; by `is`, the Tags it carries, what it is by role; and by `has`, what
# it has. A Tag goes in a Thing's `is`, never in its `has`:
#
#   { "id": "Tag.wild", "has": ["Mechanic.roam"], "mods": { "fear": "+1" } },
#   { "id": "Thing.jaguar", "is": ["Tag.wild"], "has": { "Thing.health_box": {} } }
#
# A Tag brings what it does to the Thing that carries it, its host: its `has`
# (mechanics, cards, any Thing) plugs into the host, in the order written, as
# if the host listed it, and its `mods` and `blocks` count in the host's union
# (`Thing.effect()`). Taking the Tag off takes off what it brought.
#
#   "mods": { "defense": "+2",              a field of its host, by an operator
#             "Mechanic.birth": { "max": "-1" } }   a field of a mechanic of its host
#   "blocks": ["job"],                      the mechanics of its host it blocks, and their heirs
#   "reaches": ["metal"],                   who may carry it: a Thing that is one of these
#                                           (`Thing.is_`); every Thing, when it names none
#
# `coisa.is_(&"wild")` asks. `add(tag)` puts it in the `is`, and is refused
# when the Thing is not one of its `reaches`; `remove(tag)` takes it off. A
# Tag hears nothing and gives its host no field of its own. An Effect is a
# Tag with time (Effect).
#
# A Tag may join a group made in the match (D48, sw1:R18, "o comportamento do
# AutoTag tem q virar nativo do Tag"; the name a group's, not a family's, D55,
# sw1:R23): a name of its own, that no module needs to write, which `is_`
# answers by, on the Tag and on its host: a family, a team, a pack, a guild. A
# Tag has one host, so each member of a group carries a copy, and each copy
# joins the same name:
#
#   var copy: Tag = God.things.create("Tag.family_tag") as Tag
#   copy.join_group(&"family_3")
#   member.add(copy)            # member.is_(&"family_3"), and is_(&"family_tag")
#
# The union of the Tags a Thing carries is an operator, `Effect.union(a, b)`,
# and it commutes: of the Tags that set a field, the one of the highest
# priority wins, the latest if they tie; else a number reads (raw + the sum of
# the adds) × the product of the multiplications, `-` adding the negative and
# `/` multiplying by the inverse. A value that is no number takes the
# operations in the order of priority, as the Mesclar would. A field a Tag and
# its heir both write in `mods` is one change, as the merge joins them (D49):
# `"*0.4"` under `"*0.3"` is `"*0.12"`, what the two as Tags of their own give.
extends Thing
class_name Tag

## The native at the root of every Tag of the content.
const NATIVE := "tag"
## The fields of a Tag: who may carry it, what it changes and what it blocks.
const REACHES := "reaches"
const MODS := "mods"
const BLOCKS := "blocks"

# The count of the Tags that went on a Thing, which orders those of one
# priority; one thread at a time takes the next (D28), so in one tree a Tag
# that came later counts later, whatever the other threads do.
static var _arrivals: int = 0
static var _arrivals_lock: Mutex = Mutex.new()

# What it brings to its host, from its `has` (the assembler hands it), and
# the fields it gives each, by name; and what it brought, while it is on.
var _brings: Array[String] = []
var _given: Dictionary = {}
var _brought: Array[Thing] = []
# What it reaches, from `reaches`: the names, or none for every Thing.
var _reaches: Array[StringName] = []
# The changes worked out from `mods`: of each field of its host, and of each
# field of each mechanic, by the name of the mechanic.
var _fields: Dictionary = {}
var _of_mechanics: Dictionary = {}
var _blocks: Dictionary = {}
var _worked: bool = false
var _arrival: int = 0
# The group it joined (D48, D55), and its lineage with that name first,
# worked out over the lineage of its content, `_group_of`.
var _group: StringName = &""
var _group_of: Array[StringName] = []
var _group_lineage: Array[StringName] = []

# What a Tag, or a union, does to one field.
class Change extends RefCounted:
	var add: float = 0.0
	var mul: float = 1.0
	var sets: bool = false
	var value: Variant = null
	var set_at: Array = []
	# Each operation in order, [rank, operand, counted in add or mul].
	var steps: Array = []

	func joined(other: Change) -> Change:
		var out := Change.new()
		out.add = add + other.add
		out.mul = mul * other.mul
		out.sets = sets or other.sets
		if sets and (not other.sets or Tag._sooner(other.set_at, set_at)):
			out.value = value
			out.set_at = set_at
		elif other.sets:
			out.value = other.value
			out.set_at = other.set_at
		out.steps = steps + other.steps
		out.steps.sort_custom(func(a: Array, b: Array) -> bool: return Tag._sooner(a[0], b[0]))
		return out

	# The raw value with the change over it. A species whose script combines on
	# its own takes each operation in order through `combine` (D12a).
	func over(raw: Variant, kind: Species = null) -> Variant:
		if sets:
			return value
		var out: Variant = raw
		if kind != null and kind.combines_on_its_own():
			for step: Array in steps:
				out = kind.combine(out, step[1])
			return out
		var counted: bool = raw is int or raw is float
		if counted:
			out = (float(raw) + add) * mul
		for step: Array in steps:
			if not (counted and bool(step[2])):
				out = Content.merge(out, step[1])
		return out

# --- Tools ---

## What the field `key` of its host reads, `raw`, with this Tag over it,
## through the species of the field, `kind`, when it has one (D12a).
func over(key: String, raw: Variant, kind: Species = null) -> Variant:
	_work()
	var change: Change = _fields.get(key)
	return raw if change == null else change.over(raw, kind)

## What the field `key` of a mechanic reads, `raw`, with this Tag over it:
## the changes written for its name and for the names it inherits.
func over_mechanic(lineage: Array[StringName], key: String, raw: Variant) -> Variant:
	_work()
	var change: Change = null
	for name: StringName in lineage:
		var of_name: Dictionary = _of_mechanics.get(name, {})
		if of_name.has(key):
			change = of_name[key] if change == null else change.joined(of_name[key])
	return raw if change == null else change.over(raw)

## Whether it blocks a mechanic of one of these names, its lineage.
func blocks_one_of(lineage: Array[StringName]) -> bool:
	_work()
	for name: StringName in lineage:
		if _blocks.has(name):
			return true
	return false

## Whether `thing` may carry it: every Thing, when it names nothing in
## `reaches`; else a Thing that is one of those (`Thing.is_`).
func reaches(thing: Thing) -> bool:
	_work()
	if _reaches.is_empty():
		return true
	for name: StringName in _reaches:
		if thing.is_(name):
			return true
	return false

## Joins the group `name` (D48, D55): from then on it and its host are `name`,
## `is_(name)`, and the name needs no Thing of the content. Once: a Tag is of
## one group while it lives, and a frozen one joins none. Whether it is of
## that group now.
func join_group(name: StringName) -> bool:
	var key: StringName = Thing.key_of(String(name)) if name != &"" else &""
	if key == &"" or _frozen:
		return false
	if _group != &"":
		return _group == key
	_group = key
	if catalog != null:
		_group_of = super._names_up()
		_group_lineage = _with_group(_group_of)
	return true

## The group it joined (D48, D55); empty when none.
func group() -> StringName:
	return _group

## Its name and the names it inherits, as a Thing's (`Thing._names_up`), with
## the name of its group first when it joined one (D48): `[&"family_3",
## &"family_tag", &"tag"]`. Shared: read it, never change it.
func _names_up() -> Array[StringName]:
	var chain: Array[StringName] = super._names_up()
	if _group == &"":
		return chain
	if not is_same(chain, _group_of):
		_group_of = chain
		_group_lineage = _with_group(chain)
	return _group_lineage

# --- Library ---

# A lineage with the name of its group first.
func _with_group(chain: Array[StringName]) -> Array[StringName]:
	var out: Array[StringName] = [_group]
	out.append_array(chain)
	return out

# Whether it goes on `t` (`Thing.add`): only on a Thing it reaches.
func _joins(t: Thing) -> bool:
	return reaches(t)

# On: what it brings plugs into its host, in the order written, each with the
# fields given to it, as if its host listed it.
func _attached() -> void:
	_arrivals_lock.lock()
	_arrivals += 1
	_arrival = _arrivals
	_arrivals_lock.unlock()
	_worked = false
	var t: Thing = host
	if t == null or catalog == null:
		return
	for id: String in _brings:
		var made: RefCounted = catalog.create(id)
		if not made is Thing:
			Log.log(self, "warning", "Tag: '%s', in the has of '%s', is no Thing." % [id, __name__])
			continue
		var thing: Thing = made as Thing
		for fields: Variant in _given.get(Thing.name_of(id), []):
			if fields is Dictionary:
				thing.data = Species.merge_fields(thing.data, fields as Dictionary)
		if t.add(thing):
			_brought.append(thing)

# Off: what it brought leaves its host with it.
func _detaching() -> void:
	var t: Thing = host
	for thing: Thing in _brought:
		if t != null and thing.host == t:
			t.remove(thing)
	_brought.clear()

# What it brings, from one writing of `has` (`ThingType.plug`), when no type
# handed it: a Tag written inline, as an event's effect.
func _bring(written: Variant) -> void:
	var type := ThingType.new()
	type.plug(written)
	_brings = type.has
	_given = type.parameters

# Works out the changes of its `mods` and its `blocks`, and its `reaches`, once.
func _work() -> void:
	if _worked:
		return
	_worked = true
	_fields = {}
	_of_mechanics = {}
	var at: Array = [_rank(), _arrival]
	var mods: Variant = data.get(MODS, {})
	if mods is Dictionary:
		for key: Variant in (mods as Dictionary):
			var written: Variant = (mods as Dictionary)[key]
			if written is Dictionary:
				var of_name: Dictionary = {}
				for field: Variant in (written as Dictionary):
					of_name[String(field)] = _change(written[field], at)
				_of_mechanics[StringName(Thing.name_of(String(key)))] = of_name
			else:
				_fields[String(key)] = _change(written, at)
	_blocks = {}
	for name: StringName in Thing._names(data.get(BLOCKS, [])):
		_blocks[name] = true
	_reaches = Thing._names(data.get(REACHES, []))

# The change a value written in `mods` makes: an operation, counted in the add
# and the multiplication when it is a number operation that waits (D49), or a
# value that sets the field.
static func _change(written: Variant, at: Array) -> Change:
	var change := Change.new()
	if written is String and not String(written).begins_with(Content.ESCAPE):
		# A number operation that waits (D49), "*0.12" or "+2*3", what a
		# parent's and a child's `mods` merge into: its sum and its product.
		var counted: PackedFloat64Array = Content.pending(written)
		if not counted.is_empty():
			change.add = counted[0]
			change.mul = counted[1]
			change.steps = [[at, written, true]]
			return change
		if Content.operator_of(String(written)) != null:
			change.steps = [[at, written, false]]
			return change
	change.sets = true
	change.value = Content.merge(null, written)
	change.set_at = at
	return change

static func _joined(a: Dictionary, b: Dictionary) -> Dictionary:
	var out: Dictionary = a.duplicate()
	for key: Variant in b:
		out[key] = b[key] if not out.has(key) else (out[key] as Change).joined(b[key])
	return out

# Its priority, as its JSON says it, on or not.
func _rank() -> int:
	return int(data.get(PRIORITY, 0))

# Whether the rank `a`, [priority, arrival], comes before `b`.
static func _sooner(a: Array, b: Array) -> bool:
	return int(a[0]) < int(b[0]) or (int(a[0]) == int(b[0]) and int(a[1]) < int(b[1]))

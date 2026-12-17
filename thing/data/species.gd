# Species — what a field of a Thing is (D12a, sw1:R1, "Specie é o nosso
# Variant, é um campo que iterage com outras instancias da 'especie' dele [...]
# e pode escrever comportamentos especiais na combinação"; "Specie ->
# Species"). Every field is of a species: a Thing declares the species of its
# fields, and its heirs inherit the declaration,
#
#   { "id": "Thing.bola", "speed": 2, "species": { "speed": "rapidez", "x": "int" } }
#
# and a field it does not declare is of the native species, which merges as
# below. A species is a Thing of the content, one object shared by every field
# of it; the values stay in each Thing's `data`:
#
#   { "id": "Species.rapidez", "type": "int", "min": 0, "max": 6 }
#
# `type` is one of the words of TYPES, and a declaration may name a word
# instead of a species: `"x": "int"`. A `ref` is the id of a Thing whose chain
# reaches its `of` (D12c, sw1:R1): `{ "id": "Species.dado", "type": "ref",
# "of": "dice" }`; one that points to nothing stops the boot. A species combines two values of it, a
# heir's over its ancestor's and an effect's over the raw one (`combine`), and
# settles what a field reads (`settle`): its type, and a number between `min`
# and `max`. A script beside its JSON may override both, the hooks of a
# species; one file of JSON is a new species.
#
# The native combination is the merge of the content (`Content.merge`, D14d): a
# dictionary over a dictionary merges key by key, a list over a list joins it,
# and "+1" over 2 is 3. The merge and its operations are the format the Drive
# reads the modules in, below the Things; a species builds on it.
extends Thing
class_name Species

## The field where a Thing declares the species of its fields.
const KEY := "species"
## The native at the root of every species of the content.
const NATIVE := "species"
## The words of `type`, each a species of its own when a declaration names it.
const TYPES: Array[String] = ["any", "int", "float", "text", "bool", "list", "map", "thing", "ref"]
## The hooks of a species, which its script may override.
const HOOKS: Array[String] = ["combine", "settle"]

## Moves each time the species known change: a Thing whose declarations were
## read before reads them again.
static var epoch: int = 0
## Makes the species of a name, a Thing of the content: God hands its maker at
## boot, so that a species is found without the Thing calling up.
static var maker: Callable = Callable()

# Its type and its bounds, read once (`_read`).
var _type: String = ""
var _bounded: bool = false
var _has_min: bool = false
var _has_max: bool = false
var _min: float = 0.0
var _max: float = 0.0

# The species found, by name: those of the content, found at the boot and
# only read after it, and a few others, kept apart (D28).
static var _known: Kept = Kept.new()

# --- Hooks: a species' script may override these ---

## `written`, a heir's value or an effect's, over `base`, the inherited one or
## the raw one: the merge, unless the species says otherwise.
func combine(base: Variant, written: Variant) -> Variant:
	return Content.merge(base, written)

## What a field of this species reads: its type, and a number between `min`
## and `max`. A value of another kind stays as it is.
func settle(value: Variant) -> Variant:
	if _type == "":
		_read()
	var out: Variant = value
	if _type == "int":
		if out is float:
			out = roundi(out)
	elif _type == "float":
		if out is int:
			out = float(out)
	elif _type == "text":
		if out is StringName:
			out = String(out)
	if _bounded and (out is int or out is float):
		if _has_min and out < _min:
			out = int(_min) if out is int else _min
		if _has_max and out > _max:
			out = int(_max) if out is int else _max
	return out

# --- Tools ---

## Its type, one of TYPES: `any` when it says none.
func type_word() -> String:
	if _type == "":
		_read()
	return _type

## Whether `value` is of its type: a JSON number is an int or a float, and a
## Thing is a Thing or the id of one.
func fits(value: Variant) -> bool:
	match type_word():
		"int", "float":
			return value is int or value is float
		"text":
			return value is String or value is StringName
		"bool":
			return value is bool
		"list":
			return value is Array
		"map":
			return value is Dictionary
		"thing":
			return value is Thing or value is String or value is StringName
		"ref":
			return value is String or value is StringName
	return true

## Whether its script combines on its own: an effect then goes through
## `combine`, one operation after the other, instead of the sum and the product.
func combines_on_its_own() -> bool:
	return get_script() != Species

## The species of a name: a word of TYPES, or a Thing of the content heir of
## `species`; null when it is neither. Kept until the module changes.
static func find(name: String) -> Species:
	var key: String = Thing.name_of(name)
	if key == "":
		return null
	var known: Variant = _known.find(key)
	if known != null:
		return known
	var made: Species = null
	if TYPES.has(key):
		made = Species.new()
		made.__qualname__ = key
		made.data = { "type": key }
	elif maker.is_valid():
		made = maker.call(key) as Species
	# A name found nothing is asked again: the content may not be loaded yet.
	if made != null:
		# Shared by every Thing that declares it, on any thread: read whole, now.
		made._read()
		_known.keep(key, made)
		made._freeze()
	return made

## Hands the species of a name, a mod's or a test's, in the place of the one of
## the content.
static func keep(name: String, species: Species) -> void:
	_known.open()
	_known.keep(Thing.name_of(name), species)
	if species != null:
		species._read()
		species._freeze()
	epoch += 1
	_changed()

## Forgets the species found: the module changed, or a test is done with the
## ones it handed.
static func forget() -> void:
	_known.wipe()
	epoch += 1
	_changed()

# The species of the content, each found at the boot (D28): the words of TYPES
# and the heirs of `species`, by name.
static func _learn(names: Array[String]) -> void:
	for name: String in names:
		find(name)

static func _open() -> void:
	_known.open()

static func _close() -> void:
	_known.close()

# The species known changed outside the boot: the catalog compiles again, so
# that what is shared reads the new ones (D28). The main thread's.
static func _changed() -> void:
	if Thing.catalog != null:
		Thing.catalog.recompile()

## The species found that the content does not write, kept apart (D28).
static func late_species() -> Array:
	return _known.late_keys()

## The species of the fields the library reads that do not merge as the
## content does (D27): an event's `route`, which a heir writes whole.
const LIBRARY: Dictionary = { "route": "swap" }

## The data of a Thing, `extra`, over the data it inherits, `base`: each field
## it declares combines by its species, the heir's declarations over the
## ancestor's, and a field of LIBRARY by its own; every other by the merge.
static func merge_fields(base: Dictionary, extra: Dictionary) -> Dictionary:
	var declared: Variant = Content.merge(LIBRARY, Content.merge(base.get(KEY), extra.get(KEY)))
	var out: Dictionary = base.duplicate(true)
	for key: Variant in extra:
		var kind: Species = null
		# A declaration that is no text names no species (D20): the boot says it.
		if declared is Dictionary and (declared as Dictionary).has(key) \
				and ((declared as Dictionary)[key] is String or (declared as Dictionary)[key] is StringName):
			kind = find(String((declared as Dictionary)[key]))
		out[key] = kind.combine(out.get(key), extra[key]) if kind != null else Content.merge(out.get(key), extra[key])
	return out

# --- Library ---

# Reads its type and its bounds once: the hot path of every field it settles.
func _read() -> void:
	var written: String = str(data.get("type", "any")).strip_edges().to_lower()
	_type = written if TYPES.has(written) else "any"
	_has_min = data.get("min") is int or data.get("min") is float
	_has_max = data.get("max") is int or data.get("max") is float
	_min = float(data["min"]) if _has_min else 0.0
	_max = float(data["max"]) if _has_max else 0.0
	_bounded = _has_min or _has_max

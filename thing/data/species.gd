# Species — what a field of a Thing is (D12a, sw1:R1, "Specie é o nosso
# Variant, é um campo que iterage com outras instancias da 'especie' dele [...]
# e pode escrever comportamentos especiais na combinação"; "Specie ->
# Species"). Every field is of a species: a Thing declares the species of its
# fields, and its heirs inherit the declaration,
#
#   { "id": "thing.bola", "speed": 2, "species": { "speed": "rapidez", "x": "int" } }
#
# and a field it does not declare is of the native species, which merges as
# below. A species is a Thing of the content, one object shared by every field
# of it; the values stay in each Thing's `data`:
#
#   { "id": "species.rapidez", "type": "int", "min": 0, "max": 6 }
#
# `type` is one of the words of TYPES, and a declaration may name a word
# instead of a species: `"x": "int"`. A `ref` is the id of a Thing whose chain
# reaches its `of` (D12c, sw1:R1): `{ "id": "species.dado", "type": "ref",
# "of": "dice" }`; one that points to nothing stops the boot. A species combines two values of it, a
# heir's over its ancestor's and an effect's over the raw one (`combine`), and
# settles what a field reads (`settle`): its type, and a number between `min`
# and `max`. A script beside its JSON may override both, the hooks of a
# species; one file of JSON is a new species.
#
# The merge (before D12a, ThingVariant): a dictionary over a dictionary merges
# key by key, a list over a list joins it, and any other value stands in for the
# inherited one, unless it is a text that opens with the symbol of an
# operation, which works on the inherited value: "+1" over 2 is 3. A dictionary
# of one key, the symbol of an operation that takes lists, over a list is that
# operation: {"+": [...]}. A text that opens with "=" is the text after it,
# verbatim: "=+10" is "+10". The operations are ThingOperators, kept by their
# symbol: Drive registers the scripts of their folder at boot, and a mod may
# register one of its own. A text takes the longest symbol it opens with that
# leaves an operand after it, so a "+>" is never read as a "+".
extends Thing
class_name Species

## The field where a Thing declares the species of its fields.
const KEY := "species"
## The text that writes the rest verbatim.
const ESCAPE := "="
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

static var _operators: Dictionary = {}  # symbol -> ThingOperator
static var _known: Dictionary = {}      # name -> Species

# --- Hooks: a species' script may override these ---

## `written`, a heir's value or an effect's, over `base`, the inherited one or
## the raw one: the merge, unless the species says otherwise.
func combine(base: Variant, written: Variant) -> Variant:
	return Species.merge(base, written)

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
	if _known.has(key):
		return _known[key]
	var made: Species = null
	if TYPES.has(key):
		made = Species.new()
		made.thing_id = key
		made.data = { "type": key }
	elif maker.is_valid():
		made = maker.call(key) as Species
	# A name found nothing is asked again: the content may not be loaded yet.
	if made != null:
		_known[key] = made
	return made

## Hands the species of a name, a mod's or a test's, in the place of the one of
## the content.
static func keep(name: String, species: Species) -> void:
	_known[Thing.name_of(name)] = species
	epoch += 1

## Forgets the species found: the module changed.
static func forget() -> void:
	_known.clear()
	epoch += 1

## The data of a Thing, `extra`, over the data it inherits, `base`: each field
## it declares combines by its species, the heir's declarations over the
## ancestor's; every other by the merge.
static func merge_fields(base: Dictionary, extra: Dictionary) -> Dictionary:
	var declared: Variant = merge(base.get(KEY), extra.get(KEY))
	var out: Dictionary = base.duplicate(true)
	for key: Variant in extra:
		var kind: Species = null
		if declared is Dictionary and (declared as Dictionary).has(key):
			kind = find(String((declared as Dictionary)[key]))
		out[key] = kind.combine(out.get(key), extra[key]) if kind != null else merge(out.get(key), extra[key])
	return out

# The operation joins the merge, or takes the place of the one with its symbol.
static func register_operator(op: ThingOperator) -> void:
	if op == null or op.symbol() == "":
		return
	_operators[op.symbol()] = op

# The operation leaves the merge, and its symbol is text again.
static func unregister_operator(symbol: String) -> void:
	_operators.erase(symbol)

# The operation of a symbol, or null.
static func operator(symbol: String) -> ThingOperator:
	return _operators.get(symbol, null)

# The symbols of the operations, in the order they were registered.
static func symbols() -> Array[String]:
	var out: Array[String] = []
	for symbol: String in _operators.keys():
		out.append(symbol)
	return out

# The data given over the data inherited.
static func merge(base: Variant, extra: Variant) -> Variant:
	if extra == null:
		return base
	if extra is Dictionary:
		var list_op: ThingOperator = _list_operator(extra as Dictionary)
		if list_op != null:
			var items: Array = (extra as Dictionary).get(list_op.symbol(), []) as Array
			return list_op.join(base as Array if base is Array else [], items)
		if base is Dictionary:
			return _merge_dict(base as Dictionary, extra as Dictionary)
		return (extra as Dictionary).duplicate(true)
	if extra is Array:
		if base is Array:
			return _join(base as Array, extra as Array)
		return (extra as Array).duplicate(true)
	if extra is String:
		var text: String = extra as String
		if text.begins_with(ESCAPE):
			return text.substr(ESCAPE.length())
		var op: ThingOperator = operator_of(text)
		if op != null:
			return op.apply(base, text.substr(op.symbol().length()))
	return extra

# The operation a text opens with: of the symbols it opens with that leave an
# operand after them, the longest. Null if there is none.
static func operator_of(text: String) -> ThingOperator:
	var best: String = ""
	for symbol: String in _operators.keys():
		if symbol.length() > best.length() and text.length() > symbol.length() and text.begins_with(symbol):
			best = symbol
	if best == "":
		return null
	return _operators[best]

# --- Library ---

# Reads its type and its bounds once: the hot path of every field it settles.
func _read() -> void:
	var written: String = String(data.get("type", "any")).strip_edges().to_lower()
	_type = written if TYPES.has(written) else "any"
	_has_min = data.get("min") is int or data.get("min") is float
	_has_max = data.get("max") is int or data.get("max") is float
	_min = float(data["min"]) if _has_min else 0.0
	_max = float(data["max"]) if _has_max else 0.0
	_bounded = _has_min or _has_max

# A dictionary of one key, the symbol of an operation that takes lists, over
# a list: {"+": [...]}. Null for any other dictionary.
static func _list_operator(extra: Dictionary) -> ThingOperator:
	if extra.size() != 1:
		return null
	var key: String = String(extra.keys()[0])
	if not extra.get(key, null) is Array:
		return null
	var op: ThingOperator = operator(key)
	if op == null or not op.handles_lists():
		return null
	return op

static func _merge_dict(base: Dictionary, extra: Dictionary) -> Dictionary:
	var merged: Dictionary = base.duplicate(true)
	for key: Variant in extra.keys():
		merged[key] = merge(merged.get(key, null), extra[key])
	return merged

static func _join(base: Array, items: Array) -> Array:
	var joined: Array = []
	joined.append_array(base)
	joined.append_array(items)
	return joined

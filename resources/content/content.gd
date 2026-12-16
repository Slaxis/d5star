# Content — how the content of a module is written, the format the Drive reads
# its Things in (D14d): the id that writes the whole chain, and the merge of the
# layers of a Thing, with its operations. It sits at the bottom of the library,
# beside Drive and Log: the DefManager reads the Things of the modules with it
# before any Thing exists, and a Thing, a Species, an effect read with it too.
#
# The id writes the whole chain (D9b, sw1:R4): its def, the Things it inherits
# from, and its name, `Thing.raquete.esquerda` is the Thing `esquerda`, a heir
# of `raquete`, a heir of the native `thing`. An id with no dot is a name.
#
# The first word is the type, in CamelCase, and every other word is lower case
# (D19, "ok p tudo"): `Interval.perfect_fourth`, `MapTemplate.ilha`. So a type
# and a Thing never share a name: `Ref.interval` is the Thing `interval`, of the
# type `Ref`, and `Musician.musician` a Thing named as its type. The library
# keeps a type in snake case, `map_template`, as the natives and the Defs are
# named; `key` is an id as it is kept.
#
# The merge (Mesclar, J188; before D12a, ThingVariant): a dictionary over a
# dictionary merges key by key, a list over a list joins it, and any other
# value stands in for the inherited one, unless it is a text that opens with
# the symbol of an operation, which works on the inherited value: "+1" over 2
# is 3. A dictionary of one key, the symbol of an operation that takes lists,
# over a list is that operation: {"+": [...]}. A text that opens with "=" is
# the text after it, verbatim: "=+10" is "+10". The operations are
# ThingOperators, kept by their symbol: Drive registers the scripts of their
# folder at boot (`operators` in engine.json), and a mod may register one of
# its own. A text takes the longest symbol it opens with that leaves an operand
# after it, so a "+>" is never read as a "+".
#
# An operation always combines (D49, tcs:R10, "o operador sempre indica
# combinar [...] a interrupção é o valor sem o operador"). Over nothing it
# waits, the text as written: the merge never works it on nothing, so "-5" is
# "-5" and "+1 soldado" is "+1 soldado". A number operation, "+", "-", "*" or
# "/" with a number (`ThingOperator.counts`), over another that waits joins it,
# the sums added and the products multiplied apart: "*0.4" then "*0.3" is
# "*0.12", and "+2" then "*3" is "+2*3", as is "*3" then "+2". Over a number,
# what waits gives (number + sum) × product, the count the Tag makes of two
# changes on one host, so a parent's and a child's `mods` change the host as
# two Tags would. A value with no operation stops the chain, and "=*.3" drops
# what came from above and starts another that waits. `pending` reads what
# waits; any other operation works on a value as its operator says.
#
# A Species combines two values of a field its own way (`combine`), and the
# native combination is this merge.
class_name Content
extends RefCounted

## The dot of an id, between the links of its chain.
const ID_DOT := "."
## The text that writes the rest verbatim.
const ESCAPE := "="

static var _operators: Dictionary = {}  # symbol -> ThingOperator

## The name of an id, its last link, in lower case: `esquerda` for
## `thing.raquete.esquerda`.
static func name_of(id: String) -> String:
	var key: String = String(id).strip_edges().to_lower()
	var at: int = key.rfind(ID_DOT)
	return key if at < 0 else key.substr(at + ID_DOT.length())

## The name of the Thing an id inherits from, the link before its name: `raquete`
## for `Thing.raquete.esquerda`, the type `map_template` for `MapTemplate.ilha`;
## "" for a name.
static func parent_of(id: String) -> String:
	var kept: String = key(id)
	var at: int = kept.rfind(ID_DOT)
	return "" if at < 0 else name_of(kept.substr(0, at))

## An id as the library keeps it: its type in snake case, `MapTemplate.Ilha` is
## `map_template.ilha`; a name, or any other word, in lower case.
static func key(id: String) -> String:
	var text: String = String(id).strip_edges()
	var at: int = text.find(ID_DOT)
	if at < 0:
		return text.to_lower()
	return type_key(text.substr(0, at)) + text.substr(at).to_lower()

## A type as the library keeps it: `MapTemplate` is `map_template`, `Thing` is
## `thing`; a word written in lower case stays as it is.
static func type_key(word: String) -> String:
	if word == "" or word[0] == word[0].to_lower():
		return word.to_lower()
	return word.to_snake_case()

## Whether an id with a dot writes its type as a type: its first word in
## CamelCase. A name has no type to write.
static func typed(id: String) -> bool:
	var text: String = String(id).strip_edges()
	return not text.contains(ID_DOT) or (text[0] != text[0].to_lower())

## An id as content writes it: its type in CamelCase. `map_template.ilha` is
## `MapTemplate.ilha`.
static func written(id: String) -> String:
	var kept: String = key(id)
	var at: int = kept.find(ID_DOT)
	if at < 0:
		return kept
	return kept.substr(0, at).to_pascal_case() + kept.substr(at)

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
			return _operate(base, text, op)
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

## What a number operation that waits counts (D49): [its sum, its product].
## It is one operation that counts with a number, or more, one after the
## other, as the merge writes them: "*0.3" is [0, 0.3], "-2" is [-2, 1],
## "/4" is [0, 0.25], "+3*1.5" is [3, 1.5]. Empty for any other value: a
## number, a text such as "+1 soldado", an operation that does not count.
static func pending(value: Variant) -> PackedFloat64Array:
	if not value is String:
		return PackedFloat64Array()
	return _counted(value as String)

## A number operation that waits, as the merge writes it (D49): its sum, then
## its product, "+3*1.5"; "+3" or "-3" when it multiplies by 1, "*1.5" when
## it adds nothing.
static func pending_text(sum: float, product: float) -> String:
	var added: String = ("-" if sum < 0.0 else "+") + _number(absf(sum))
	if product == 1.0:
		return added
	var times: String = "*" + _number(product)
	return times if sum == 0.0 else added + times

# --- Library ---

# An operation over the value inherited (D49). Over nothing it waits, as
# written. A number operation over another that waits joins it; over a number
# it gives the number, one operation as its operator works it, more than one
# as (number + sum) × product. Any other works as its operator says.
static func _operate(base: Variant, text: String, op: ThingOperator) -> Variant:
	if base == null:
		return text
	var operand: String = text.substr(op.symbol().length())
	var waiting: PackedFloat64Array = pending(text)
	if waiting.is_empty():
		return op.apply(base, operand)
	if base is int or base is float:
		if operand.strip_edges().is_valid_float():
			return op.apply(base, operand)
		return (float(base) + waiting[0]) * waiting[1]
	var below: PackedFloat64Array = pending(base)
	if not below.is_empty():
		return pending_text(below[0] + waiting[0], below[1] * waiting[1])
	return op.apply(base, operand)

# The sum and the product of a text of number operations, one after the other;
# empty when it is not one.
static func _counted(text: String) -> PackedFloat64Array:
	var none := PackedFloat64Array()
	var op: ThingOperator = operator_of(text)
	if op == null:
		return none
	var operand: String = text.substr(op.symbol().length())
	if operand.strip_edges().is_valid_float():
		return op.counts(float(operand.strip_edges()))
	# More than one: the first operand ends where the next operation begins,
	# the longest number first, so "1e-05" keeps the sign of its exponent.
	for at: int in range(operand.length() - 1, 0, -1):
		var head: String = operand.substr(0, at).strip_edges()
		if not head.is_valid_float():
			continue
		var first: PackedFloat64Array = op.counts(float(head))
		if first.is_empty():
			return none
		var rest: PackedFloat64Array = _counted(operand.substr(at).strip_edges())
		if not rest.is_empty():
			return PackedFloat64Array([first[0] + rest[0], first[1] * rest[1]])
	return none

# A number as a pending text writes it: a whole number with no point, any
# other with every digit it needs to read back the same.
static func _number(x: float) -> String:
	if x == floorf(x) and absf(x) < 1e15:
		return str(int(x))
	return var_to_str(x)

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

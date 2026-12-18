# Merge — how a layer of a Thing goes over the one below it (D65, SPEC 26: the language layer, below the Things):
# the DefManager reads the Things of the modules with it before any Thing exists, and a Thing, a Field, an effect
# read with it too.
#
# The merge (Mesclar, J188; before D12a, ThingVariant): a dictionary over a
# dictionary merges key by key, a list over a list joins it, and any other
# value stands in for the inherited one, unless it is a text that opens with
# the symbol of an operation, which works on the inherited value: "+1" over 2
# is 3. A dictionary of one key, the symbol of an operation that takes lists,
# over a list is that operation: {"+": [...]}. A text that opens with "=" is
# the text after it, verbatim: "=+10" is "+10". The operations are
# ThingOperators, kept by their symbol (`register`): Drive registers the scripts of their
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
# A Field combines two values of a field its own way (`combine`), and the
# native combination is this merge.
class_name Merge
extends RefCounted

## The text that writes the rest verbatim.
const ESCAPE := "="

static var _operators: Dictionary = {}  # symbol -> ThingOperator

# The operation joins the merge, or takes the place of the one with its symbol.
static func register(op: ThingOperator) -> void:
	if op == null or op.symbol() == "":
		return
	_operators[op.symbol()] = op

# The operation leaves the merge, and its symbol is text again.
static func unregister(symbol: String) -> void:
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

# Content — how the content of a module is written, the format the Drive reads
# its Things in (D14d): the id that writes the whole chain, and the merge of the
# layers of a Thing, with its operations. It sits at the bottom of the library,
# beside Drive and Log: the DefManager reads the Things of the modules with it
# before any Thing exists, and a Thing, a Field, an effect read with it too.
#
# The id writes the whole chain (D9b, sw1:R4): its def, the Things it inherits
# from, and its name, `Thing.raquete.esquerda` is the Thing `esquerda`, a heir
# of `raquete`, a heir of the native `thing`. An id with no dot is a name.
#
# The id has one form (D70, SPEC 26: "eu sou a favor agora de ficar só com uma
# forma"): the library keeps it, compares it and saves it as content writes it,
# `Interval.perfect_fourth`, `MapTemplate.ilha`; snake case is only for the
# names of files and folders, as Python keeps the class `MapTemplate` in
# `map_template.py`. A capital is syntax: a word with one is a root type, and
# only the first word of an id has one (D19). So a type and a Thing never share
# a name: `Ref.interval` is the Thing `interval`, of the type `Ref`, and
# `Musician.musician` a Thing named as its type. A capital anchors a path at the
# root: `Groove.polka.light` is that Thing, found with no search, and heard only
# as itself; `polka.light` and `light` are found by scope, and heard in every
# chain that ends so.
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
# A Field combines two values of a field its own way (`combine`), and the
# native combination is this merge.
#
# The names in the tree (D60, SPEC 25): a Thing is its whole chain, its
# `__qualname__`, `Groove.polka.light`; its name, `__name__`, the last word, is
# unique only among its siblings, so `Groove.baiao.light` lives beside it. A
# reference that opens with a capital is the whole id, and finds its Thing or
# none. Any other is a path, as a name is in Python: its first word is found by
# scope, the rest walks down the children, `polka.light`; a path that one Thing
# ends with finds it. When two do, the scope decides: from a Thing, `near`, its
# own children first, then its parent's, up its chain; then its module, then the
# modules it requires, in the order they load. Two at the same distance are no
# answer: the boot says both (`resolve`, `candidates`). The DefManager hands the
# index at the boot (`use`), and a type registered at runtime joins it
# (`learn`); it is only read after, on any thread.
class_name Content
extends RefCounted

## The dot of an id, between the links of its chain.
const ID_DOT := "."
## The text that writes the rest verbatim.
const ESCAPE := "="

static var _operators: Dictionary = {}  # symbol -> ThingOperator

# The index of the names (D60): name -> the qualnames that end with it;
# qualname -> the rank of the module that wrote it, 0 the active one. The one in
# use is the Drive's (`use`); a DefManager of its own, a test's, keeps its own.
static var _by_name: Dictionary = {}
static var _rank: Dictionary = {}
static var _module: Dictionary = {}

## An index of the names: each qualname as the library keeps it, and the rank
## and the module of the content root that wrote it first.
static func index_of(ranks: Dictionary, modules: Dictionary = {}) -> Dictionary:
	var by_name: Dictionary = {}
	for q: Variant in ranks:
		var name: String = name_of(String(q))
		if not by_name.has(name):
			by_name[name] = []
		(by_name[name] as Array).append(String(q))
	for name: Variant in by_name:
		(by_name[name] as Array).sort()
	return { "by_name": by_name, "rank": ranks.duplicate(), "module": modules.duplicate() }

## The index every reference is found in from now on: the Drive's DefManager
## hands it at the boot, in the place of the one before, runtime types too.
static func use(index: Dictionary) -> void:
	_by_name = index.get("by_name", {})
	_rank = index.get("rank", {})
	_module = index.get("module", {})

## A qualname that joins the index after the boot, a type registered at
## runtime, ranked last; on the main thread, as `register_type` is.
static func learn(qualname: String) -> void:
	var q: String = qualname.strip_edges()
	if q == "" or _rank.has(q):
		return
	var name: String = name_of(q)
	var known: Array = (_by_name.get(name, []) as Array).duplicate()
	known.append(q)
	known.sort()
	var by_name: Dictionary = _by_name.duplicate()
	by_name[name] = known
	_by_name = by_name
	var ranks: Dictionary = _rank.duplicate()
	ranks[q] = 1 << 20
	_rank = ranks

## Whether a qualname is in the index.
static func knows(qualname: String) -> bool:
	return _rank.has(qualname)

## The module that wrote a qualname first; "" for one no module wrote.
static func module_of(qualname: String) -> String:
	return String(_module.get(qualname, ""))

## Whether a qualname is one a reference names (D60, D70): with a capital, the
## qualname itself; else a chain that ends with the path, `polka.light`.
static func matches(qualname: String, path: String) -> bool:
	if is_absolute(path):
		return qualname == path
	return qualname == path or qualname.ends_with(ID_DOT + path)

## Whether a reference opens with a capital, a root type (D70): the whole id,
## anchored at the root, never found by scope.
static func is_absolute(ref: String) -> bool:
	if ref == "":
		return false
	var c: int = ref.unicode_at(0)
	if c < 128:
		return c >= 65 and c <= 90    # A to Z, with no text made: it is asked on every event
	return ref[0] != ref[0].to_lower()

## Every qualname a reference names, sorted: the whole id when it opens with a
## capital, else every chain that ends with the path.
## With `index`, in that one (`index_of`), not the one in use.
static func candidates(ref: String, index: Dictionary = {}) -> Array[String]:
	var out: Array[String] = []
	var k: String = ref.strip_edges()
	if k == "":
		return out
	var by_name: Dictionary = index.get("by_name", {}) if not index.is_empty() else _by_name
	for q: String in by_name.get(name_of(k), []):
		if matches(q, k):
			out.append(q)
	return out

## The qualname a reference names, by scope from `near` (a qualname, or "" for
## the module of the highest priority); "" when no Thing has it, or when two at
## the same distance do.
static func resolve(ref: String, near: String = "", index: Dictionary = {}) -> String:
	var found: Array[String] = candidates(ref, index)
	if found.size() <= 1:
		return found[0] if found.size() == 1 else ""
	var k: String = ref.strip_edges()
	# Its own children, then its parent's, up its chain, as Python's scopes nest.
	var scope: String = near.strip_edges()
	while scope != "":
		if found.has(scope + ID_DOT + k):
			return scope + ID_DOT + k
		var at: int = scope.rfind(ID_DOT)
		scope = "" if at < 0 else scope.substr(0, at)
	# Then its module, then those it requires; a dependency never sees what the
	# modules above it write, unless nothing of its own has the name.
	var ranks: Dictionary = index.get("rank", {}) if not index.is_empty() else _rank
	var from: int = int(ranks.get(near.strip_edges(), 0))
	var best: Array[String] = _nearest(found, from, ranks)
	if best.is_empty():
		best = _nearest(found, 0, ranks)
	return best[0] if best.size() == 1 else ""

# The candidates of the closest rank at or after `from`.
static func _nearest(found: Array[String], from: int, ranks: Dictionary) -> Array[String]:
	var best: Array[String] = []
	var rank: int = -1
	for q: String in found:
		var r: int = int(ranks.get(q, 0))
		if r < from:
			continue
		if rank < 0 or r < rank:
			rank = r
			best = [q]
		elif r == rank:
			best.append(q)
	return best

## The name of an id, its last link: `esquerda` for `Thing.raquete.esquerda`.
static func name_of(id: String) -> String:
	var text: String = id.strip_edges()
	var at: int = text.rfind(ID_DOT)
	return text if at < 0 else text.substr(at + ID_DOT.length())

## The name of the Thing an id inherits from, the link before its name: `raquete`
## for `Thing.raquete.esquerda`, the root type `MapTemplate` for `MapTemplate.ilha`;
## "" for a name.
static func parent_of(id: String) -> String:
	var text: String = id.strip_edges()
	var at: int = text.rfind(ID_DOT)
	return "" if at < 0 else name_of(text.substr(0, at))

## The word an id writes with a capital past its first, or "" (D70): only a root
## type has one, so `Groove.Polka.light` is no id.
static func capital_inside(id: String) -> String:
	var words: PackedStringArray = id.strip_edges().split(ID_DOT)
	for i: int in range(1, words.size()):
		if words[i] != words[i].to_lower():
			return words[i]
	return ""

## How a root type is named from its file (D70): `map_template` is `MapTemplate`,
## as Python keeps the class `MapTemplate` in `map_template.py`.
static func type_of_file(basename: String) -> String:
	return basename.strip_edges().to_pascal_case()

## An id as it would be written with its root type in a capital (D70), for the
## line that says how to write one in snake case: `thing.bola` is `Thing.bola`.
static func with_capital(id: String) -> String:
	var text: String = id.strip_edges()
	var at: int = text.find(ID_DOT)
	return text if at < 0 else type_of_file(text.substr(0, at)) + text.substr(at)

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

# Tests for the merge of inherited data: a Thing's data over its ancestor's,
# as ThingVariant merges it. "+1" over an inherited 2 is 3; a text, a yes or
# no and a list each take the operation their own way; "=" escapes a text.
#
# The operations are not ThingVariant's (J133): each is a ThingOperator, a
# script of the folder Drive reads at boot, so a new operation enters as a
# script of its own, and a new type of value as a line from outside,
# `ThingVariant.operator("+").on(TYPE_X, fn)`. The tests that add one take it
# out again.
#
# Every result is checked with its type (`_gives`): Godot cannot compare a
# text with a number, and an assert_eq between them raises an error instead
# of failing, so the test would pass.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

# "At least", a test operation the game does not have: "+>5" over 3 is 5,
# and over 7 stays 7.
class AtLeast extends ThingOperator:
	func _init() -> void:
		on_number(_at_least)

	func symbol() -> String:
		return "+>"

	func _at_least(base: float, operand: float) -> Variant:
		return maxf(base, operand)

func tests() -> Array:
	return [
		"test_each_operator_works_on_the_type_of_the_inherited_value",
		"test_a_list_joins_or_merges_place_by_place",
		"test_a_list_loses_the_items_a_minus_names",
		"test_the_operators_are_the_scripts_of_their_folder",
		"test_a_new_operator_enters_without_touching_the_merge",
		"test_a_new_type_enters_without_touching_the_operator",
	]

# What each operation does to an inherited value depends on the type of that
# value: a number takes the arithmetic, a text takes "+" as an append, a yes
# or no takes "+" as or and "*" as and, and where the operation has nothing
# to do, the operand stands in. Every case is [inherited, given, result], and
# the result must have the type it has here: an int that takes a number turns
# into a float, an operand that is no number leaves the inherited value as it
# was, and "-5" with nothing inherited is 5, for the sign is the operation.
func test_each_operator_works_on_the_type_of_the_inherited_value(h: TestHelper) -> void:
	var cases: Array = [
		[2.0, "+1", 3.0],
		[2.0, "-0.5", 1.5],
		[2.0, "*3", 6.0],
		[3.0, "/2", 1.5],
		[3.0, "/0", 3.0],
		[2, "+1", 3.0],
		[2, "+x", 2],
		[2.0, "+ 1 ", 3.0],
		["iron", "+clad", "ironclad"],
		["iron", "-clad", "clad"],
		["iron", "*2", "2"],
		["iron", "/x", "x"],
		[false, "+true", true],
		[true, "+0", true],
		[true, "*false", false],
		[true, "*1", true],
		[true, "-false", false],
		[false, "/1", true],
		[null, "+5", 5.0],
		[null, "-5", 5.0],
		[null, "+true", true],
		[null, "*FALSE", false],
		[null, "+word", "word"],
		[["a"], "+2", 2.0],
		[2.0, "=+10", "+10"],
		[2.0, "+", "+"],
		[2.0, "five", "five"],
		[2.0, 5.0, 5.0],
		[2.0, true, true],
		[2.0, null, 2.0],
	]
	for case: Array in cases:
		_gives(h, ThingVariant.merge(case[0], case[1]), case[2],
			"%s over %s" % [_shown(case[1]), _shown(case[0])])

# A list given over a list joins it, and so does {"+": [...]}, with nothing
# inherited too; {"*": [...]} merges place by place, each place as a value of
# its own, and the places it does not give stay as inherited. A symbol whose
# operation handles no list, "/", is a key like any other. A dictionary over a
# dictionary merges key by key, and the inherited data is never touched.
func test_a_list_joins_or_merges_place_by_place(h: TestHelper) -> void:
	_gives(h, ThingVariant.merge(["a", "b"], {"+": ["c"]}), ["a", "b", "c"],
		"{\"+\": [...]} puts its items after the inherited ones")
	_gives(h, ThingVariant.merge(null, {"+": ["c"]}), ["c"], "with nothing inherited, it is the list given")
	_gives(h, ThingVariant.merge(["a", "b"], ["c"]), ["a", "b", "c"], "a plain list joins the inherited one too")
	_gives(h, ThingVariant.merge([2.0, 5.0], {"*": ["+1"]}), [3.0, 5.0],
		"{\"*\": [...]} merges place by place, and keeps the places it does not give")
	_gives(h, ThingVariant.merge([{ "hp": 10.0, "name": "scrap" }], {"*": [{ "hp": "+5" }]}),
		[{ "hp": 15.0, "name": "scrap" }], "a place that holds a dictionary merges key by key")
	_gives(h, ThingVariant.merge(["x"], {"*": ["a", "b"]}), ["a", "b"],
		"and a place past the inherited list is the value given")
	_gives(h, ThingVariant.merge(["a", "b"], {"/": ["a"]}), {"/": ["a"]},
		"\"/\" handles no list, so {\"/\": [...]} is a dictionary like any other")
	var inherited: Dictionary = { "a": { "b": 1.0, "c": 2.0 } }
	_gives(h, ThingVariant.merge(inherited, { "a": { "b": "+1" } }), { "a": { "b": 2.0, "c": 2.0 } },
		"a dictionary over a dictionary merges key by key, deep")
	_gives(h, inherited, { "a": { "b": 1.0, "c": 2.0 } }, "and the inherited data stays as it was")

# {"-": [...]} over a list takes out each item it names, every time it comes,
# and keeps the rest in its order; an item the list does not have changes
# nothing, and with nothing inherited the list is empty. Inside a Thing's data
# too: a heir or a mod's patch takes one part out and leaves the others, where
# before J204 it took the whole list away.
func test_a_list_loses_the_items_a_minus_names(h: TestHelper) -> void:
	_gives(h, ThingVariant.merge(["a", "b", "a", "c"], {"-": ["a"]}), ["b", "c"],
		"{\"-\": [...]} takes out each item it names, every time it comes")
	_gives(h, ThingVariant.merge(["a", "b"], {"-": ["z"]}), ["a", "b"], "an item the list does not have changes nothing")
	_gives(h, ThingVariant.merge(null, {"-": ["a"]}), [], "with nothing inherited, the list is empty")
	_gives(h, ThingVariant.merge({ "inside": ["shelter", "founder"], "cost": 3.0 }, { "inside": {"-": ["shelter"]} }),
		{ "inside": ["founder"], "cost": 3.0 }, "inside a Thing's data, one Thing inside goes and the rest stays")

# The operations are the scripts of the folder Drive reads at boot, each a
# ThingOperator registered by its symbol, the four and no other. The merge
# knows none of its own: without them, "+1" over 2 is the text "+1".
func test_the_operators_are_the_scripts_of_their_folder(h: TestHelper) -> void:
	var folder: String = (Drive._m(PathManager.ID) as PathManager).operators_root()
	var found: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension() != "gd":
			continue
		var script: Script = load(folder.path_join(file)) as Script
		var op: Object = script.new() if script != null else null
		h.assert_true(op is ThingOperator, "%s is an operation of the merge" % file)
		if not op is ThingOperator:
			continue
		var symbol: String = (op as ThingOperator).symbol()
		found.append(symbol)
		var registered: ThingOperator = ThingVariant.operator(symbol)
		h.assert_true(registered != null and registered.get_script() == script,
			"%s is the operation of \"%s\" in the merge" % [file, symbol])
	found.sort()
	var held: Array[String] = ThingVariant.symbols()
	held.sort()
	_gives(h, found, ["*", "+", "-", "/"] as Array[String], "the folder holds the four")
	_gives(h, held, found, "and the merge holds the operations of the folder, no other")
	var taken: Array[ThingOperator] = []
	for symbol: String in found:
		taken.append(ThingVariant.operator(symbol))
		ThingVariant.unregister_operator(symbol)
	_gives(h, ThingVariant.merge(2.0, "+1"), "+1", "without them, the merge knows no operation of its own")
	for back: ThingOperator in taken:
		ThingVariant.register_operator(back)
	_gives(h, ThingVariant.merge(2.0, "+1"), 3.0, "and with them back, \"+1\" adds again")

# A new operation is a ThingOperator of its own, registered by its symbol:
# the merge takes it with no change. A text takes the longest symbol it opens
# with, so "+>5" is "at least 5", and "+5" still adds.
func test_a_new_operator_enters_without_touching_the_merge(h: TestHelper) -> void:
	_gives(h, ThingVariant.merge(3.0, "+>5"), 3.0, "before it enters, \"+>5\" is a \"+\" with no number, and 3 stays")
	ThingVariant.register_operator(AtLeast.new())
	_gives(h, ThingVariant.merge(3.0, "+>5"), 5.0, "at least 5, over 3, is 5")
	_gives(h, ThingVariant.merge(7.0, "+>5"), 7.0, "and over 7 stays 7")
	_gives(h, ThingVariant.merge({ "armor": 3.0 }, { "armor": "+>5" }), { "armor": 5.0 }, "inside a Thing's data too")
	_gives(h, ThingVariant.merge(3.0, "+5"), 8.0, "and \"+\" still adds")
	ThingVariant.unregister_operator("+>")
	h.assert_true(ThingVariant.operator("+>") == null, "and it leaves as it came")
	_gives(h, ThingVariant.merge(3.0, "+>5"), 3.0, "with the merge as it was")

# A new type of value enters from outside, as a line in the table of an
# operation: taught, "+" moves a place on the map, and still adds numbers.
func test_a_new_type_enters_without_touching_the_operator(h: TestHelper) -> void:
	var add: ThingOperator = ThingVariant.operator("+")
	h.assert_true(add != null, "the merge has a \"+\"")
	if add == null:
		return
	var place: Vector2i = Vector2i(1, 2)
	_gives(h, ThingVariant.merge(place, "+3,4"), "3,4", "before, \"+\" does not know a place, and the operand stands in")
	add.on(TYPE_VECTOR2I, _shift)
	_gives(h, ThingVariant.merge(place, "+3,4"), Vector2i(4, 6), "taught, \"+\" moves a place")
	_gives(h, ThingVariant.merge({ "at": place }, { "at": "+3,4" }), { "at": Vector2i(4, 6) }, "inside a Thing's data too")
	_gives(h, ThingVariant.merge(2.0, "+1"), 3.0, "and it still adds numbers")
	add.off(TYPE_VECTOR2I)
	_gives(h, ThingVariant.merge(place, "+3,4"), "3,4", "and the type leaves as it came")

# --- helpers ---

# The merge gave what it should, and of the same type.
func _gives(h: TestHelper, got: Variant, expected: Variant, msg: String) -> void:
	h.assert_true(typeof(got) == typeof(expected) and got == expected,
		"%s: expected %s, got %s" % [msg, _shown(expected), _shown(got)])

# A value as GDScript writes it, its type in sight: "2" is a text, 2.0 a float.
func _shown(value: Variant) -> String:
	return var_to_str(value).replace("\n", " ")

# "+3,4" over a place: the place moved 3 across and 4 down.
func _shift(base: Vector2i, operand: String) -> Variant:
	var parts: PackedStringArray = operand.split(",")
	return base + Vector2i(parts[0].to_int(), parts[1].to_int())

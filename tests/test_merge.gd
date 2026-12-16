# Tests for the merge of inherited data: a Thing's data over its ancestor's,
# as Species merges it. "+1" over an inherited 2 is 3; a text, a yes or
# no and a list each take the operation their own way; "=" escapes a text.
#
# The operations are not Species's (J133): each is a ThingOperator, a
# script of the folder Drive reads at boot, so a new operation enters as a
# script of its own, and a new type of value as a line from outside,
# `Content.operator("+").on(TYPE_X, fn)`. The tests that add one take it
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
		"test_an_operation_combines_until_a_value_with_none_stops_it",
		"test_what_waits_is_a_sum_and_a_product_apart",
		"test_the_escape_drops_what_came_from_above_and_starts_again",
		"test_an_operation_on_no_number_over_nothing_stays_the_text",
		"test_a_parent_and_a_child_in_mods_change_the_host_as_two_tags",
		"test_a_plain_field_that_ends_waiting_warns",
	]

# What each operation does to an inherited value depends on the type of that
# value: a number takes the arithmetic, a text takes "+" as an append, a yes
# or no takes "+" as or and "*" as and, and where the operation has nothing
# to do, the operand stands in. Every case is [inherited, given, result], and
# the result must have the type it has here: an int that takes a number turns
# into a float, an operand that is no number leaves the inherited value as it
# was, and with nothing inherited an operation waits, as written (D49): "-5"
# is "-5", and "+word" keeps its "+".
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
		[null, "+5", "+5"],
		[null, "-5", "-5"],
		[null, "+true", "+true"],
		[null, "*FALSE", "*FALSE"],
		[null, "+word", "+word"],
		[["a"], "+2", 2.0],
		[2.0, "=+10", "+10"],
		[2.0, "+", "+"],
		[2.0, "five", "five"],
		[2.0, 5.0, 5.0],
		[2.0, true, true],
		[2.0, null, 2.0],
	]
	for case: Array in cases:
		_gives(h, Content.merge(case[0], case[1]), case[2],
			"%s over %s" % [_shown(case[1]), _shown(case[0])])

# A list given over a list joins it, and so does {"+": [...]}, with nothing
# inherited too; {"*": [...]} merges place by place, each place as a value of
# its own, and the places it does not give stay as inherited. A symbol whose
# operation handles no list, "/", is a key like any other. A dictionary over a
# dictionary merges key by key, and the inherited data is never touched.
func test_a_list_joins_or_merges_place_by_place(h: TestHelper) -> void:
	_gives(h, Content.merge(["a", "b"], {"+": ["c"]}), ["a", "b", "c"],
		"{\"+\": [...]} puts its items after the inherited ones")
	_gives(h, Content.merge(null, {"+": ["c"]}), ["c"], "with nothing inherited, it is the list given")
	_gives(h, Content.merge(["a", "b"], ["c"]), ["a", "b", "c"], "a plain list joins the inherited one too")
	_gives(h, Content.merge([2.0, 5.0], {"*": ["+1"]}), [3.0, 5.0],
		"{\"*\": [...]} merges place by place, and keeps the places it does not give")
	_gives(h, Content.merge([{ "hp": 10.0, "name": "scrap" }], {"*": [{ "hp": "+5" }]}),
		[{ "hp": 15.0, "name": "scrap" }], "a place that holds a dictionary merges key by key")
	_gives(h, Content.merge(["x"], {"*": ["a", "b"]}), ["a", "b"],
		"and a place past the inherited list is the value given")
	_gives(h, Content.merge(["a", "b"], {"/": ["a"]}), {"/": ["a"]},
		"\"/\" handles no list, so {\"/\": [...]} is a dictionary like any other")
	var inherited: Dictionary = { "a": { "b": 1.0, "c": 2.0 } }
	_gives(h, Content.merge(inherited, { "a": { "b": "+1" } }), { "a": { "b": 2.0, "c": 2.0 } },
		"a dictionary over a dictionary merges key by key, deep")
	_gives(h, inherited, { "a": { "b": 1.0, "c": 2.0 } }, "and the inherited data stays as it was")

# {"-": [...]} over a list takes out each item it names, every time it comes,
# and keeps the rest in its order; an item the list does not have changes
# nothing, and with nothing inherited the list is empty. Inside a Thing's data
# too: a heir or a mod's patch takes one part out and leaves the others, where
# before J204 it took the whole list away.
func test_a_list_loses_the_items_a_minus_names(h: TestHelper) -> void:
	_gives(h, Content.merge(["a", "b", "a", "c"], {"-": ["a"]}), ["b", "c"],
		"{\"-\": [...]} takes out each item it names, every time it comes")
	_gives(h, Content.merge(["a", "b"], {"-": ["z"]}), ["a", "b"], "an item the list does not have changes nothing")
	_gives(h, Content.merge(null, {"-": ["a"]}), [], "with nothing inherited, the list is empty")
	_gives(h, Content.merge({ "has": ["shelter", "founder"], "cost": 3.0 }, { "has": {"-": ["shelter"]} }),
		{ "has": ["founder"], "cost": 3.0 }, "in a Thing's data, one Thing it has goes and the rest stays")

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
		var registered: ThingOperator = Content.operator(symbol)
		h.assert_true(registered != null and registered.get_script() == script,
			"%s is the operation of \"%s\" in the merge" % [file, symbol])
	found.sort()
	var held: Array[String] = Content.symbols()
	held.sort()
	_gives(h, found, ["*", "+", "-", "/"] as Array[String], "the folder holds the four")
	_gives(h, held, found, "and the merge holds the operations of the folder, no other")
	var taken: Array[ThingOperator] = []
	for symbol: String in found:
		taken.append(Content.operator(symbol))
		Content.unregister_operator(symbol)
	_gives(h, Content.merge(2.0, "+1"), "+1", "without them, the merge knows no operation of its own")
	for back: ThingOperator in taken:
		Content.register_operator(back)
	_gives(h, Content.merge(2.0, "+1"), 3.0, "and with them back, \"+1\" adds again")

# A new operation is a ThingOperator of its own, registered by its symbol:
# the merge takes it with no change. A text takes the longest symbol it opens
# with, so "+>5" is "at least 5", and "+5" still adds.
func test_a_new_operator_enters_without_touching_the_merge(h: TestHelper) -> void:
	_gives(h, Content.merge(3.0, "+>5"), 3.0, "before it enters, \"+>5\" is a \"+\" with no number, and 3 stays")
	Content.register_operator(AtLeast.new())
	_gives(h, Content.merge(3.0, "+>5"), 5.0, "at least 5, over 3, is 5")
	_gives(h, Content.merge(7.0, "+>5"), 7.0, "and over 7 stays 7")
	_gives(h, Content.merge({ "armor": 3.0 }, { "armor": "+>5" }), { "armor": 5.0 }, "inside a Thing's data too")
	_gives(h, Content.merge(3.0, "+5"), 8.0, "and \"+\" still adds")
	Content.unregister_operator("+>")
	h.assert_true(Content.operator("+>") == null, "and it leaves as it came")
	_gives(h, Content.merge(3.0, "+>5"), 3.0, "with the merge as it was")

# A new type of value enters from outside, as a line in the table of an
# operation: taught, "+" moves a place on the map, and still adds numbers.
func test_a_new_type_enters_without_touching_the_operator(h: TestHelper) -> void:
	var add: ThingOperator = Content.operator("+")
	h.assert_true(add != null, "the merge has a \"+\"")
	if add == null:
		return
	var place: Vector2i = Vector2i(1, 2)
	_gives(h, Content.merge(place, "+3,4"), "3,4", "before, \"+\" does not know a place, and the operand stands in")
	add.on(TYPE_VECTOR2I, _shift)
	_gives(h, Content.merge(place, "+3,4"), Vector2i(4, 6), "taught, \"+\" moves a place")
	_gives(h, Content.merge({ "at": place }, { "at": "+3,4" }), { "at": Vector2i(4, 6) }, "inside a Thing's data too")
	_gives(h, Content.merge(2.0, "+1"), 3.0, "and it still adds numbers")
	add.off(TYPE_VECTOR2I)
	_gives(h, Content.merge(place, "+3,4"), "3,4", "and the type leaves as it came")

# The operation always combines (D49, tcs:R10, "o operador sempre indica combinar, entao *0.4 *0.3 pra mim deveria
# dar 0.12. a interrupção é o valor sem o operador"): "*0.4" then "*0.3" is "*0.12", waiting for a number; 0.4, then
# "*0.2", is 0.08, and a 0.5 after it is 0.5, for a value with no operation stops the chain. Down a chain of Things
# too: each heir's field over its parent's.
func test_an_operation_combines_until_a_value_with_none_stops_it(h: TestHelper) -> void:
	_gives(h, _chain(["*0.4", "*0.3"]), "*0.12", "\"*0.4\" then \"*0.3\" waits as \"*0.12\"")
	_near(h, _chain([0.4, "*0.2"]), 0.08, "0.4 then \"*0.2\" is 0.08")
	_gives(h, _chain([0.4, "*0.2", 0.5]), 0.5, "and a 0.5 after it is 0.5")
	_near(h, _chain([0.4, "*0.2", 0.5, "*0.5"]), 0.25, "and an operation after the 0.5 works on it")
	_register([{ "id": "Thing.pacato", "calma": 0.4 }, { "id": "Thing.pacato.manso", "calma": "*0.2" },
		{ "id": "Thing.pacato.manso.firme", "calma": 0.5 }, { "id": "Thing.pacato.manso.firme.brando", "calma": "*0.3" },
		{ "id": "Thing.pacato.manso.firme.brando.mole", "calma": "*0.5" }])
	_near(h, (God.things.create("manso") as Thing).data["calma"], 0.08, "a heir's \"*0.2\" over its parent's 0.4 is 0.08")
	_gives(h, (God.things.create("firme") as Thing).data["calma"], 0.5, "the next heir's 0.5 stops the chain")
	_near(h, (God.things.create("mole") as Thing).data["calma"], 0.075, "and \"*0.3\" then \"*0.5\" work on it: 0.075")
	_forget()

# What waits keeps a sum and a product apart ("os aditivos se adicionam e os multiplicativos se multiplicam e combinam
# no final"): "-" goes in the sum, "/" in the product, and over a number it gives (number + sum) × product, whatever
# the order they were written in. A single operation over a number works as before.
func test_what_waits_is_a_sum_and_a_product_apart(h: TestHelper) -> void:
	_gives(h, _chain(["+2", "*3"]), "+2*3", "\"+2\" then \"*3\" waits as a sum and a product")
	_gives(h, _chain(["*3", "+2"]), "+2*3", "and so does \"*3\" then \"+2\"")
	_gives(h, Content.merge(1.0, _chain(["+2", "*3"])), 9.0, "over 1 they give (1 + 2) × 3, 9")
	_gives(h, Content.merge(1.0, _chain(["*3", "+2"])), 9.0, "in either order")
	_gives(h, Content.pending(_chain(["+2", "*3", "+1", "*0.5"])), PackedFloat64Array([3.0, 1.5]),
		"\"+2\", \"*3\", \"+1\", \"*0.5\" wait as the sum 3 and the product 1.5")
	_gives(h, Content.pending(_chain(["-1", "/4"])), PackedFloat64Array([-1.0, 0.25]),
		"\"-1\" goes in the sum, \"/4\" in the product")
	_gives(h, Content.pending("*.3"), PackedFloat64Array([0.0, 0.3]), "\".3\" is a number, 0.3")
	_gives(h, Content.pending("/0"), PackedFloat64Array([0.0, 1.0]), "and \"/0\" leaves the product as it was")
	_gives(h, _chain(["+2", "-2"]), "+0", "a sum that comes back to 0 still waits")
	_gives(h, Content.pending_text(-1.5, 2.0), "-1.5*2", "a sum below 0 is written with its \"-\"")
	_gives(h, Content.pending(Content.pending_text(0.1 + 0.2, 1.0 / 3.0)),
		PackedFloat64Array([0.1 + 0.2, 1.0 / 3.0]), "and what is written reads back the same")
	_gives(h, Content.merge(2.0, "/3"), 2.0 / 3.0, "one operation over a number works as its operator does")
	_gives(h, Content.pending(5.0), PackedFloat64Array(), "a number does not wait")

# "se eu quero zerar e iniciar um novo multiplicativo, eh =*.3": the escape drops what came from above, and what it
# leaves, "*.3", waits again, so the operations below it combine with it.
func test_the_escape_drops_what_came_from_above_and_starts_again(h: TestHelper) -> void:
	_gives(h, _chain(["*0.4", "=*.3"]), "*.3", "\"=*.3\" over \"*0.4\" is \"*.3\"")
	_gives(h, _chain(["*0.4", "=*.3", "*2"]), "*0.6", "and a \"*2\" after it waits as \"*0.6\"")
	_gives(h, _chain([0.4, "=*.3"]), "*.3", "over a number too: the escape drops it")

# An operation whose operand is no number waits as written over nothing: a text of the content such as "+1 soldado"
# keeps its "+", where the merge read it as "1 soldado" before D49. Over a value it works as before.
func test_an_operation_on_no_number_over_nothing_stays_the_text(h: TestHelper) -> void:
	_gives(h, Content.merge(null, "+1 soldado"), "+1 soldado", "\"+1 soldado\" over nothing is the text as written")
	_gives(h, Content.pending("+1 soldado"), PackedFloat64Array(), "and it waits for no number")
	_gives(h, Content.merge("x", "+1 soldado"), "x1 soldado", "over a text, \"+\" still appends")
	_register([{ "id": "Thing.cartaz", "texto": "ok" }, { "id": "Thing.cartaz.recruta", "um": "+1 soldado" }])
	_gives(h, (God.things.create("recruta") as Thing).data["um"], "+1 soldado",
		"a heir's field its parent lacks keeps the text as written")
	_forget()

# A parent's and a child's `mods` of one field are one change that waits, and change the host as the two would as
# Tags of their own: the tcs's soaked clown, "*0.4" and "*0.3", slows to 0.12 of its speed, not to a speed of 0.3. A
# field the parent's `mods` lack stays an operation, never a value that sets the field. "=*.3" starts again, and its
# heir's "*2" combines with it. "+2" and "*3" give 9 over 1, in either order.
func test_a_parent_and_a_child_in_mods_change_the_host_as_two_tags(h: TestHelper) -> void:
	_register([{ "id": "Thing.mico", "velocidade": 10.0, "pulo": 5.0, "altura": 1.0 },
		{ "id": "Tag.encharcado", "mods": { "velocidade": "*0.4" } },
		{ "id": "Tag.encharcado.atolado", "mods": { "velocidade": "*0.3", "pulo": "*0.8" } },
		{ "id": "Tag.argila", "mods": { "velocidade": "*0.3" } },
		{ "id": "Tag.encharcado.enxuto", "mods": { "velocidade": "=*.3" } },
		{ "id": "Tag.encharcado.enxuto.garoa", "mods": { "velocidade": "*2" } },
		{ "id": "Tag.somado", "mods": { "altura": "+2" } }, { "id": "Tag.somado.triplo", "mods": { "altura": "*3" } },
		{ "id": "Tag.triplicado", "mods": { "altura": "*3" } }, { "id": "Tag.triplicado.somando", "mods": { "altura": "+2" } }])
	var stuck: Tag = God.things.create("atolado") as Tag
	_gives(h, (stuck.data["mods"] as Dictionary)["velocidade"], "*0.12", "the child's mods merge into \"*0.12\"")
	var one: Thing = God.things.create("mico") as Thing
	one.add(stuck)
	_near(h, one.attr("velocidade"), 1.2, "and the clown in the mud runs at 0.12 of its 10")
	var two: Thing = God.things.create("mico") as Thing
	two.add(God.things.create("encharcado") as Tag)
	two.add(God.things.create("argila") as Tag)
	_near(h, two.attr("velocidade"), 1.2, "as with the two as Tags of their own")
	_gives(h, (stuck.data["mods"] as Dictionary)["pulo"], "*0.8", "a field the parent's mods lack stays an operation")
	_near(h, one.attr("pulo"), 4.0, "and changes the host's 5 to 4, never sets it to 0.8")
	var dry: Thing = God.things.create("mico") as Thing
	dry.add(God.things.create("enxuto") as Tag)
	_near(h, dry.attr("velocidade"), 3.0, "\"=*.3\" over the parent's \"*0.4\" changes the host by 0.3")
	var drizzle: Thing = God.things.create("mico") as Thing
	drizzle.add(God.things.create("garoa") as Tag)
	_near(h, drizzle.attr("velocidade"), 6.0, "and its heir's \"*2\" by 0.6")
	var added: Thing = God.things.create("mico") as Thing
	added.add(God.things.create("triplo") as Tag)
	_near(h, added.attr("altura"), 9.0, "\"+2\" then \"*3\" over 1 is 9")
	var tripled: Thing = God.things.create("mico") as Thing
	tripled.add(God.things.create("somando") as Tag)
	_near(h, tripled.attr("altura"), 9.0, "and \"*3\" then \"+2\" too")
	_forget()

# A field that is no `mods` and ends its chain waiting for a number reads as a text, and the boot says so, with the
# Thing and the field; not a field in `mods`, nor one of a species that works the operation itself, as a `box`.
func test_a_plain_field_that_ends_waiting_warns(h: TestHelper) -> void:
	var validator := SpeciesValidator.new()
	var data: Dictionary = { "velocidade": "*0.5", "nome": "+1 soldado", "pulo": 5.0, "mods": { "pulo": "*2" },
		"vida": "+1", "species": { "vida": "box" } }
	h.assert_eq(validator.pending_of("thing.mico", data), [
		"Thing 'thing.mico': the field 'velocidade' ends its chain in \"*0.5\", an operation with no number below it (D49), which reads as a text",
	] as Array[String], "the speed waits for a number, and is said; a text, the mods and a box are not")
	_register([{ "id": "Thing.pacato", "calma": 0.4 }, { "id": "Thing.pacato.manso", "calma": "*0.2", "ritmo": "*2" }])
	h.assert_eq(validator.pending_of("thing.pacato.manso", God.things.type_of("manso").data), [
		"Thing 'thing.pacato.manso': the field 'ritmo' ends its chain in \"*2\", an operation with no number below it (D49), which reads as a text",
	] as Array[String], "down a chain, the field with a number under it is not said, the one with none is")
	_forget()
	h.assert_eq(validator.validate(God.things), [] as Array[String], "and the rally ends no field waiting")

# --- helpers ---

# Each value merged over the one before, from nothing: a chain of heirs, the parent first.
func _chain(values: Array) -> Variant:
	var out: Variant = null
	for value: Variant in values:
		out = Content.merge(out, value)
	return out

# A number close enough to the one expected, for a product of floats.
func _near(h: TestHelper, got: Variant, expected: float, msg: String) -> void:
	h.assert_true((got is float or got is int) and is_equal_approx(float(got), expected),
		"%s: expected %s, got %s" % [msg, _shown(expected), _shown(got)])

func _register(specs: Array) -> void:
	for spec: Dictionary in specs:
		God.things.register_type(spec)

func _forget() -> void:
	God.things.catalog().clear_runtime_types()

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

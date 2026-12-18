# Tests for D5Star's Defs, the part the 0.18.0 keeps (T16): the id writes the whole chain (D9b), the root
# of the chain is the def, a name is unique, a Thing of the same id changes only what it writes, the folder
# decides nothing, and a declared field names a Thing of its def. They came from Scrap Tribes; the format of
# before (`def`, `ancestor`, `kind`, `parts`), which D9 takes out, stayed there.
#
# Most tests build a module of their own under user://, with a DefManager of their own, so they read the rule
# and not the demo's content.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT := "user://test_defs"

func tests() -> Array:
	return [
		"test_every_id_the_demos_content_names_points_to_a_thing",
		"test_the_folder_does_not_decide_the_def",
		"test_the_id_writes_the_whole_chain",
		"test_a_chain_that_is_not_whole_is_an_error",
		"test_the_keys_of_before_are_errors",
		"test_inside_stops_the_boot_and_says_has",
		"test_the_def_is_the_root_of_the_chain",
		"test_a_def_of_the_game_is_a_root_that_gives_no_data",
		"test_two_things_of_one_name_live_under_different_parents",
		"test_the_type_is_written_in_camel_case",
		"test_a_field_that_writes_an_id_reads_its_type_as_written",
		"test_a_type_and_a_thing_never_share_a_name",
		"test_a_thing_of_the_same_id_changes_only_what_it_writes",
		"test_a_declared_field_reads_lists_keys_and_values",
		"test_a_declared_field_names_a_thing_of_its_def",
		"test_a_capital_past_the_first_word_stops_the_boot",
		"test_a_root_type_of_two_words_is_one_name_everywhere",
		"test_a_test_index_never_touches_the_games",
		"test_the_reader_reads_and_places_nothing",
		"test_the_layers_place_a_patch_with_no_disk",
		"test_a_new_module_is_a_new_database",
	]

# The demo's content holds together: every id it names is a Thing, and the boot warns of nothing.
func test_every_id_the_demos_content_names_points_to_a_thing(h: TestHelper) -> void:
	for module: String in ["rally", "rally_turbo"]:
		h.assert_true(Drive.set_module(module), "%s activates" % module)
		h.assert_eq(God.things.validate(), [] as Array[String], "%s: every id it names is a Thing" % module)

# A Thing in a folder of ideas is what its id says: the folder does not count.
func test_the_folder_does_not_decide_the_def(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("folder", {
		"things/rackets/rackets.json": [{ "id": "Thing.paddle", "size": 8 }],
		"things/little_idea/bat.json": { "id": "Thing.bat", "size": 4 },
	})
	var defs: DefManager = _manager("folder")
	defs.apply_module_overrides([mod])
	var things: KindDef = defs.get_def("Thing") as KindDef
	h.assert_eq(things.ids() if things != null else [] as Array[String], ["bat", "paddle"] as Array[String],
		"both are things, in the order their folders are read")
	h.assert_eq(defs.get_def("LittleIdea"), null, "the folder of ideas is no Def")
	_wipe(ROOT)

# The id of a Thing writes its whole chain (D9b): the Thing is its name, a heir
# of the word before it, and so on up to its def.
func test_the_id_writes_the_whole_chain(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("dotted", {
		"things/birth.json": [
			{ "id": "Mechanic.birth", "max": 3, "rate": 0.5 },
			{ "id": "Mechanic.birth.twins", "max": "+1" },
		],
	})
	var defs: DefManager = _manager("dotted")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	var mechanics: KindDef = defs.get_def("Mechanic") as KindDef
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth", "twins"] as Array[String],
		"each Thing by its name")
	var twins: Dictionary = mechanics.table().get("twins", {}) if mechanics != null else {}
	var most: Variant = twins.get("max")
	h.assert_true(most is float and most == 4.0, "the twins take the birth's max, plus 1: got %s" % var_to_str(most))
	h.assert_eq(twins.get("rate"), 0.5, "and its rate, which they do not write")
	h.assert_eq(defs.thing("Mechanic.birth.twins").get("id"), "Mechanic.birth.twins", "and finds the Thing by its whole id too, its qualname (D60)")
	h.assert_true(defs.thing("Mechanic.twins").is_empty(), "but not by a parent it does not have")
	_wipe(ROOT)

# A chain that skips a link, or names a Thing that is not there, is an error
# with its path, and the Thing is left out.
func test_a_chain_that_is_not_whole_is_an_error(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("broken", {
		"things/birth.json": [
			{ "id": "Mechanic.birth", "max": 3 },
			{ "id": "Birth.twins" },
			{ "id": "Mechanic.labor.twins_too" },
		],
	})
	var defs: DefManager = _manager("broken")
	defs.apply_module_overrides([mod])
	var path: String = mod + "/things/birth.json"
	h.assert_eq(defs.errors(), [
		path + ": 'Birth.twins' writes the type 'Birth', which is the Thing 'Mechanic.birth': write 'Mechanic.birth.twins'",
		path + ": 'Mechanic.labor.twins_too' names 'labor' in its chain, and no Thing is 'Mechanic.labor'",
	] as Array[String], "each is said, with the chain to write")
	var mechanics: KindDef = defs.get_def("Mechanic") as KindDef
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth"] as Array[String],
		"and only the whole chain is placed")
	_wipe(ROOT)

# `def` and `ancestor` are no fields any more: the id says both (D9b); nor
# `mechanics`, `parts` and `kind`: what a Thing has is its `has` (D9c).
func test_the_keys_of_before_are_errors(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("old", {
		"things/old.json": [
			{ "id": "birth", "def": "mechanic", "max": 3 },
			{ "id": "twins", "ancestor": "birth" },
			{ "id": "Thing.house", "mechanics": ["birth"] },
			{ "id": "Thing.hut", "parts": ["birth"] },
			{ "id": "Thing.part", "kind": "part" },
		],
	})
	var defs: DefManager = _manager("old")
	defs.apply_module_overrides([mod])
	var path: String = mod + "/things/old.json"
	h.assert_eq(defs.errors(), [
		path + ": 'birth' writes 'def': the id writes the whole chain, <def>.<...>.<name> (D9b)",
		path + ": 'twins' writes 'ancestor': the id writes the whole chain, <def>.<...>.<name> (D9b)",
		path + ": 'Thing.house' writes 'mechanics': what a Thing has is its 'has' (D9c)",
		path + ": 'Thing.hut' writes 'parts': what a Thing has is its 'has' (D9c)",
		path + ": 'Thing.part' writes 'kind': a Thing is what its chain says, and a mechanic is a heir of 'Mechanic' (D9c)",
	] as Array[String], "each is an error, with its path")
	h.assert_true(defs.get_def("Mechanic") == null and defs.get_def("Thing") == null, "and none is placed")
	_wipe(ROOT)

# What a Thing holds is its `has` (D30, sw1:R16): `inside`, the name of before, stops the boot and says the new one;
# the Thing is not placed.
func test_inside_stops_the_boot_and_says_has(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("inside", {
		"things/box.json": [
			{ "id": "Thing.box", "inside": ["Thing.lid"] },
			{ "id": "Thing.lid" },
		],
	})
	var defs: DefManager = _manager("inside")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [
		mod + "/things/box.json: 'Thing.box' writes 'inside': what a Thing has is its 'has' (D30): write 'has'",
	] as Array[String], "the boot stops, with the path and the key to write")
	var things: KindDef = defs.get_def("Thing") as KindDef
	h.assert_eq(things.ids() if things != null else [] as Array[String], ["lid"] as Array[String],
		"and the box is not placed")
	_wipe(ROOT)

# The root of a chain may be a Def of the game rather than a native, as the
# rally's `flow.rally_flow`: the Thing is of that Def, and inherits no data.
func test_a_def_of_the_game_is_a_root_that_gives_no_data(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("game_def", {
		"things/k.json": [{ "id": "K.a", "size": 2 }],
	})
	var defs: DefManager = _manager("game_def")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	var k: KindDef = defs.get_def("K") as KindDef
	h.assert_eq(k.ids() if k != null else [] as Array[String], ["a"] as Array[String], "the Thing is of the Def k")
	h.assert_eq(k.table().get("a", {}) if k != null else {}, { "size": 2.0 }, "with only its own data")
	h.assert_true(not defs.thing("K.a").has("ancestor"), "and no ancestor for the catalog to look for")
	_wipe(ROOT)

# The def of such a Thing is the root of its chain, a native Thing a lib
# registers: a mechanic and its heirs are of the def `mechanic`, and a Thing of
# the game whose chain goes up to `thing` is a `thing`.
func test_the_def_is_the_root_of_the_chain(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("roots", {
		"things/people.json": [
			{ "id": "Thing.consumer", "abstract": true, "needs": 1 },
			{ "id": "Thing.consumer.scrapper", "hp": 10 },
			{ "id": "Thing.consumer.scrapper.civilian", "has": ["birth"] },
			{ "id": "Mechanic.birth", "max": 3 },
		],
	})
	var defs: DefManager = _manager("roots")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	var things: KindDef = defs.get_def("Thing") as KindDef
	var mechanics: KindDef = defs.get_def("Mechanic") as KindDef
	h.assert_eq(things.ids() if things != null else [] as Array[String], ["scrapper", "civilian"] as Array[String],
		"the heirs of the consumer are things, and the template is no row")
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth"] as Array[String],
		"and the birth is a mechanic")
	var civilian: Dictionary = things.table().get("civilian", {}) if things != null else {}
	h.assert_eq([civilian.get("needs"), civilian.get("hp"), civilian.get("has")], [1.0, 10.0, ["birth"]],
		"the civilian has the consumer's needs, the scrapper's hp and what it has")
	_wipe(ROOT)

# A Thing is its whole chain (D60): two Things of one name live under different
# parents, each in its table. A Thing may take the name of a native: the
# capital keeps `mechanic` and the root type `Mechanic` apart (D70). A chain
# through a Thing that is not there is an error with its path, and is left out.
func test_two_things_of_one_name_live_under_different_parents(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("names", {
		"things/a.json": [
			{ "id": "Mechanic.birth", "max": 3 },
			{ "id": "Thing.birth", "max": 9 },
			{ "id": "Thing.mechanic" },
			{ "id": "Card.loot.big" },
		],
	})
	var defs: DefManager = _manager("names")
	defs.apply_module_overrides([mod])
	var path: String = mod + "/things/a.json"
	h.assert_eq(defs.errors(), [
		path + ": 'Card.loot.big' names 'loot' in its chain, and no Thing is 'Card.loot'",
	] as Array[String], "each is said, with its path")
	var mechanics: KindDef = defs.get_def("Mechanic") as KindDef
	var things: KindDef = defs.get_def("Thing") as KindDef
	h.assert_eq([mechanics.ids() if mechanics != null else [], things.ids() if things != null else []], [["birth"], ["birth", "mechanic"]],
		"each birth lives in its own table, by its name, and the mechanic is a Thing beside the root type Mechanic")
	h.assert_eq([defs.thing("Mechanic.birth").get("max"), defs.thing("Thing.birth").get("max")], [3.0, 9.0],
		"each as it was written, found by its qualname")
	h.assert_eq(defs.thing("birth"), {}, "and the name alone finds neither: it is two")
	_wipe(ROOT)

# The first word of an id is its type, in CamelCase (D19, "ok p tudo"); the library keeps it as content writes it
# (D70). An id that writes its type in lower case is an error, with the id to write.
func test_the_type_is_written_in_camel_case(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("typed", {
		"things/a.json": [{ "id": "thing.bola" }, { "id": "MapTemplate.ilha", "size": 3 }],
	})
	var defs: DefManager = _manager("typed")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [mod + "/things/a.json: 'thing.bola' writes no type: the first word of an id is its type, in CamelCase: write 'Thing.bola' (D19)"] as Array[String],
		"the type in lower case is said, with the id to write")
	var maps: KindDef = defs.get_def("MapTemplate") as KindDef
	h.assert_eq(maps.ids() if maps != null else [] as Array[String], ["ilha"] as Array[String], "MapTemplate is kept as content writes it (D70)")
	h.assert_eq(maps.qualnames() if maps != null else [] as Array[String], ["MapTemplate.ilha"] as Array[String], "its Thing too")
	_wipe(ROOT)

# A field read through `attribute` that writes an id with its type reads it as content writes it (D21, sw1:R10, D70):
# it equals the same id read raw. Every other text is normalised as before.
func test_a_field_that_writes_an_id_reads_its_type_as_written(h: TestHelper) -> void:
	var table := Thing.new()
	table.__qualname__ = "mesa"
	table.data = { "acts": "Event.phase.act", "map": " MapTemplate.ilha ", "kept": "Event.phase.act",
		"side": " Esquerda ", "said": "Olá. Tudo bem", "count": 3 }
	h.assert_eq(table.attribute("acts"), "Event.phase.act", "an id keeps its type")
	h.assert_eq(table.attribute("map"), "MapTemplate.ilha", "a type of two words too, with no space around it")
	h.assert_eq([table.attribute("kept"), table.attribute("side"), table.attribute("said"), table.attribute("count")],
		["Event.phase.act", "esquerda", "olá. tudo bem", 3], "an id with no type, a word, a sentence and a number read as before")
	h.assert_eq(God.things.create("quadra").attribute("dice"), "Thing.dice.rally", "the rally's court reads its die as written")

# A type is no Thing (D19): a declaration of `Ref` takes the name of the type it speaks of, and a Thing may
# have the name of its own type; a type that is the name of a Thing of another type is a chain cut short. The
# declarations are out of the Things' names (D22, sw1:R11): `Ref.interval` beside `Interval.interval`, both placed,
# and the name finds the Thing; the rally's `Ref.lado` beside its `Lado.lado`.
func test_a_type_and_a_thing_never_share_a_name(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("types", {
		"things/a.json": [
			{ "id": "Interval.unison", "semitones": 0 },
			{ "id": "Interval.fifth", "semitones": 7, "inversion": "fourth" },
			{ "id": "Interval.fourth", "semitones": 5, "inversion": "fifth" },
			{ "id": "Ref.interval", "fields": { "inversion": "Interval" } },
			{ "id": "Interval.interval", "semitones": 12, "inversion": "interval" },
			{ "id": "Ref.thing", "fields": { "home": "Interval" } },
			{ "id": "Musician.musician", "energy": 1 },
		],
	})
	var defs: DefManager = _manager("types")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	var intervals: KindDef = defs.get_def("Interval") as KindDef
	h.assert_eq(intervals.ids() if intervals != null else [] as Array[String], ["unison", "fifth", "fourth", "interval"] as Array[String],
		"the Things of the type interval, one named as its type beside its declaration")
	var refs: KindDef = defs.get_def("Ref") as KindDef
	h.assert_eq(refs.ids() if refs != null else [] as Array[String], ["interval", "thing"] as Array[String], "and the declarations named as the type, a native's too")
	var musicians: KindDef = defs.get_def("Musician") as KindDef
	h.assert_eq(musicians.ids() if musicians != null else [] as Array[String], ["musician"] as Array[String], "a Thing named as its type")
	h.assert_eq([defs.thing("interval").get("semitones"), defs.thing("Ref.interval"), defs.thing("thing")], [12.0, {}, {}],
		"the name finds the Thing, and the catalog never reads a declaration")
	_wipe(ROOT)
	h.assert_eq(God.boot_errors(), [] as Array[String], "the rally boots with Ref.lado beside Lado.lado")
	var middle: Type = God.things.type_of("lado")
	h.assert_eq(middle.data.get("oposto") if middle != null else null, "lado", "and the name lado finds the Thing")
	h.assert_true((God.things.def("Ref") as KindDef).ids().has("lado") and (God.things.def("Lado") as KindDef).ids().has("lado"),
		"both placed, each in its def")
	h.assert_eq(String(Validator.things_by_name(Drive.list_all_content()).get("lado", {}).get("id", "")), "Lado.lado",
		"and the validators, which read the content by name, find the Thing")

# Mesclar: the Things read with one name and one def are the layers of one
# Thing, and each changes only what it writes, over what came before it: the
# operators work on that, the lists join, and the Thing keeps its place. A
# patch, only the name and what changes, is a layer of the Thing of its name.
func test_a_thing_of_the_same_id_changes_only_what_it_writes(h: TestHelper) -> void:
	_wipe(ROOT)
	var base: String = _module("layers_base", {
		"things/birth.json": [
			{ "id": "Mechanic.birth", "max": 3, "rate": 0.5, "events": ["born"] },
			{ "id": "Mechanic.birth.twins" },
			{ "id": "Mechanic.drive", "pull": 1 },
		],
	})
	var mod: String = _module("layers_mod", {
		"things/changes.json": [
			{ "id": "birth", "max": "+1", "events": ["twinned"] },
			{ "id": "twins", "rate": "*2" },
			{ "id": "Mechanic.drive", "pull": "+2" },
			{ "id": "ghost", "cost": 1 },
		],
	})
	var defs: DefManager = _manager("layers")
	defs.apply_module_overrides([mod, base])
	var path: String = mod + "/things/changes.json"
	h.assert_eq(defs.errors(), [
		path + ": 'ghost' names no def, and has no ancestor to take one from",
	] as Array[String], "a patch of no Thing is an error")
	var mechanics: KindDef = defs.get_def("Mechanic") as KindDef
	var table: Dictionary = mechanics.table() if mechanics != null else {}
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth", "twins", "drive"] as Array[String],
		"each Thing once, in its place")
	var birth: Dictionary = table.get("birth", {})
	h.assert_eq([birth.get("max"), birth.get("rate"), birth.get("events")], [4.0, 0.5, ["born", "twinned"]],
		"the birth's max plus 1, its rate as it was, and its events joined")
	var twins: Dictionary = table.get("twins", {})
	h.assert_eq([twins.get("max"), twins.get("rate")], [4.0, 1.0],
		"the twins inherit the birth as changed, and their rate is twice the one they inherit")
	h.assert_eq(table.get("drive", {}).get("pull"), 3.0, "a layer with the whole id changes a Thing too")
	h.assert_eq(defs.layers("birth").size(), 2, "the catalog reads the two layers of the birth")
	h.assert_eq(defs.thing("birth").get("max"), 4.0, "and its Thing as they write it")
	_wipe(ROOT)

# A declared field reads one id, each item of a list, each key or each value of
# a dictionary, down the keys of a path; a field that is not there names nothing.
func test_a_declared_field_reads_lists_keys_and_values(h: TestHelper) -> void:
	var data: Dictionary = {
		"element": "chem", "habitat": ["sea", "ruins"], "stats": { "str": 1, "vit": 2 },
		"marks": { "loser": "faction", "victor": "faction" },
		"battle": { "hit": { "stat": "dex" }, "rounds": 3, "dodge": { "stat": "agi" } },
		"start": { "stock": { "scrap": 1 }, "civil": { "chem": 2 } },
	}
	h.assert_eq(Refs.values(data, "element"), [["element", "chem"]], "a field holds one id")
	h.assert_eq(Refs.values(data, "habitat[]"), [["habitat[0]", "sea"], ["habitat[1]", "ruins"]],
		"[] reads each item of a list")
	h.assert_eq(Refs.values(data, "stats{}"), [["stats{}", "str"], ["stats{}", "vit"]],
		"{} reads each key of a dictionary")
	h.assert_eq(Refs.values(data, "marks.*"), [["marks.loser", "faction"], ["marks.victor", "faction"]],
		"* reads each value of a dictionary")
	h.assert_eq(Refs.values(data, "battle.*.stat"), [["battle.hit.stat", "dex"], ["battle.dodge.stat", "agi"]],
		"a path goes down the keys, past the values that have none")
	h.assert_eq(Refs.values(data, "start.*{}"), [["start.stock{}", "scrap"], ["start.civil{}", "chem"]],
		"and the steps go together, each key of each value")
	h.assert_eq(Refs.values(data, "exposure"), [], "a field that is not there names nothing")

# A value is the id of a Thing of the def its field names, one of the names its
# field takes besides, or, for `class`, a class of the project; an empty one
# names nothing. A typo says where it is and what it should have been.
func test_a_declared_field_names_a_thing_of_its_def(h: TestHelper) -> void:
	var fields: Dictionary = {
		"element": "Element", "habitat[]": "Biome", "res": { "def": "Element", "also": ["luxury"] },
		"plays[]": "class", "exposure": "Biome",
	}
	# The Things of each def, given: the rule, not a game's content. A class is one of the project's.
	var known: Dictionary = { "Element": { "chem": true }, "Biome": { "sea": true } }    # as each target is written (D71)
	var right: Dictionary = { "element": "chem", "habitat": ["sea"], "res": "luxury", "plays": ["Match"], "exposure": "" }
	h.assert_eq(Refs.check(right, fields, known, {}), [] as Array[String],
		"a Thing of its def, a name it takes besides, a class, and an empty field that names nothing")
	var wrong: Dictionary = { "element": "chemm", "habitat": ["sea", "see"], "res": "luxuri", "plays": ["Mtach"], "exposure": 3 }
	h.assert_eq(Refs.check(wrong, fields, known, {}), [
		"element 'chemm' is no Element",
		"habitat[1] 'see' is no Biome",
		"res 'luxuri' is no Element",
		"plays[0] 'Mtach' is no class",
		"exposure 3 is no id",
	] as Array[String], "each typo, where it is and what it should have been")

# Only the root type has a capital (D70): one past the first word is no id, said with the id to write.
func test_a_capital_past_the_first_word_stops_the_boot(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("capital", { "things/a.json": [{ "id": "Groove.polka" }, { "id": "Groove.Polka.light" }] })
	var defs: DefManager = _manager("capital")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [mod + "/things/a.json: 'Groove.Polka.light' writes 'Polka' with a capital: only the root type has one (D70): write 'Groove.polka.light'"] as Array[String],
		"the capital inside is said, with the id to write")
	h.assert_eq((defs.get_def("Groove") as KindDef).qualnames() if defs.get_def("Groove") != null else [], ["Groove.polka"] as Array[String],
		"and only the right id is placed")
	_wipe(ROOT)

# A KindDef provided by a script is the table of its root type, named from its file as Python names a class in its
# module (D70): `map_template.gd` is `MapTemplate`, and the Things of `MapTemplate` go to it, no other is inferred.
func test_a_root_type_of_two_words_is_one_name_everywhere(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("two_words", { "things/a.json": [{ "id": "MapTemplate.ilha", "size": 3 }] })
	var defs: DefManager = _manager("two_words", { "map_template": "extends KindDef\n" })
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	h.assert_true(defs.list_ids().has("MapTemplate") and not defs.list_ids().has("map_template"), "the Def is named as its root type: %s" % [defs.list_ids()])
	var maps: KindDef = defs.get_def("MapTemplate") as KindDef
	h.assert_true(maps != null and (maps.get_script() as Script).resource_path.ends_with("/map_template.gd"), "the provided one, from its file")
	h.assert_eq(maps.qualnames() if maps != null else [] as Array[String], ["MapTemplate.ilha"] as Array[String], "and it holds the island")
	_wipe(ROOT)

# A DefManager made apart keeps its own index of the names (D65): it finds its Things by their names, and the
# game's index, the Drive's, never knows them, nor loses its own.
func test_a_test_index_never_touches_the_games(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("apart", { "things/a.json": [{ "id": "Thing.solo" }, { "id": "Thing.solo.leve" }] })
	var defs: DefManager = _manager("apart")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.names.resolve("leve"), "Thing.solo.leve", "the manager apart finds its leve")
	h.assert_true(not DefManager.current().names.knows("Thing.solo.leve") and DefManager.current().names.knows("Thing.bola"),
		"the game's index never knows it, and keeps the rally's ball")
	h.assert_true(defs.names != DefManager.current().names, "each keeps its own")
	_wipe(ROOT)

# The DefReader says what is written (D66): each Thing it took, with its path, its rank, its module and its chain,
# and what the format refused; it works out no def, which is the DefLayers'.
func test_the_reader_reads_and_places_nothing(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("reader", { "things/a.json": [{ "id": "Thing.solo", "size": 2 }, { "id": "thing.sem_tipo" }] })
	var paths := PathManager.new()
	var reader := DefReader.new(paths.files, paths.entries)
	var read: Array[Dictionary] = reader.things([mod])
	h.assert_eq(read.size(), 1, "it takes the Thing the format allows")
	if read.size() == 1:
		h.assert_eq([read[0]["q"], int(read[0]["thing"]["size"]), read[0]["rank"]], ["Thing.solo", 2, 0], "as written, with its rank")
		h.assert_true(not read[0].has("def") and not read[0].has("target"), "and works out no def, nor the Thing a patch changes")
	h.assert_eq(reader.errors.size(), 1, "it refuses the id with no type")
	h.assert_true(reader.errors.size() == 1 and reader.errors[0].contains("writes no type") and reader.error_paths[0].ends_with("/a.json"),
		"saying why, with the path")
	_wipe(ROOT)

# The DefLayers place what was read, with no disk (D66): a patch of a mod is a layer of the Thing its name finds, over
# the base's, and the database answers for it by its name.
func test_the_layers_place_a_patch_with_no_disk(h: TestHelper) -> void:
	var read: Array[Dictionary] = [
		{ "thing": { "id": "Thing.bola", "speed": 2, "size": 4 }, "path": "base.json", "rank": 1, "module": "base",
			"name": "bola", "parent": "Thing", "q": "Thing.bola", "chain": PackedStringArray(["Thing", "bola"]) },
		{ "thing": { "id": "bola", "speed": 5 }, "path": "mod.json", "rank": 0, "module": "mod" },
	]
	var db := DefDatabase.new()
	var layers := DefLayers.new(Drive.natives())
	h.assert_eq(layers.place(read, db), 1, "one Thing, of two layers")
	h.assert_eq(layers.errors, [] as Array[String], "and nothing refused")
	var bola: Dictionary = db.thing("bola")
	h.assert_eq([bola.get("speed"), bola.get("size")], [5, 4], "the patch changes the speed only")
	h.assert_eq(db.paths_of("bola"), ["base.json", "mod.json"] as Array[String], "both files wrote it")
	h.assert_eq(db.names.module_of("Thing.bola"), "base", "its module is the one of its first layer")
	var kind: KindDef = db.get_def("Thing") as KindDef
	h.assert_eq(kind.qualnames() if kind != null else [] as Array[String], ["Thing.bola"] as Array[String],
		"the KindDef of its root holds it")

# A module made active makes a new database (D66): whoever held the one before reads it as it was.
func test_a_new_module_is_a_new_database(h: TestHelper) -> void:
	_wipe(ROOT)
	var first: String = _module("first", { "things/a.json": [{ "id": "Thing.uno" }] })
	var second: String = _module("second", { "things/b.json": [{ "id": "Thing.dos" }] })
	var defs: DefManager = _manager("swap")
	defs.apply_module_overrides([first])
	var before: DefDatabase = defs.database()
	defs.apply_module_overrides([second])
	h.assert_true(before != defs.database(), "the module makes a new one")
	h.assert_eq(before.thing_names(), ["Thing.uno"] as Array[String], "the one before still has its Thing")
	h.assert_eq(defs.thing_names(), ["Thing.dos"] as Array[String], "and the manager answers with the new one")
	_wipe(ROOT)

# ─── Helpers ──────────────────────────────────────────────────────

# A module of its own: each path under it, with its JSON, its keys in the
# order written here, as a person writes them (`JSON.stringify` sorts them
# unless told not to).
func _module(name: String, files: Dictionary) -> String:
	var root: String = ROOT + "/" + name
	for rel: String in files:
		_write(root + "/" + rel, JSON.stringify(files[rel], "", false))
	return root

# A DefManager of its own, with a folder of provided Def scripts.
func _manager(name: String, scripts: Dictionary = {}) -> DefManager:
	var folder: String = ROOT + "/" + name + "_defs"
	DirAccess.make_dir_recursive_absolute(folder)
	for id: String in scripts:
		_write(folder + "/" + id + ".gd", String(scripts[id]))
	var defs: DefManager = DefManager.new()
	_walks(defs)
	defs.defs_root = folder
	defs.natives = Drive.natives()
	defs.scan()
	return defs

func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _wipe(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_wipe(path + "/" + sub)
	for file: String in dir.get_files():
		DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)

# A manager of its own walks its folders as the Drive's do: by a PathManager's (D43).
func _walks(manager: D5Manager) -> void:
	var paths: PathManager = PathManager.new()
	manager.set_meta(&"paths", paths)    # a Callable keeps no RefCounted alive
	if manager is DefManager:
		(manager as DefManager).files = paths.files
		(manager as DefManager).entries = paths.entries
	elif manager is ModuleManager:
		(manager as ModuleManager).entries = paths.entries

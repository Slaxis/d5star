# Tests for D5Star's Defs, the part the 0.18.0 keeps (T16): the id says the parent and the name, the root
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
		"test_the_id_names_the_parent_and_the_name",
		"test_the_def_is_the_root_of_the_chain",
		"test_a_name_is_unique",
		"test_a_thing_of_the_same_id_changes_only_what_it_writes",
		"test_a_declared_field_reads_lists_keys_and_values",
		"test_a_declared_field_names_a_thing_of_its_def",
	]

# The demo's content holds together: every id it names is a Thing, and the boot warns of nothing.
func test_every_id_the_demos_content_names_points_to_a_thing(h: TestHelper) -> void:
	for module: String in ["rally", "rally_turbo"]:
		h.assert_true(Drive.set_module(module), "%s activates" % module)
		h.assert_eq(Drive.validate_content(God.things), [] as Array[String], "%s: every id it names is a Thing" % module)

# A Thing in a folder of ideas is what its id says: the folder does not count.
func test_the_folder_does_not_decide_the_def(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("folder", {
		"things/rackets/rackets.json": [{ "id": "thing.paddle", "size": 8 }],
		"things/little_idea/bat.json": { "id": "thing.bat", "size": 4 },
	})
	var defs: DefManager = _manager("folder")
	defs.apply_module_overrides([mod])
	var things: KindDef = defs.get_def("thing") as KindDef
	h.assert_eq(things.ids() if things != null else [] as Array[String], ["bat", "paddle"] as Array[String],
		"both are things, in the order their folders are read")
	h.assert_eq(defs.get_def("little_idea"), null, "the folder of ideas is no Def")
	_wipe(ROOT)

# The id of a Thing may say its parent, `<parent>.<name>`: the Thing is its
# name, a heir of its parent, and writes no def, ancestor nor kind.
func test_the_id_names_the_parent_and_the_name(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("dotted", {
		"things/birth.json": [
			{ "id": "mechanic.birth", "max": 3, "rate": 0.5 },
			{ "id": "birth.twins", "max": "+1" },
		],
	})
	var defs: DefManager = _manager("dotted")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	var mechanics: KindDef = defs.get_def("mechanic") as KindDef
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth", "twins"] as Array[String],
		"each Thing by its name")
	var twins: Dictionary = mechanics.table().get("twins", {}) if mechanics != null else {}
	var most: Variant = twins.get("max")
	h.assert_true(most is float and most == 4.0, "the twins take the birth's max, plus 1: got %s" % var_to_str(most))
	h.assert_eq(twins.get("rate"), 0.5, "and its rate, which they do not write")
	h.assert_eq(defs.thing("birth.twins").get("id"), "twins", "and finds the Thing by its whole id too")
	h.assert_true(defs.thing("mechanic.twins").is_empty(), "but not by a parent it does not have")
	_wipe(ROOT)

# The def of such a Thing is the root of its chain, a native Thing a lib
# registers: a mechanic and its heirs are of the def `mechanic`, and a Thing of
# the game whose chain goes up to `thing` is a `thing`.
func test_the_def_is_the_root_of_the_chain(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("roots", {
		"things/people.json": [
			{ "id": "thing.consumer", "abstract": true, "needs": 1 },
			{ "id": "consumer.scrapper", "hp": 10 },
			{ "id": "scrapper.civilian", "mechanics": ["birth"] },
			{ "id": "mechanic.birth", "max": 3 },
		],
	})
	var defs: DefManager = _manager("roots")
	defs.apply_module_overrides([mod])
	h.assert_eq(defs.errors(), [] as Array[String], "no error")
	var things: KindDef = defs.get_def("thing") as KindDef
	var mechanics: KindDef = defs.get_def("mechanic") as KindDef
	h.assert_eq(things.ids() if things != null else [] as Array[String], ["scrapper", "civilian"] as Array[String],
		"the heirs of the consumer are things, and the template is no row")
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth"] as Array[String],
		"and the birth is a mechanic")
	var civilian: Dictionary = things.table().get("civilian", {}) if things != null else {}
	h.assert_eq([civilian.get("needs"), civilian.get("hp"), civilian.get("mechanics")], [1.0, 10.0, ["birth"]],
		"the civilian has the consumer's needs, the scrapper's hp and its own mechanics")
	_wipe(ROOT)

# A name is unique, as a class_name is: a Thing that takes the name of another,
# or of a native, is an error with its path, and is left out;
# so is an id with more than one dot.
func test_a_name_is_unique(h: TestHelper) -> void:
	_wipe(ROOT)
	var mod: String = _module("names", {
		"things/a.json": [
			{ "id": "mechanic.birth", "max": 3 },
			{ "id": "thing.birth", "max": 9 },
			{ "id": "thing.mechanic" },
			{ "id": "card.loot.big" },
		],
	})
	var defs: DefManager = _manager("names")
	defs.apply_module_overrides([mod])
	var path: String = mod + "/things/a.json"
	h.assert_eq(defs.errors(), [
		path + ": 'thing.mechanic' takes the name of the native 'mechanic'",
		path + ": 'card.loot.big' is no id: an id is <parent>.<name>, with one dot",
		path + ": 'thing.birth' takes the name 'birth', which is 'mechanic.birth' in " + path + ": a name is unique",
	] as Array[String], "each is said, with its path")
	var mechanics: KindDef = defs.get_def("mechanic") as KindDef
	h.assert_eq(mechanics.ids() if mechanics != null else [] as Array[String], ["birth"] as Array[String],
		"the first birth stays")
	h.assert_eq(mechanics.table()["birth"].get("max") if mechanics != null else null, 3.0, "as it was written")
	h.assert_true(defs.get_def("thing") == null, "and the Things that took a name are left out")
	_wipe(ROOT)

# Mesclar: the Things read with one name and one def are the layers of one
# Thing, and each changes only what it writes, over what came before it: the
# operators work on that, the lists join, and the Thing keeps its place. A
# patch, only the name and what changes, is a layer of the Thing of its name.
func test_a_thing_of_the_same_id_changes_only_what_it_writes(h: TestHelper) -> void:
	_wipe(ROOT)
	var base: String = _module("layers_base", {
		"things/birth.json": [
			{ "id": "mechanic.birth", "max": 3, "rate": 0.5, "events": ["born"] },
			{ "id": "birth.twins" },
			{ "id": "mechanic.drive", "pull": 1 },
		],
	})
	var mod: String = _module("layers_mod", {
		"things/changes.json": [
			{ "id": "birth", "max": "+1", "events": ["twinned"] },
			{ "id": "twins", "rate": "*2" },
			{ "id": "mechanic.drive", "pull": "+2" },
			{ "id": "ghost", "cost": 1 },
		],
	})
	var defs: DefManager = _manager("layers")
	defs.apply_module_overrides([mod, base])
	var path: String = mod + "/things/changes.json"
	h.assert_eq(defs.errors(), [
		path + ": 'ghost' names no def, and has no ancestor to take one from",
	] as Array[String], "a patch of no Thing is an error")
	var mechanics: KindDef = defs.get_def("mechanic") as KindDef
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
		"element": "element", "habitat[]": "biome", "res": { "def": "element", "also": ["luxury"] },
		"plays[]": "class", "exposure": "biome",
	}
	# The Things of each def, given: the rule, not a game's content. A class is one of the project's.
	var known: Dictionary = { "element": { "chem": true }, "biome": { "sea": true } }
	var right: Dictionary = { "element": "chem", "habitat": ["sea"], "res": "luxury", "plays": ["Table"], "exposure": "" }
	h.assert_eq(Refs.check(right, fields, known, {}), [] as Array[String],
		"a Thing of its def, a name it takes besides, a class, and an empty field that names nothing")
	var wrong: Dictionary = { "element": "chemm", "habitat": ["sea", "see"], "res": "luxuri", "plays": ["Tabel"], "exposure": 3 }
	h.assert_eq(Refs.check(wrong, fields, known, {}), [
		"element 'chemm' is no element",
		"habitat[1] 'see' is no biome",
		"res 'luxuri' is no element",
		"plays[0] 'Tabel' is no class",
		"exposure 3 is no id",
	] as Array[String], "each typo, where it is and what it should have been")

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

# Tests for the layers of the library (T17), the author's list in docs/SPEC.md, 2.1: 0.0 Drive and Log, 0.1 the
# Thing and its channel, 0.2 God, 0.3 The and I18n, and above them all the screens, the boot and the plugin. No layer
# calls one above it: a file names no class and no autoload of a layer above its own. `layers.json` maps each folder
# to its layer and lists the calls above of today, which D14 takes out one by one; a new call above is red, and so
# is a listed one that is gone, so the list only shrinks.
#
# A file is read as code: its comments and its texts are left out, and each capitalised name it writes that is a
# class_name of the library, or one of the autoloads the plugin registers, is a call to that name's layer.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const LIBRARY: String = "res://addons/d5star/"
const KEPT: String = "res://addons/d5star/tests/layers.json"
const PLUGIN: String = "res://addons/d5star/plugin/d5star_plugin.gd"
# Folders of the library that are not the library: its tests, its tools, its docs.
const SKIP: Array[String] = ["tests/", "tools/", "docs/", ".git", ".godot", ".claude"]
# The Drive and its services, the only ones that touch the disk (D14e).
const DRIVE: Array[String] = ["globals/drive/", "resources/", "language/def_reader.gd"]
# What opens, lists, loads or writes a file.
const DISK: Array[String] = ["FileAccess", "DirAccess", "ResourceLoader", "ResourceSaver"]

# A name after a dot is a member, `Variant.Type`, never a class of the library (D64).
var _name: RegEx = RegEx.create_from_string("(?<!\\.)\\b[A-Z][A-Za-z0-9_]*\\b")
var _class: RegEx = RegEx.create_from_string("(?m)^class_name\\s+(\\w+)")
var _autoload: RegEx = RegEx.create_from_string("\\[\\s*\"(\\w+)\"\\s*,\\s*\"([^\"]+\\.gd)\"\\s*\\]")
var _double: RegEx = RegEx.create_from_string("\"[^\"]*\"")
var _single: RegEx = RegEx.create_from_string("'[^']*'")
var _load: RegEx = RegEx.create_from_string("(?<![\\w.])load\\(")

func tests() -> Array:
	return [
		"test_a_name_in_a_comment_or_a_text_is_no_call",
		"test_every_file_of_the_library_has_a_layer",
		"test_no_layer_calls_one_above_but_the_listed",
		"test_a_listed_call_that_is_gone_leaves_the_list",
		"test_a_thing_reads_the_catalog_god_hands_it",
		"test_god_runs_the_validators_and_says_what_stops_the_boot",
		"test_the_format_of_the_content_is_read_below_the_things",
		"test_only_the_drive_touches_the_disk",
		"test_the_three_have_one_job_each",
		"test_a_catalog_apart_learns_its_own_names",
		"test_each_piece_of_the_defs_has_one_job",
		"test_the_drive_names_no_class_of_the_language",
	]

func test_a_name_in_a_comment_or_a_text_is_no_call(h: TestHelper) -> void:
	var source: String = "\n".join([
		"# God knows this comment",
		"var said: String = \"God, in a text\" + 'The, in another'",
		"var hub: ThingHub = God.things  # and God again",
	])
	h.assert_eq(_names_in(source), ["God", "String", "ThingHub"] as Array[String],
		"only the names the code writes: the comment and the texts are left out")

func test_every_file_of_the_library_has_a_layer(h: TestHelper) -> void:
	var kept: Dictionary = _kept()
	var lost: Array[String] = []
	for rel: String in _files():
		if _layer_of(rel, kept) < 0.0:
			lost.append(rel)
	h.assert_eq(lost, [] as Array[String], "every file of the library is in a layer of layers.json")

func test_no_layer_calls_one_above_but_the_listed(h: TestHelper) -> void:
	var kept: Dictionary = _kept()
	var listed: Dictionary = kept.get("above", {})
	var found: Dictionary = _calls_above(kept)
	var new: Array[String] = []
	for rel: String in found:
		for name: String in (found[rel] as Array):
			if not (listed.get(rel, []) as Array).has(name):
				new.append("%s calls %s, of a layer above" % [rel, name])
	h.assert_eq(new, [] as Array[String], "no call above but the listed ones")
	h.assert_true(_count(found) > 0 or listed.is_empty(), "the reading finds the calls of today: %d" % _count(found))

func test_a_listed_call_that_is_gone_leaves_the_list(h: TestHelper) -> void:
	var kept: Dictionary = _kept()
	var listed: Dictionary = kept.get("above", {})
	var found: Dictionary = _calls_above(kept)
	var gone: Array[String] = []
	for rel: String in listed:
		for name: Variant in (listed[rel] as Array):
			if not (found.get(rel, []) as Array).has(String(name)):
				gone.append("%s no longer calls %s: take it out of layers.json" % [rel, name])
	h.assert_eq(gone, [] as Array[String], "every listed call is still there; one that is gone leaves the list")
	print("      · %d calls above in %d files, as layers.json lists" % [_count(listed), listed.size()])

# A Thing finds what it inherits in the catalog God hands it at boot, and never calls God, a layer above it (D14a):
# with a catalog of its own, a Thing reads that one. An idol of a relic is a Thing only that catalog knows.
func test_a_thing_reads_the_catalog_god_hands_it(h: TestHelper) -> void:
	h.assert_true(Thing.catalog != null and Thing.catalog == God.things.catalog(), "God hands its catalog at boot")
	var own := ThingCatalog.new()
	own.register_runtime_type({ "id": "Thing.relic" })
	own.register_runtime_type({ "id": "Thing.relic.idol" })
	var kept: ThingCatalog = Thing.catalog
	Thing.catalog = own
	var idol: Thing = own.create("idol") as Thing
	h.assert_eq(idol._names_up(), [&"idol", &"relic", &"Thing"] as Array[StringName],
		"the idol's chain is the one of the catalog it was handed, up to the native")
	h.assert_true(idol.is_("relic") and not God.things.lineage("idol").has(&"Thing"), "God's catalog knows no idol")
	Thing.catalog = kept

# A validator reads God's ThingHub, so it is of God's layer, and God runs them (D14c): the nine of the library, from
# their folder; and what one finds that stops the boot is among `God.boot_errors()`, with the Things no Def holds.
func test_god_runs_the_validators_and_says_what_stops_the_boot(h: TestHelper) -> void:
	var running: Array[Validator] = God.things.validators()
	var names: Array[String] = []
	for v: Validator in running:
		names.append((v.get_script() as Script).get_global_name())
	h.assert_eq(names, ["AncestorValidator", "ClassRefValidator", "DialogValidator", "DrawValidator", "EarsValidator", "EffectValidator", "FieldValidator",
		"HasValidator", "HookValidator", "NamesValidator", "RefsValidator", "ScriptBindingValidator", "StarValidator", "TransitionValidator"] as Array[String],
		"the fourteen validators of the library, by the path of their script")
	h.assert_eq([God.things.validate(), God.boot_errors()], [[], []], "the rally says nothing, and boots")
	var script := GDScript.new()
	script.source_code = "extends Validator

func validate(_hub: ThingHub) -> Array[String]:
	return []

" 		+ "func stops(_hub: ThingHub) -> Array[String]:
	return [\"Thing 'idolo': names 'nada', which is no Thing\"]
"
	script.reload()
	var stopper: Validator = script.new()
	running.append(stopper)
	God.things.validate()
	h.assert_eq(God.boot_errors(), ["Thing 'idolo': names 'nada', which is no Thing"] as Array[String],
		"what a validator finds that stops the boot, God says")
	running.erase(stopper)
	God.things.validate()
	h.assert_eq(God.boot_errors(), [] as Array[String], "and without it the rally boots again")

# The format of the content is below the Things (D14d, D65): the id that writes the chain is `Id`'s and the merge of
# the layers, with the operations Drive registers at boot, `Merge`'s; a Thing reads its id with the one, and a Field
# combines over the other.
func test_the_format_of_the_content_is_read_below_the_things(h: TestHelper) -> void:
	var symbols: Array[String] = Merge.symbols()
	symbols.sort()
	h.assert_eq(symbols, ["*", "+", "-", "/"] as Array[String], "Drive registers the four operations of the library")
	h.assert_eq([Id.name_of("Thing.raquete.esquerda"), Id.parent_of("Thing.raquete.esquerda")],
		["esquerda", "raquete"], "the name of an id is its last link, and its parent the one before")
	h.assert_eq(Thing.name_of("Thing.raquete.esquerda"), "esquerda", "a Thing reads its id as the Drive reads the files")
	h.assert_eq([Merge.merge(2.0, "+1"), Field.find("int").combine(2.0, "+1")], [3.0, 3.0],
		"\"+1\" over 2 is 3, in the merge of the content and in a Field' native combination")

# The language of the content is three classes, one job each (D65, SPEC 26): `Id` reads a text, `Merge` lays a layer
# over another, `Names` is an index. Neither `Id` nor `Merge` names `Names`, and no index is static: each is an object.
func test_the_three_have_one_job_each(h: TestHelper) -> void:
	var id: String = FileAccess.get_file_as_string(LIBRARY + "language/id.gd")
	var merge: String = FileAccess.get_file_as_string(LIBRARY + "language/merge.gd")
	var names: String = FileAccess.get_file_as_string(LIBRARY + "language/names.gd")
	h.assert_true(not id.is_empty() and not merge.is_empty() and not names.is_empty(), "the three are there")
	h.assert_true(not _names_in(id).has("Names") and not _names_in(merge).has("Names"), "Id and Merge never name the index")
	h.assert_true(not _names_in(id).has("Merge") and not _names_in(merge).has("Id"), "nor each other")
	h.assert_true(not id.contains("static var") and not names.contains("static var") and not names.contains("static func"),
		"Id keeps nothing, and the index is an object, with nothing static")
	h.assert_true(not FileAccess.file_exists(LIBRARY + "language/content.gd"), "and Content is gone")

# A catalog made apart keeps its own index of the names (D65): a type it learns at runtime is found there, and the
# game's index never knows it; God hands the catalog of the game the Drive's.
func test_a_catalog_apart_learns_its_own_names(h: TestHelper) -> void:
	var own := ThingCatalog.new()
	own.register_runtime_type({ "id": "Thing.relic" })
	h.assert_true(own.names.knows("Thing.relic"), "the catalog apart learns the relic")
	h.assert_true(not DefManager.current().names.knows("Thing.relic") and not God.things.catalog().names.knows("Thing.relic"),
		"and the game's index does not")
	h.assert_true(God.things.catalog().names == DefManager.current().names, "God's catalog finds references in the index of the game's definitions")

# The DefManager is three pieces and a shell (D66): the reader names nothing it would build, the layers and the
# database touch no disk, the database names neither of the others, and the shell only hands the work out.
func test_each_piece_of_the_defs_has_one_job(h: TestHelper) -> void:
	var reader: String = FileAccess.get_file_as_string(LIBRARY + "language/def_reader.gd")
	var layers: String = FileAccess.get_file_as_string(LIBRARY + "language/def_layers.gd")
	var database: String = FileAccess.get_file_as_string(LIBRARY + "language/def_database.gd")
	var shell: String = FileAccess.get_file_as_string(LIBRARY + "language/def_manager.gd")
	h.assert_true(not reader.is_empty() and not layers.is_empty() and not database.is_empty(), "the three are there")
	var built: Array[String] = []
	for name: String in ["Def", "KindDef", "Names", "DefLayers", "DefDatabase"]:
		if _names_in(reader).has(name):
			built.append(name)
	h.assert_eq(built, [] as Array[String], "the reader names nothing it would build")
	h.assert_eq(_disk_calls(layers) + _disk_calls(database), [] as Array[String], "the layers and the database touch no disk")
	h.assert_true(not _names_in(database).has("DefReader") and not _names_in(database).has("DefLayers"),
		"the database names neither of the others")
	# The shell is the service of the language layer too (D67): it starts itself and joins the Drive's managers.
	h.assert_true(shell.split("\n").size() < 200, "and the shell is thin: %d lines" % shell.split("\n").size())

# The Drive is the disk and the modules (D67): no file of the disk layer names a class of the language, the layer
# above it, and the Drive answers nothing of the content. The definitions are the language's, and God starts them.
func test_the_drive_names_no_class_of_the_language(h: TestHelper) -> void:
	var language: Array[String] = []
	for rel: String in _files():
		if rel.begins_with("language/"):
			var found: RegExMatch = _class.search(FileAccess.get_file_as_string(LIBRARY + rel))
			if found != null:
				language.append(found.get_string(1))
	for name: String in ["Id", "Merge", "Names", "Def", "KindDef", "Refs", "DefManager", "DefReader", "DefLayers", "DefDatabase", "ThingOperator"]:
		h.assert_true(language.has(name), "%s is a class of the language" % name)
	var named: Array[String] = []
	for rel: String in _files():
		if rel.begins_with("globals/drive/") or rel.begins_with("resources/") or rel.begins_with("util/") or rel == "globals/log.gd":
			for name: String in _names_in(FileAccess.get_file_as_string(LIBRARY + rel)):
				if language.has(name):
					named.append("%s: %s" % [rel, name])
	h.assert_eq(named, [] as Array[String], "no file of the disk names a class of the language")
	var doors: Array[String] = []
	for door: String in ["def", "defs", "def_errors", "paths_of", "thing", "layers", "thing_names", "names"]:
		if Drive.has_method(door):
			doors.append(door)
	h.assert_eq(doors, [] as Array[String], "and the Drive answers nothing of the content")
	h.assert_true(Drive._m(DefManager.ID) == DefManager.current(), "the service God started is the one that hears the module")

# The disk is the Drive's (D14e, "o disco passa só pelo Drive"): no file of the library opens, lists, loads or writes a
# file but the Drive and its services, at 0.0; God's saves read and write the player's files through it.
func test_only_the_drive_touches_the_disk(h: TestHelper) -> void:
	h.assert_eq(_disk_calls("var f := FileAccess.open(p, FileAccess.READ)  # DirAccess\nvar s = load(\"x\") + preload(\"y\")"),
		["FileAccess", "load("] as Array[String], "the reading finds the calls to the disk, and none in a comment")
	var touching: Array[String] = []
	for rel: String in _files():
		var of_the_drive: bool = false
		for folder: String in DRIVE:
			of_the_drive = of_the_drive or rel.begins_with(folder)
		if of_the_drive:
			continue
		var found: Array[String] = _disk_calls(FileAccess.get_file_as_string(LIBRARY + rel))
		if not found.is_empty():
			touching.append("%s: %s" % [rel, ", ".join(found)])
	h.assert_eq(touching, [] as Array[String], "only the Drive touches the disk")

# --- helpers ---

# The calls to the disk a source writes: the classes of DISK it names, and `load(`, its comments and texts left out.
func _disk_calls(source: String) -> Array[String]:
	var out: Array[String] = []
	for name: String in _names_in(source):
		if DISK.has(name):
			out.append(name)
	for line: String in source.split("\n"):
		var code: String = _single.sub(_double.sub(line, "\"\"", true), "''", true).get_slice("#", 0)
		if _load.search(code) != null and not out.has("load("):
			out.append("load(")
	return out

# The calls above of each file: the names of a layer above its own, sorted.
func _calls_above(kept: Dictionary) -> Dictionary:
	var sources: Dictionary = {}
	var owner: Dictionary = {}
	for rel: String in _files():
		sources[rel] = FileAccess.get_file_as_string(LIBRARY + rel)
		var m: RegExMatch = _class.search(String(sources[rel]))
		if m != null:
			owner[m.get_string(1)] = rel
	for m: RegExMatch in _autoload.search_all(FileAccess.get_file_as_string(PLUGIN)):
		owner[m.get_string(1)] = m.get_string(2)
	var out: Dictionary = {}
	for rel: String in sources:
		var at: float = _layer_of(rel, kept)
		var above: Array[String] = []
		for name: String in _names_in(String(sources[rel])):
			if owner.has(name) and _layer_of(String(owner[name]), kept) > at:
				above.append(name)
		if not above.is_empty():
			out[rel] = above
	return out

# The capitalised names a source writes, once each, sorted, its comments and texts left out.
func _names_in(source: String) -> Array[String]:
	var seen: Dictionary = {}
	for line: String in source.split("\n"):
		var code: String = _single.sub(_double.sub(line, "\"\"", true), "''", true)
		code = code.get_slice("#", 0)
		for m: RegExMatch in _name.search_all(code):
			seen[m.get_string()] = true
	var out: Array[String] = []
	out.assign(seen.keys())
	out.sort()
	return out

# The layer of a file, by the first folder of layers.json it starts with; -1 when none.
func _layer_of(rel: String, kept: Dictionary) -> float:
	for pair: Variant in (kept.get("layers", []) as Array):
		if rel.begins_with(String(pair[0])):
			return float(pair[1])
	return -1.0

# Every script of the library, by its path under the library, sorted.
func _files() -> Array[String]:
	var out: Array[String] = []
	_walk("", out)
	out.sort()
	return out

func _walk(rel: String, out: Array[String]) -> void:
	for skip: String in SKIP:
		if rel.begins_with(skip):
			return
	var dir: DirAccess = DirAccess.open(LIBRARY + rel)
	if dir == null:
		return
	for file: String in dir.get_files():
		if file.get_extension() == "gd":
			out.append(rel + file)
	for sub: String in dir.get_directories():
		_walk(rel + sub + "/", out)

func _kept() -> Dictionary:
	var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	return read if read is Dictionary else {}

static func _count(by_file: Dictionary) -> int:
	var n: int = 0
	for rel: Variant in by_file:
		n += (by_file[rel] as Array).size()
	return n

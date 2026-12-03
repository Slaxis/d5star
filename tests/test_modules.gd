# Tests for D5Star's modules: the ModuleManager keeps the active module, and
# activating one tells every manager that keeps something of it, so the Drive
# only passes the calls through ("Drive precisa delegar pra um ModManager",
# the author asked; J132). God, in its turn, tells every Hub of its own, each
# a D5Hub, and nothing that keeps a copy of the last module outlives the
# change (J135).
#
# Most tests build modules of their own under user://, with managers of their
# own, so they read the rule and not the game's content.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

const ROOT := "user://test_modules"

func tests() -> Array:
	return [
		"test_the_module_manager_activates_a_module_and_the_ones_it_requires",
		"test_a_module_that_cannot_be_activated_changes_nothing",
		"test_a_manager_takes_the_new_module_on_its_own",
		"test_every_manager_of_the_drive_hears_the_module_change",
		"test_every_hub_of_god_hears_the_module_change",
		"test_the_rules_are_read_again_when_the_module_changes",
		"test_the_thing_hub_forgets_the_last_modules_types",
		"test_the_blackboard_keeps_nothing_of_the_module",
		"test_an_exported_game_finds_its_images_by_their_import_files",
	]

# Activating a module works out the content roots of it and of the modules it
# requires, highest priority first, keeps it as the active module, and says
# so once.
func test_the_module_manager_activates_a_module_and_the_ones_it_requires(h: TestHelper) -> void:
	_wipe(ROOT)
	_module("base", [])
	_module("mod", ["base"])
	var modules: ModuleManager = _modules()
	var ids: Array[String] = []
	var roots: Array[String] = []
	var folders: Array[String] = []
	modules.module_changed.connect(func(id: String, content_roots: Array[String], module_root: String) -> void:
		ids.append(id)
		roots.append_array(content_roots)
		folders.append(module_root))
	h.assert_true(modules.activate("mod"), "the mod activates")
	h.assert_eq(modules.active(), "mod", "and is the active module")
	var native: String = ROOT + "/native"
	h.assert_eq(ids, ["mod"] as Array[String], "said once, for the mod")
	h.assert_eq(roots, [native + "/mod/content", native + "/base/content"] as Array[String],
		"its content first, then the content of the base it requires")
	h.assert_eq(folders, [native + "/mod"] as Array[String], "and its own folder")
	_wipe(ROOT)

# A module that is not there, that requires one that is not, or that has no
# content does not activate: the active module stays, and no manager hears a
# change.
func test_a_module_that_cannot_be_activated_changes_nothing(h: TestHelper) -> void:
	_wipe(ROOT)
	_module("base", [])
	_module("orphan", ["nowhere"])
	_module("empty", [], false)
	var modules: ModuleManager = _modules()
	h.assert_true(modules.activate("base"), "the base activates")
	var heard: Array[String] = []
	modules.module_changed.connect(func(id: String, _content_roots: Array[String], _module_root: String) -> void:
		heard.append(id))
	for id: String in ["nowhere", "orphan", "empty", ""]:
		h.assert_true(not modules.activate(id), "'%s' does not activate" % id)
	h.assert_eq(modules.active(), "base", "the base is still the active module")
	h.assert_eq(heard, [] as Array[String], "and no manager heard a change")
	_wipe(ROOT)

# A manager that keeps something of the module takes the new one on its own,
# through its hook: a DefManager and a PathManager of their own take the mod
# and the base it requires, with no Drive in between.
func test_a_manager_takes_the_new_module_on_its_own(h: TestHelper) -> void:
	_wipe(ROOT)
	_module("base", [], true, { "things/k.json": [{ "id": "a", "def": "k" }] })
	_module("mod", ["base"], true, { "things/k.json": [{ "id": "b", "def": "k" }] })
	var modules: ModuleManager = _modules()
	var defs: DefManager = DefManager.new()
	defs.defs_root = ROOT + "/no_defs"
	defs.scan()
	var paths: PathManager = PathManager.new()
	for manager: D5Manager in [defs, paths]:
		modules.module_changed.connect(manager.on_module_changed)
	h.assert_true(modules.activate("mod"), "the mod activates")
	var ks: KindDef = defs.get_def("k") as KindDef
	h.assert_eq(ks.ids() if ks != null else [] as Array[String], ["a", "b"] as Array[String],
		"the DefManager took the Things of the base and of the mod")
	h.assert_eq(paths.content_roots(), [ROOT + "/native/mod/content", ROOT + "/native/base/content"] as Array[String],
		"and the PathManager, their content roots")
	_wipe(ROOT)

# "jogo pela build ficou sem as texturas" (the author, 2026-11-28, on 0.8.12): an exported game
# keeps no source of an imported file, its folder lists `bush_dog.png.import` alone, and
# ResourceLoader opens `bush_dog.png` by its import. The PathManager finds the image by that
# name, as it finds it in the editor, where the folder has both; the control, a folder with
# neither, finds nothing.
func test_an_exported_game_finds_its_images_by_their_import_files(h: TestHelper) -> void:
	var root: String = ROOT + "/exported/content"
	_write(root + "/thing/animal/bush_dog.png.import", "[remap]
")
	_write(root + "/thing/animal/bush_dog.json", "{}")
	_write(root + "/scene/title.tscn.remap", "[remap]
")
	var paths: PathManager = PathManager.new()
	paths.set_module_roots([root] as Array[String], ROOT + "/exported")
	h.assert_eq(paths.call("_find_content_asset_multi", "bush_dog", "png"), root + "/thing/animal/bush_dog.png", "the image by its import file, at the path ResourceLoader opens")
	h.assert_eq(paths.call("_find_content_asset_multi", "title", "tscn"), root + "/scene/title.tscn", "a scene the export converted, by its remap")
	h.assert_eq(paths.call("_find_content_asset_multi", "jaguar", "png"), "", "and an image that is not there, nothing")
	_wipe(ROOT)

# The Drive passes the module through: every other manager of it hears the
# ModuleManager's change, and its active module is the ModuleManager's.
func test_every_manager_of_the_drive_hears_the_module_change(h: TestHelper) -> void:
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	h.assert_true(modules != null, "the Drive has a ModuleManager")
	if modules == null:
		return
	for manager: D5Manager in Drive._managers.values():
		if manager != modules:
			h.assert_true(modules.module_changed.is_connected(manager.on_module_changed),
				"the %s hear the module change" % manager.manager_id())
	h.assert_eq(Drive.active_module(), modules.active(), "the Drive's active module is the ModuleManager's")
	h.assert_eq(modules.active(), "rally", "the demo's")

# God passes the module on: every Hub it holds is a D5Hub, listed in its
# `hubs()`, and hears Drive's change, where God once told only the ThingHub.
func test_every_hub_of_god_hears_the_module_change(h: TestHelper) -> void:
	var listed: Array[D5Hub] = God.hubs()
	var held: Array[String] = []
	for property: Dictionary in God.get_property_list():
		if not int(property["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var value: Variant = God.get(String(property["name"]))
		if not value is D5Hub:
			continue
		var hub: D5Hub = value as D5Hub
		held.append(String(property["name"]))
		h.assert_true(hub in listed, "God.%s is one of its hubs()" % property["name"])
		h.assert_true(Drive.active_module_changed.is_connected(hub.on_module_changed),
			"God.%s hears the module change" % property["name"])
	h.assert_eq(held, ["things", "rules", "media", "saves"] as Array[String], "God holds four Hubs")
	h.assert_eq(listed.size(), held.size(), "and lists each once")

# What a module's files give is read again when the module changes: the
# ParserManager drops what it parsed from the last module, so the rules are
# the new module's, not the first ones read.
func test_the_rules_are_read_again_when_the_module_changes(h: TestHelper) -> void:
	_wipe(ROOT)
	_module("first", [], true, { "system/game.json": { "id": "first", "flow": "first_flow" } })
	_module("second", [], true, { "system/game.json": { "id": "second", "flow": "second_flow" } })
	var modules: ModuleManager = _modules()
	var parsers: ParserManager = ParserManager.new()
	parsers.register("rules", RulesParser.new())
	var paths: PathManager = PathManager.new()
	for manager: D5Manager in [parsers, paths]:
		modules.module_changed.connect(manager.on_module_changed)
	var flows: Array[String] = []
	for id: String in ["first", "second"]:
		h.assert_true(modules.activate(id), "'%s' activates" % id)
		var rules: Codex = parsers.get_or_parse("rules", parsers.get_parser("rules"),
			paths.resolve_resource_path("rules")) as Codex
		flows.append(rules.get_flow() if rules != null else "")
	h.assert_eq(flows, ["first_flow", "second_flow"] as Array[String],
		"each module's rules, read while it is the active one")
	_wipe(ROOT)

# The ThingHub is the Hub that keeps something of the module, its types, so
# it forgets them when the module changes.
func test_the_thing_hub_forgets_the_last_modules_types(h: TestHelper) -> void:
	var things: ThingHub = ThingHub.new()
	things.register_type({ "id": "test_hub_relic", "weight": 1 })
	h.assert_true(things.resolve_type("test_hub_relic") != null, "a type of the module is there")
	things.on_module_changed(Drive.active_module())
	h.assert_true(things.resolve_type("test_hub_relic") == null, "and gone once the module changed")

# The blackboard keeps nothing of the module, so nothing of the last module
# outlives a change there: the rules and the scenes are God's, whose Hubs
# and managers hear it ("resolve logo", the author decided on 2026-11-10).
func test_the_blackboard_keeps_nothing_of_the_module(h: TestHelper) -> void:
	for key: String in ["rules", "scenes"]:
		h.assert_true(not key in The, "The keeps no %s" % key)
	for method: String in ["load_rules", "scene"]:
		h.assert_true(not The.has_method(method), "The has no %s()" % method)
	h.assert_true(God.rules.current().is_valid(), "the rules are God's, and the game's are valid")

# ─── Helpers ──────────────────────────────────────────────────────

# A module of its own under ROOT/native: its manifest, and a content folder
# with the files given, unless it has none.
func _module(id: String, requires: Array, with_content: bool = true, files: Dictionary = {}) -> void:
	var root: String = ROOT + "/native/" + id
	_write(root + "/module.json", JSON.stringify({ "id": id, "requires": requires }))
	if not with_content:
		return
	DirAccess.make_dir_recursive_absolute(root + "/content")
	for rel: String in files:
		_write(root + "/content/" + rel, JSON.stringify(files[rel], "", false))

# A ModuleManager of its own, that sees only the modules under ROOT.
func _modules() -> ModuleManager:
	var modules: ModuleManager = ModuleManager.new()
	modules.native_root = ROOT + "/native"
	modules.user_root = ROOT + "/user"
	return modules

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

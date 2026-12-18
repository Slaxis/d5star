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
		"test_god_modules_switches_the_module_as_the_drive_did",
		"test_the_rules_are_read_again_when_the_module_changes",
		"test_the_thing_hub_forgets_the_last_modules_types",
		"test_the_blackboard_keeps_nothing_of_the_module",
		"test_an_exported_game_finds_its_images_by_their_import_files",
		"test_a_library_brings_a_module_by_its_module_folder",
		"test_a_folder_of_addons_with_no_module_brings_none",
		"test_a_game_module_of_the_same_id_wins_over_the_library",
		"test_a_game_requires_a_library_module_and_takes_its_content",
		"test_every_module_loads_the_library_s_own_module_without_asking",
		"test_a_game_module_of_the_library_s_id_wins_over_it",
		"test_a_mod_plays_on_the_scenes_of_the_game_it_requires",
		"test_the_library_has_five_autoloads_and_no_sound",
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
	modules.module_changed.connect(func(id: String, content_roots: Array[String], module_roots: Array[String]) -> void:
		ids.append(id)
		roots.append_array(content_roots)
		folders.append_array(module_roots))
	h.assert_true(modules.activate("mod"), "the mod activates")
	h.assert_eq(modules.active(), "mod", "and is the active module")
	var native: String = ROOT + "/native"
	h.assert_eq(ids, ["mod"] as Array[String], "said once, for the mod")
	h.assert_eq(roots, [native + "/mod/content", native + "/base/content"] as Array[String],
		"its content first, then the content of the base it requires")
	h.assert_eq(folders, [native + "/mod", native + "/base"] as Array[String],
		"and the folders of the same modules, its own first (D15)")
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
	_module("base", [], true, { "things/k.json": [{ "id": "K.a" }] })
	_module("mod", ["base"], true, { "things/k.json": [{ "id": "K.b" }] })
	var modules: ModuleManager = _modules()
	var defs: DefManager = DefManager.new()
	_walks(defs)
	defs.defs_root = ROOT + "/no_defs"
	defs.scan()
	var paths: PathManager = PathManager.new()
	for manager: D5Manager in [defs, paths]:
		modules.module_changed.connect(manager.on_module_changed)
	h.assert_true(modules.activate("mod"), "the mod activates")
	var ks: KindDef = defs.get_def("K") as KindDef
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
	paths.set_module_roots([root] as Array[String], [ROOT + "/exported"] as Array[String])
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
	h.assert_eq(held, ["things", "rules", "media", "saves", "modules"] as Array[String], "God holds five Hubs, the modules' since D67")
	h.assert_eq(listed.size(), held.size(), "and lists each once")

# God.modules is the door of the modules for a game (D67): what it answers is what the Drive answers, and a module
# made active through it is the Drive's active module, heard by every Hub.
func test_god_modules_switches_the_module_as_the_drive_did(h: TestHelper) -> void:
	var before: String = Drive.active_module()
	h.assert_eq(God.modules.active(), before, "the active module is the Drive's")
	h.assert_eq(God.modules.list().map(func(one: ModuleInfo) -> String: return one.id),
		Drive.list_modules().map(func(one: ModuleInfo) -> String: return one.id), "and so is the list")
	h.assert_eq(God.modules.skipped(), Drive.skipped_mods(), "and the mods left out")
	h.assert_true(God.modules.activate("rally_turbo"), "the turbo activates through God")
	h.assert_eq([Drive.active_module(), God.things.def("Thing") != null], ["rally_turbo", true],
		"it is the Drive's active module, and God.things answers for its content")
	h.assert_true(God.modules.activate(before), "and the module of before is back")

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

# A library mounted at res://addons/<lib>/ brings a module when it has
# `module/module.json` (D4): the demo mounts the test library `tests/lib` at
# `addons/placar`, as a game mounts the w4v3s.
func test_a_library_brings_a_module_by_its_module_folder(h: TestHelper) -> void:
	var modules: ModuleManager = ModuleManager.new()
	_walks(modules)
	var placar: ModuleInfo = modules.get_module("placar")
	h.assert_true(placar != null, "the library's module is found by its id")
	h.assert_eq(placar.native_path if placar else "", "res://addons/placar/module", "in the library's module folder")
	h.assert_eq(modules.get_content_roots("placar"), ["res://addons/placar/module/content"] as Array[String],
		"and its content is the module's content folder")

# A folder of addons with no module folder brings none: a library of code alone.
func test_a_folder_of_addons_with_no_module_brings_none(h: TestHelper) -> void:
	_wipe(ROOT)
	_write(ROOT + "/libs/so_codigo/plugin.cfg", "[plugin]
")
	_write(ROOT + "/libs/som/module/module.json", JSON.stringify({ "id": "som" }))
	var modules: ModuleManager = _modules()
	var ids: Array[String] = []
	for info: ModuleInfo in modules.list_all():
		ids.append(info.id)
	h.assert_eq(ids, ["som"] as Array[String], "of the two folders of addons, only the one with a module brings one")
	_wipe(ROOT)

# The game's module of the same id is the one that counts: what the author
# wrote is law, and a game that kept a copy keeps playing it.
func test_a_game_module_of_the_same_id_wins_over_the_library(h: TestHelper) -> void:
	_wipe(ROOT)
	_module("placar", [])
	var modules: ModuleManager = _modules()
	modules.library_root = "res://addons"
	h.assert_eq(modules.get_module("placar").native_path, ROOT + "/native/placar", "the game's placar, not the library's")
	var count: int = 0
	for info: ModuleInfo in modules.list_all():
		count += 1 if info.id == "placar" else 0
	h.assert_eq(count, 1, "and the list has it once")
	_wipe(ROOT)

# The rally asks for the placar with `requires`, copying nothing: its content
# comes after the rally's, and the scoreboard's mechanic is a Thing of the game.
func test_a_game_requires_a_library_module_and_takes_its_content(h: TestHelper) -> void:
	h.assert_true(Drive.set_module("rally"), "the rally activates")
	var roots: Array[String] = (Drive._m(PathManager.ID) as PathManager).content_roots()
	h.assert_eq(roots, ["res://addons/d5star/tests/game/modules/rally/content", "res://addons/placar/module/content",
		"res://addons/d5star/module/content"] as Array[String],
		"the rally's content first, then the library's it requires, then the D5Star's own (D13a)")
	h.assert_true(not God.things.data("Mechanic.placar").is_empty(), "the library's mechanic is a Thing of the game")

# The D5Star brings a module of its own, `d5star`, with the common Things (D13a): every module loads it without
# naming it, below everything it asks for, so what a game writes overrides it.
func test_every_module_loads_the_library_s_own_module_without_asking(h: TestHelper) -> void:
	_wipe(ROOT)
	_write(ROOT + "/libs/d5star/module/module.json", JSON.stringify({ "id": "d5star" }))
	_module("base", [])
	_module("mod", ["base"])
	var modules: ModuleManager = _modules()
	h.assert_eq(modules.resolve_load_order("mod"), ["d5star", "base", "mod"] as Array[String],
		"the mod loads the D5Star's module first, though neither it nor its base names it")
	h.assert_eq(modules.resolve_load_order("d5star"), ["d5star"] as Array[String], "and the D5Star's module itself, alone")
	modules.core = ""
	h.assert_eq(modules.resolve_load_order("mod"), ["base", "mod"] as Array[String], "with no own module, nothing more")
	_wipe(ROOT)
	var real: ModuleManager = ModuleManager.new()
	_walks(real)
	var own: ModuleInfo = real.get_module("d5star")
	h.assert_eq(own.native_path if own else "", "res://addons/d5star/module", "the D5Star's module is its `module/` folder")

# A game that ships a module of the D5Star's id plays its own in its place: what the author wrote is law.
func test_a_game_module_of_the_library_s_id_wins_over_it(h: TestHelper) -> void:
	_wipe(ROOT)
	_write(ROOT + "/libs/d5star/module/module.json", JSON.stringify({ "id": "d5star" }))
	_module("d5star", [])
	_module("base", [])
	var modules: ModuleManager = _modules()
	h.assert_eq(modules.get_module("d5star").native_path, ROOT + "/native/d5star", "the game's d5star, not the library's")
	h.assert_eq(modules.resolve_load_order("base"), ["d5star", "base"] as Array[String], "and every module loads that one")
	_wipe(ROOT)

# A mod that only changes numbers plays on the screens of the game it asks
# for (D15): a scene is looked for in the active module, then in each module
# it requires, nearest first, then in the game.
func test_a_mod_plays_on_the_scenes_of_the_game_it_requires(h: TestHelper) -> void:
	h.assert_true(Drive.set_module("rally_turbo"), "the turbo activates")
	var paths: PathManager = Drive._m(PathManager.ID) as PathManager
	h.assert_eq(paths.scene_path("quadra", Drive.directories()), "res://addons/d5star/tests/game/modules/rally/scene/quadra/quadra.tscn",
		"the turbo has no court of its own, and plays on the rally's")
	h.assert_eq(paths.scene_path("nowhere", Drive.directories()), "", "and a scene no module has is none")
	Drive.set_module("rally")

# The library registers five autoloads (D8): the sound player left it, for the
# w4v3s, and the channels need none (D7).
func test_the_library_has_five_autoloads_and_no_sound(h: TestHelper) -> void:
	var listed: Array[String] = []
	var source: String = FileAccess.get_file_as_string("res://addons/d5star/plugin/d5star_plugin.gd")
	for m: RegExMatch in RegEx.create_from_string("\\[\\s*\"(\\w+)\"\\s*,").search_all(source):
		listed.append(m.get_string(1))
	h.assert_eq(listed, ["Log", "Drive", "God", "The", "I18n"] as Array[String], "the plugin registers five, in their order")
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	h.assert_true(not root.has_node("Radio"), "and no Radio plays sound")
	h.assert_true(not FileAccess.file_exists("res://addons/d5star/globals/radio.gd"), "nor is its script in the library")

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
	_walks(modules)
	modules.native_root = ROOT + "/native"
	modules.user_root = ROOT + "/user"
	modules.library_root = ROOT + "/libs"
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

# A manager of its own walks its folders as the Drive's do: by a PathManager's (D43).
func _walks(manager: D5Manager) -> void:
	var paths: PathManager = PathManager.new()
	manager.set_meta(&"paths", paths)    # a Callable keeps no RefCounted alive
	if manager is DefManager:
		(manager as DefManager).files = paths.files
		(manager as DefManager).entries = paths.entries
	elif manager is ModuleManager:
		(manager as ModuleManager).entries = paths.entries

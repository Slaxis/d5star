# Tests for the player's broken mod (D29, pf:R25, "o mod quebrado não derruba o jogo"): a content error that comes
# from the player's layer takes out only the mod it came from, the first entry below a kind of the content there,
# and the game opens without it, saying which and why; an error in the content of the game still stops the boot.
# The player's layer is written by the test under user://, over the rally, as a player installs a mod.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT: String = "user://test_broken_mod"
# A Thing whose chain names a type the game no longer has for it, as pf's ye-lo-stone wrote `Style.*` after the
# w4v3s renamed style to genre: the ball is a `Thing`.
const STALE: Array = [{ "id": "Toy.bola.quebrada", "speed": 9 }]

func tests() -> Array:
	return [
		"test_a_broken_player_mod_is_left_out_and_the_game_boots",
		"test_the_left_out_mod_says_which_and_why",
		"test_a_sound_player_mod_still_loads",
		"test_a_mod_that_breaks_without_a_left_out_one_is_left_out_too",
		"test_a_broken_game_content_still_stops_the_boot",
		"test_a_mod_that_breaks_is_left_out_with_the_definitions_above_the_drive",
	]

func test_a_broken_player_mod_is_left_out_and_the_game_boots(h: TestHelper) -> void:
	_mod("quebrado/quebrado.json", STALE)
	var loaded: bool = _boot(h)
	h.assert_true(loaded, "the rally activates, with the broken mod in the player's layer")
	h.assert_eq([God.things.errors(), God.boot_errors()], [[], []], "nothing stops the boot")
	h.assert_true(God.things.type_of("quebrada") == null and God.things.paths_of("quebrada").is_empty(),
		"and nothing of the broken mod is read")
	_back(h)

func test_the_left_out_mod_says_which_and_why(h: TestHelper) -> void:
	_mod("quebrado/quebrado.json", STALE)
	_boot(h)
	var skipped: Array[Dictionary] = Drive.skipped_mods()
	h.assert_eq(skipped.map(func(one: Dictionary) -> String: return one["path"]),
		[ROOT + "/user/rally/content/things/quebrado"], "the mod left out is its folder below the kind")
	var reasons: Array = skipped[0]["reasons"] if not skipped.is_empty() else []
	h.assert_true(reasons.size() == 1 and String(reasons[0]).contains("quebrado.json")
		and String(reasons[0]).contains("'Toy.bola.quebrada' is not the whole chain"),
		"and it says why, with the file: %s" % [reasons])
	_back(h)

func test_a_sound_player_mod_still_loads(h: TestHelper) -> void:
	_mod("quebrado/quebrado.json", STALE)
	_mod("bom.json", [{ "id": "bola", "speed": "+1" }])
	_boot(h)
	h.assert_eq(int(God.things.create("bola").attr("speed")), 3, "the sound mod beside it changes the ball, 2 plus 1")
	h.assert_eq([Drive.skipped_mods().size(), God.boot_errors()], [1, []], "only the broken one is left out, and the game boots")
	_back(h)
	h.assert_eq([int(God.things.create("bola").attr("speed")), Drive.skipped_mods()], [2, []],
		"the game's module again: the game's ball, and no mod left out")

# A mod whose Thing names nothing stops the boot by the validators, which find no file; God finds the files that wrote
# the Thing. The mod `filha` is sound while `torta` is there, and breaks when it goes: it goes in the next round.
func test_a_mod_that_breaks_without_a_left_out_one_is_left_out_too(h: TestHelper) -> void:
	_mod("torta/torta.json", [{ "id": "Thing.torta", "speed": 1 }, { "id": "Thing.entortada", "lado": "norte" }])
	_mod("filha/filha.json", [{ "id": "Thing.torta.filha" }])
	var loaded: bool = _boot(h)
	h.assert_true(loaded and God.boot_errors().is_empty(), "the rally boots: %s" % [God.boot_errors()])
	var skipped: Array[Dictionary] = Drive.skipped_mods()
	h.assert_eq(skipped.map(func(one: Dictionary) -> String: return String(one["path"]).get_file()), ["torta", "filha"],
		"the mod that names nothing goes first, and the one that needed it after")
	if skipped.size() == 2:
		h.assert_true(String(skipped[0]["reasons"][0]).begins_with("Thing 'entortada'"), "%s" % [skipped[0]["reasons"]])
		h.assert_true(String(skipped[1]["reasons"][0]).contains("no Thing is 'Thing.torta'"), "%s" % [skipped[1]["reasons"]])
	_back(h)

# The same error, in a module of the game: nothing is left out, and it stops the boot as before.
func test_a_broken_game_content_still_stops_the_boot(h: TestHelper) -> void:
	_wipe(ROOT)
	var folder: String = ROOT + "/game/quebra"
	_write(folder + "/module.json", JSON.stringify({ "id": "quebra", "requires": ["rally"] }))
	_write(folder + "/content/things/quebrado/quebrado.json", JSON.stringify(STALE))
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	var native_root: String = modules.native_root
	modules.native_root = ROOT + "/game"
	modules.scan_native()
	modules.native_root = native_root    # the rally is found again among the game's modules
	var quebra: ModuleInfo = modules.get_module("quebra")
	modules.scan_native()
	var natives: Dictionary = modules.get("_native")
	natives["quebra"] = quebra
	h.assert_true(Drive.set_module("quebra"), "the game's module with the error activates")
	var stops: Array[String] = God.boot_errors()
	h.assert_true(stops.size() == 1 and stops[0].contains("'Toy.bola.quebrada' is not the whole chain"),
		"and the error stops the boot: %s" % [stops])
	h.assert_eq(Drive.skipped_mods(), [] as Array[Dictionary], "nothing of the game is left out")
	modules.scan_native()
	h.assert_true(Drive.set_module("rally"), "the rally is back")
	_wipe(ROOT)

# The Drive knows no definitions (D67): it asks every manager what broke, by its path, and the service of the
# language answers for the Things it could not place. A manager says nothing by default.
func test_a_mod_that_breaks_is_left_out_with_the_definitions_above_the_drive(h: TestHelper) -> void:
	h.assert_eq(PathManager.new().broken_by_path(), [], "a manager of the disk has nothing broken to say")
	_mod("quebrado/quebrado.json", STALE)
	var apart := DefManager.new()
	var paths := PathManager.new()
	apart.files = paths.files
	apart.entries = paths.entries
	apart.natives = DefManager.current().natives.duplicate()
	apart.apply_module_overrides([ROOT + "/user/rally/content"])
	var broke: Array = apart.broken_by_path()
	h.assert_true(broke.size() == 1 and String(broke[0][0]).ends_with("quebrado/quebrado.json")
		and String(broke[0][1]).contains("'Toy.bola.quebrada'"),
		"the definitions say what broke, read apart from the rally, with its path: %s" % [broke])
	var loaded: bool = _boot(h)
	h.assert_true(loaded and God.boot_errors().is_empty(), "the rally boots without the mod")
	h.assert_eq(DefManager.current().broken_by_path(), [], "read again without it, nothing is broken")
	h.assert_eq(God.modules.skipped().map(func(one: Dictionary) -> String: return String(one["path"]).get_file()), ["quebrado"],
		"and God.modules says which mod was left out")
	_back(h)

# --- The player's layer over the rally ---

func _mod(file: String, things: Array) -> void:
	_write(ROOT + "/user/rally/content/things/" + file, JSON.stringify(things))

var _user_root: String = ""

func _boot(_h: TestHelper) -> bool:
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	_user_root = modules.user_root
	modules.user_root = ROOT + "/user"
	modules.scan_user()
	return Drive.set_module("rally")

func _back(h: TestHelper) -> void:
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	modules.user_root = _user_root
	modules.scan_user()
	_wipe(ROOT)
	h.assert_true(Drive.set_module("rally"), "the rally is back")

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

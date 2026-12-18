# Tests for the mods of a game, on the demo (T16): the way Caves of Qud is modded, as the README says. A mod
# requires the game and, with no change to it, changes a Thing by a number (Mesclar), takes the place of a
# mechanic with a script of its own, and adds a Thing that a family draw takes by existing; and when the game's
# module comes back, nothing of the mod is left. The native mod is `rally_turbo`; the user's is written by the test
# under user://, as a player installs one.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT: String = "user://test_mod"
const MOD: String = "rally_lento"
const PARTIDA: String = "res://addons/d5star/tests/game/modules/rally/scene/quadra/partida.gd"

func tests() -> Array:
	return [
		"test_a_native_mod_changes_the_game_by_merge",
		"test_a_user_mod_changes_a_number_takes_a_mechanic_and_adds_a_thing",
	]

func test_a_native_mod_changes_the_game_by_merge(h: TestHelper) -> void:
	h.assert_true(Drive.set_module("rally"), "the game activates")
	var speed: int = int(God.things.create("bola").attr("speed"))
	var size: int = int(God.things.create("esquerda").attr("size"))
	var serves: Array[StringName] = God.things.family("Event.saque").duplicate()
	h.assert_true(Drive.set_module("rally_turbo"), "the mod activates, on top of the game")
	h.assert_eq(int(God.things.create("bola").attr("speed")), speed + 1, "the ball reads its speed plus 1")
	h.assert_eq(int(God.things.create("esquerda").attr("size")), size - 2,
		"a racket reads the size its template lost: an heir takes the change of its parent")
	var more: Array[StringName] = serves.duplicate()
	more.append(&"Event.saque.rasante")
	more.sort_custom(func(a: StringName, b: StringName) -> bool: return String(a) < String(b))
	h.assert_eq(God.things.family("Event.saque"), more,
		"and the draw of the serve takes the mod's new serve, by existing (a family is sorted)")
	h.assert_true(Drive.set_module("rally"), "the game comes back")
	h.assert_eq([int(God.things.create("bola").attr("speed")), God.things.family("Event.saque")], [speed, serves],
		"with nothing of the mod left")

func test_a_user_mod_changes_a_number_takes_a_mechanic_and_adds_a_thing(h: TestHelper) -> void:
	_wipe(ROOT)
	var folder: String = ROOT + "/user/" + MOD
	_write(folder + "/module.json", JSON.stringify({ "id": MOD, "requires": ["rally"] }))
	_write(folder + "/content/things/lento.json", JSON.stringify([
		{ "id": "bola", "speed": "-1" },
		{ "id": "Event.saque.lob", "vy": -2 },
	]))
	# Its score counts two for a point: a mechanic of the game, in a script of the mod's.
	_write(folder + "/content/things/placar.gd", "\n".join([
		"extends Mechanic",
		"func _on_attach() -> void:",
		"\thost.data[\"placar\"] = { \"esquerda\": 0, \"direita\": 0 }",
		"\thost.data[\"embalos\"] = 0",
		"func _on_received(e: Event) -> void:",
		"\tif e.is_(\"Event.ponto\"):",
		"\t\tvar scorer: String = \"direita\" if String(e.data.get(\"lado\", \"\")) == \"esquerda\" else \"esquerda\"",
		"\t\thost.data[\"placar\"][scorer] = int(host.data[\"placar\"][scorer]) + 2",
		"",
	]))
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	var user_root: String = modules.user_root
	modules.user_root = ROOT + "/user"
	modules.scan_user()
	var loaded: bool = Drive.set_module(MOD)
	h.assert_true(loaded, "the user's mod activates, on top of the game")
	if loaded:
		h.assert_eq(int(God.things.create("bola").attr("speed")), 1, "it changes a Thing by a number: the ball's 2, minus 1")
		var placar: Script = Drive.script_by_id("placar")
		h.assert_true(placar != null and placar.resource_path.begins_with(ROOT),
			"its placar.gd takes the place of the game's: %s" % (placar.resource_path if placar != null else "none"))
		var score: Dictionary = _play(1)
		h.assert_true(int(score["esquerda"]) % 2 == 0 and int(score["direita"]) % 2 == 0 and int(score["esquerda"]) + int(score["direita"]) > 0,
			"and a match counts two for each point: %s" % score)
		h.assert_true(God.things.family("Event.saque").has(&"Event.saque.lob"), "its new serve enters the draw by existing")
	modules.user_root = user_root
	modules.scan_user()
	h.assert_true(Drive.set_module("rally"), "the game's module is back")
	_wipe(ROOT)
	h.assert_eq(int(God.things.create("bola").attr("speed")), 2, "with the game's ball")
	h.assert_true(not God.things.family("Event.saque").has(&"Event.saque.lob") and not Drive.script_by_id("placar").resource_path.begins_with(ROOT),
		"and nothing of the mod left")

# What the placar counted, the mod's when it brings one: the rackets' boxes count one a point (D13b).
func _play(match_seed: int) -> Dictionary:
	var game: RefCounted = (load(PARTIDA) as Script).new()
	game.start(match_seed)
	game.play(600)
	return (game.court as Thing).data["placar"]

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

# The demo's game, as a game boots it and plays it (T3): each module of the demo boots with no Thing left
# without a Def, valid rules, its flow and its scene; and a match is the same for the same seed, the one kept in
# `match.json`, going through the dice and the effect. `record` on the command line keeps the matches again.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const MODULES: Array[String] = ["rally", "rally_turbo"]
const SEEDS: Array[int] = [1, 2, 3]
const TURNS: int = 600
const KEPT: String = "res://addons/d5star/tests/match.json"
const PARTIDA: String = "res://addons/d5star/tests/game/modules/rally/scene/quadra/partida.gd"

func tests() -> Array:
	return [
		"test_each_module_of_the_demo_boots_as_a_game_boots_it",
		"test_the_same_seed_plays_the_same_match",
		"test_a_match_goes_through_the_dice_and_the_effect",
	]

func test_each_module_of_the_demo_boots_as_a_game_boots_it(h: TestHelper) -> void:
	for module: String in MODULES:
		h.assert_true(Drive.set_module(module), "%s activates" % module)
		h.assert_eq(God.things.errors(), [] as Array[String], "%s: every Thing has a Def" % module)
		var rules: Codex = God.rules.current()
		h.assert_true(rules.is_valid(), "%s: its rules are valid" % module)
		var flows: KindDef = God.things.def("Flow") as KindDef
		h.assert_true(flows != null and not flows.get_thing(rules.get_flow()).is_empty(), "%s: its flow is there" % module)
		h.assert_true(God.media.scene("quadra") != null, "%s: the court's scene is there" % module)

func test_the_same_seed_plays_the_same_match(h: TestHelper) -> void:
	var played: Dictionary = _played()
	for key: String in played:
		var module: String = key.get_slice("/", 0)
		Drive.set_module(module)
		h.assert_eq(_play(int(key.get_slice("/", 1))), played[key], "%s: played again, the same" % key)
	if OS.get_cmdline_user_args().has("record"):
		var file := FileAccess.open(KEPT, FileAccess.WRITE)
		file.store_string(JSON.stringify(played, "  ", true) + "\n")
		print("      · kept in ", KEPT)
		return
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	h.assert_true(kept is Dictionary, "a match is kept in %s; run with record" % KEPT)
	if not kept is Dictionary:
		return
	for key: String in played:
		var was: Variant = (kept as Dictionary).get(key)
		h.assert_eq(_ints(was) if was is Dictionary else was, played[key], "%s: as kept" % key)

func test_a_match_goes_through_the_dice_and_the_effect(h: TestHelper) -> void:
	var played: Dictionary = _played()
	for key: String in played:
		var score: Dictionary = played[key]
		h.assert_true(int(score["esquerda"]) > 0 and int(score["direita"]) > 0, "%s: both sides score, by the dice: %s" % [key, score])
		h.assert_true(int(score["embalos"]) > 0, "%s: a rush runs out, the effect: %s" % [key, score])

func _played() -> Dictionary:
	var played: Dictionary = {}
	for module: String in MODULES:
		Drive.set_module(module)
		for match_seed: int in SEEDS:
			played["%s/%d" % [module, match_seed]] = _play(match_seed)
	return played

func _play(match_seed: int) -> Dictionary:
	var game: RefCounted = (load(PARTIDA) as Script).new()
	game.start(match_seed)
	game.play(TURNS)
	return game.score()

# JSON reads every number as a float.
static func _ints(read: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in read:
		out[key] = int(read[key])
	return out

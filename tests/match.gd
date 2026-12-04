# The match by seed: the same seed plays the same match. Each module plays each seed twice, and the score must
# come out the same both times and the same as the one kept in `match.json`. The match must also go through the
# whole library: points on both sides (the dice), a rush that ran out (the effect) and, with the mod, a ball that
# reads faster (the merge). `-- record` writes `match.json` again.
extends Node

const MODULES: Array[String] = ["rally", "rally_turbo"]
const SEEDS: Array[int] = [1, 2, 3]
const TURNS: int = 600
const KEPT: String = "res://addons/d5star/tests/match.json"
const PARTIDA: String = "res://addons/d5star/tests/game/scene/quadra/partida.gd"

func _ready() -> void:
	var failed: Array[String] = []
	var played: Dictionary = {}
	var speeds: Dictionary = {}
	for module: String in MODULES:
		if not Drive.set_module(module):
			failed.append("%s: the module does not activate" % module)
			continue
		speeds[module] = int(God.things.create("bola").attr("speed"))
		for match_seed: int in SEEDS:
			var first: Dictionary = _play(match_seed)
			var again: Dictionary = _play(match_seed)
			var key: String = "%s/%d" % [module, match_seed]
			played[key] = first
			print(key, " ", first)
			if first != again:
				failed.append("%s: the same seed played %s, then %s" % [key, first, again])
			if int(first["esquerda"]) == 0 or int(first["direita"]) == 0:
				failed.append("%s: a side scored nothing, %s" % [key, first])
			if int(first["embalos"]) == 0:
				failed.append("%s: no rush ran out" % key)
	if int(speeds.get("rally_turbo", 0)) != int(speeds.get("rally", 0)) + 1:
		failed.append("the mod did not merge: the ball reads %s" % speeds)
	if OS.get_cmdline_user_args().has("record"):
		var file := FileAccess.open(KEPT, FileAccess.WRITE)
		file.store_string(JSON.stringify(played, "  ", true) + "\n")
		print("match: kept in ", KEPT)
	else:
		var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
		if not kept is Dictionary:
			failed.append("no score kept in %s; run with -- record" % KEPT)
		else:
			for key: String in played:
				var was: Variant = (kept as Dictionary).get(key)
				if was == null or _ints(was) != played[key]:
					failed.append("%s: kept %s, played %s" % [key, was, played[key]])
	for line: String in failed:
		print("FAIL ", line)
	print("match: %d match(es), %d failure(s)" % [played.size(), failed.size()])
	get_tree().quit(1 if not failed.is_empty() else 0)

func _play(match_seed: int) -> Dictionary:
	var game: RefCounted = (load(PARTIDA) as Script).new()
	game.start(match_seed)
	game.play(TURNS)
	return game.score()

# JSON reads every number as a float.
static func _ints(read: Variant) -> Dictionary:
	var out: Dictionary = {}
	for key: Variant in (read as Dictionary):
		out[key] = int(read[key])
	return out

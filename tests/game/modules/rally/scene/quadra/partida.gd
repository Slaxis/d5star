# A match of rally, with no screen: the court, opened by a seed, with what its opening put on it, the ball and the
# two rackets (D11b), and the turns. The scene plays the court of the game; the tests play one by seed.
extends RefCounted

var court: Table = null
var ball: Thing = null
var rackets: Array[Thing] = []

## Plays on `on`, a court already open, or opens one of its own with `match_seed`.
func start(match_seed: int, on: Table = null) -> void:
	court = on
	if court == null:
		court = God.things.create("quadra") as Table
		court.start(match_seed)
	rackets.clear()
	for one: Thing in court.inside:
		if one.is_a("bola"):
			ball = one
		elif one.is_a("raquete"):
			rackets.append(one)

func play(turns: int) -> void:
	for _turn: int in turns:
		court.play_turn()

func score() -> Dictionary:
	var by_side: Dictionary = court.data["placar"]
	return { "esquerda": int(by_side["esquerda"]), "direita": int(by_side["direita"]),
		"embalos": int(court.data["embalos"]) }

# A match of rally, with no screen: the court, opened by a seed, with what its opening put on it, the ball and the
# two rackets (D11b), and the turns. The scene plays the court of the game; the tests play one by seed.
extends RefCounted

var court: Match = null
var ball: Thing = null
var rackets: Array[Thing] = []

## Plays on `on`, a court already open, or opens one of its own with `match_seed`.
func start(match_seed: int, on: Match = null) -> void:
	court = on
	if court == null:
		court = God.things.create("quadra") as Match
		court.start(match_seed)
	rackets.clear()
	for one: Thing in court.has_():
		if one.is_a("bola"):
			ball = one
		elif one.is_a("raquete"):
			rackets.append(one)

func play(turns: int) -> void:
	for _turn: int in turns:
		court.play_turn()

# The points of each side, in the box of its racket (D13b), and the rushes that ran out, by the placar.
func score() -> Dictionary:
	var out: Dictionary = { "embalos": int(court.data["embalos"]) }
	for racket: Thing in rackets:
		out[String(racket.attr("side"))] = int((racket.attr("pontos") as Dictionary)[Box.NOW])
	return out

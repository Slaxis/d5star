# A match of rally, with no screen: the court, the ball and the two rackets on it, and the turns. The scene plays
# one to look at; the tests play them by seed.
extends RefCounted

var court: Table = null
var ball: Thing = null
var rackets: Array[Thing] = []

func start(match_seed: int) -> void:
	court = God.things.create("quadra") as Table
	court.start(match_seed)
	ball = God.things.create("bola")
	court.put(ball)
	rackets = [God.things.create("esquerda"), God.things.create("direita")]
	for racket: Thing in rackets:
		court.put(racket)
	court.manifest("event.inicio", { "lado": "direita" }, ball)

func play(turns: int) -> void:
	for _turn: int in turns:
		court.play_turn()

func score() -> Dictionary:
	var by_side: Dictionary = court.data["placar"]
	return { "esquerda": int(by_side["esquerda"]), "direita": int(by_side["direita"]),
		"embalos": int(court.data["embalos"]) }

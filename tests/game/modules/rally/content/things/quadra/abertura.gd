# The opening of a match, the boot of the rally (D11b): when the court is open, it puts the ball and the two
# rackets on it and serves toward the right. A mod that puts another opening in the court opens differently.
extends Mechanic

func _on_received(_e: Event) -> void:
	var court: Universe = universe()
	var ball: Thing = God.things.create("bola")
	court.put(ball)
	for racket: String in ["esquerda", "direita"]:
		court.put(God.things.create(racket))
	send("event.inicio", { "lado": "direita" }, ball)

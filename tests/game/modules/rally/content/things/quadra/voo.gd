# The flight of the ball: on each tick it moves `speed` steps, bounces off the top and the bottom, and, at the
# column of a racket, sends that it arrived; the racket answers with a return or a point. A point serves again
# from the middle, toward the side that scored, with a serve drawn from the family `event.saque`.
extends Mechanic

func _on_received(e: Event) -> void:
	var ball: Thing = host
	if e.is_a("event.tick"):
		for _step: int in int(ball.attr("speed", 1)):
			_step_once(ball)
	elif e.is_a("event.rebatida"):
		ball.data["vx"] = -int(ball.data["vx"])
		ball.data["vy"] = int(e.data.get("vy", ball.data["vy"]))
	elif e.is_a("event.ponto"):
		_serve(ball, "direita" if String(e.data.get("lado", "")) == "esquerda" else "esquerda")
	elif e.is_a("event.inicio"):
		_serve(ball, String(e.data.get("lado", "")))

func _step_once(ball: Thing) -> void:
	var court: Match = universe() as Match
	var height: int = int(court.attr("height"))
	var margin: int = int(court.attr("margin"))
	var x: int = int(ball.data["x"]) + int(ball.data["vx"])
	var y: int = int(ball.data["y"]) + int(ball.data["vy"])
	if y <= 0 or y >= height - 1:
		ball.data["vy"] = -int(ball.data["vy"])
		y = clampi(y, 0, height - 1)
	ball.data["x"] = x
	ball.data["y"] = y
	send("event.posicao", { "x": x, "y": y, "vx": int(ball.data["vx"]) })
	var vx: int = int(ball.data["vx"])
	if vx < 0 and x <= margin:
		send("event.chegada", { "lado": "esquerda", "y": y, "bola": ball })
	elif vx > 0 and x >= int(court.attr("width")) - 1 - margin:
		send("event.chegada", { "lado": "direita", "y": y, "bola": ball })

func _serve(ball: Thing, toward: String) -> void:
	var court: Match = universe() as Match
	var drawn: String = God.things.pick({ "from": "event.saque" }, court.rng)
	ball.data["x"] = int(court.attr("width")) / 2
	ball.data["y"] = int(court.attr("height")) / 2
	ball.data["vx"] = -1 if toward == "esquerda" else 1
	ball.data["vy"] = int(God.things.data(drawn).get("vy", 0))

# The racket the machine plays: it follows the ball by `pace` a tick once the ball comes its way, in its half of the
# court, and when the ball arrives on its side it returns it if the ball is within its `size`; a little past that, it throws the match's dice, its `skill` against
# how far it is, and a miss is the point of the other side. Every return throws the dice too: where the ball hits
# the racket bends its flight, and each star or zero of the throw bends it further, up or down. A point missed by the
# other side goes in its box of points, `pontos` (D13b).
extends Mechanic

var _ball_y: int = -1

func _on_received(e: Event) -> void:
	var racket: Thing = host
	if e.is_a("event.posicao"):
		var left: bool = String(racket.attr("side")) == "esquerda"
		var half: int = int(universe().attr("width")) / 2
		var mine: bool = int(e.data["x"]) < half if left else int(e.data["x"]) >= half
		var coming: bool = (int(e.data["vx"]) < 0) == left
		_ball_y = int(e.data["y"]) if coming and mine else -1
	elif e.is_a("event.tick"):
		_follow(racket)
	elif e.is_a("event.chegada") and String(e.data.get("lado", "")) == String(racket.attr("side")):
		_meet(racket, e.data["bola"] as Thing, int(e.data["y"]))
	elif e.is_a("event.ponto") and String(e.data.get("lado", "")) != String(racket.attr("side")):
		Box.fill(racket, "pontos", 1)

func _follow(racket: Thing) -> void:
	if _ball_y < 0:
		return
	var half: int = int(racket.attr("size")) / 2
	var height: int = int(universe().attr("height"))
	var pace: int = int(racket.attr("pace"))
	var y: int = int(racket.data["y"])
	racket.data["y"] = clampi(y + clampi(_ball_y - y, -pace, pace), half, height - 1 - half)

func _meet(racket: Thing, ball: Thing, ball_y: int) -> void:
	var offset: int = ball_y - int(racket.data["y"])
	var past: int = absi(offset) - int(racket.attr("size")) / 2
	var outcome: D5.Outcome = (universe() as Match).against(int(racket.attr("skill")), 5 + maxi(past, 0) * 2)
	if outcome == null:
		return
	if past > 0 and outcome.margin < 0:
		send("event.ponto", { "lado": String(racket.attr("side")) }, ball)
		return
	var spin: int = offset / int(attribute("spread", 2)) + outcome.stars - outcome.zeros
	send("event.rebatida", { "vy": clampi(spin, -2, 2) }, ball)

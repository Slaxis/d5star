# The racket the machine plays: it follows the ball by `pace` a tick once the ball comes its way, in its half of the
# court, and when the ball arrives on its side it returns it if the ball is within its `size`, throwing the match's
# dice, its `skill`, for the bend: where the ball hits the racket bends its flight, and each star or zero of the throw
# bends it further, up or down. A little past its size, it stretches, and a miss is the point of the other side. A
# stretch takes `stretch` of its box of `stamina`, which fills again by its `refill` at the end of each turn (D52): a
# racket that stretched a moment ago has not enough, and does not reach. A stretch is the roll in two steps (D51): its
# `skill` against how far the ball is says whether it reaches it, and then its `power` how hard it strikes, each `step`
# of it bending the flight further toward the edge of the racket the ball hit. A point missed by the other side goes
# in its box of points, `pontos` (D13b).
extends Mechanic

var _ball_y: int = -1

func _on_received(e: Event) -> void:
	var racket: Thing = host
	if e.is_("event.posicao"):
		var left: bool = String(racket.attr("side")) == "esquerda"
		var half: int = int(universe().attr("width")) / 2
		var mine: bool = int(e.data["x"]) < half if left else int(e.data["x"]) >= half
		var coming: bool = (int(e.data["vx"]) < 0) == left
		_ball_y = int(e.data["y"]) if coming and mine else -1
	elif e.is_("event.tick"):
		_follow(racket)
	elif e.is_("event.chegada") and String(e.data.get("lado", "")) == String(racket.attr("side")):
		_meet(racket, e.data["bola"] as Thing, int(e.data["y"]))
	elif e.is_("event.ponto") and String(e.data.get("lado", "")) != String(racket.attr("side")):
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
	var court: Match = universe() as Match
	var offset: int = ball_y - int(racket.data["y"])
	var past: int = absi(offset) - int(racket.attr("size")) / 2
	if past <= 0:
		var outcome: D5.Outcome = court.against(int(racket.attr("skill")), 5)
		if outcome != null:
			_strike(ball, offset, outcome.stars - outcome.zeros)
		return
	var stretch: float = float(attribute("stretch", 0))
	if Box.empty(racket, "stamina", stretch) < stretch:
		send("event.ponto", { "lado": String(racket.attr("side")) }, ball)
		return
	var stroke: D5.Attempt = court.attempt(int(racket.attr("skill")), 5 + past * 2, int(racket.attr("power")), 0,
		int(attribute("step", 0)))
	if stroke == null:
		return
	if not stroke.won():
		send("event.ponto", { "lado": String(racket.attr("side")) }, ball)
		return
	_strike(ball, offset, signi(offset) * stroke.amount + stroke.first.stars - stroke.first.zeros)

# Returns the ball: where it hit the racket bends its flight, and `bend` more, up or down.
func _strike(ball: Thing, offset: int, bend: int) -> void:
	var spin: int = offset / int(attribute("spread", 2)) + bend
	send("event.rebatida", { "vy": clampi(spin, -2, 2) }, ball)

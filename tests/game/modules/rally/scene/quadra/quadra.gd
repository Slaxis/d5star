# The court on the screen: machine against machine, a match that plays itself, like a screen saver. It is a World
# (D11b), a scene of the game's universe, the court the boot opened; what it draws is a Node2D of its own: the court
# and the score by hand, and the ball and the rackets dressed by their skins (D39), each mounted as a node of the
# shelf (Thing2D.mount) and painted by the chroma of the rally, the ball orange while it rushes. ESC leaves.
extends World

const TICKS_PER_SECOND: float = 30.0
const PARTIDA := preload("partida.gd")
const LIBRARY_CFG: String = "res://addons/d5star/plugin.cfg"

var _match: RefCounted = null
var _wait: float = 0.0
var _version: String = ""
var _screen: Node2D = null
# The node of the ball and of each racket, by the Thing.
var _nodes: Dictionary = {}
var _rushed: bool = false

func _ready() -> void:
	_screen = Node2D.new()
	add_child(_screen)
	_screen.draw.connect(_draw_court)
	_match = PARTIDA.new()
	_match.start(int(Time.get_unix_time_from_system()), universe as Match)
	for one: Thing in [_match.ball] + _match.rackets:
		var node: Node2D = Thing2D.mount(one)
		_screen.add_child(node)
		_nodes[one] = node
	var cfg := ConfigFile.new()
	if cfg.load(LIBRARY_CFG) == OK:
		_version = String(cfg.get_value("plugin", "version", ""))

func _process(delta: float) -> void:
	_wait += delta
	while _wait >= 1.0 / TICKS_PER_SECOND:
		_wait -= 1.0 / TICKS_PER_SECOND
		_match.play(1)
	_place()
	_screen.queue_redraw()

# Puts the ball and each racket where it is, as big as it is, and paints the ball orange while it rushes.
func _place() -> void:
	var court: Match = _match.court
	var size: Vector2 = _screen.get_viewport_rect().size
	var cell: float = minf(size.x / float(court.attr("width")), (size.y - 60.0) / float(court.attr("height")))
	var origin := Vector2((size.x - cell * float(court.attr("width"))) / 2.0, 40.0)
	for racket: Thing in _match.rackets:
		var tall: int = int(racket.attr("size")) / 2 * 2 + 1
		_nodes[racket].position = origin + Vector2(float(racket.attr("x")) + 0.5, float(racket.data["y"]) + 0.5) * cell
		_sprite(racket).scale = Vector2(cell, cell * tall) / 2.0
	var ball: Thing = _match.ball
	_nodes[ball].position = origin + (Vector2(float(ball.data["x"]), float(ball.data["y"])) + Vector2.ONE * 0.5) * cell
	_sprite(ball).scale = Vector2.ONE * cell / 2.0
	var rushed: bool = int(ball.attr("speed")) > int(ball.data["speed"])
	if rushed != _rushed:
		_rushed = rushed
		_sprite(ball).repaint({ "main": Color(1.0, 0.55, 0.2) if rushed else Color.WHITE })

func _sprite(thing: Thing) -> SpriteThing2D:
	for child: Node in (_nodes[thing] as Node).get_children():
		if child is SpriteThing2D:
			return child as SpriteThing2D
	return null

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
		go("quit")

func _draw_court() -> void:
	var court: Match = _match.court
	var size: Vector2 = _screen.get_viewport_rect().size
	var cell: float = minf(size.x / float(court.attr("width")), (size.y - 60.0) / float(court.attr("height")))
	var origin := Vector2((size.x - cell * float(court.attr("width"))) / 2.0, 40.0)
	_screen.draw_rect(Rect2(Vector2.ZERO, size), Color(0.05, 0.05, 0.08))
	_screen.draw_rect(Rect2(origin, Vector2(court.attr("width"), court.attr("height")) * cell), Color(0.3, 0.3, 0.4), false, 2.0)
	var score: Dictionary = _match.score()
	var font: Font = ThemeDB.fallback_font
	_screen.draw_string(font, Vector2(0, 30), "%d   %d" % [score["esquerda"], score["direita"]], HORIZONTAL_ALIGNMENT_CENTER, size.x, 24)
	_screen.draw_string(font, Vector2(0, size.y - 8), "d5star lib " + _version, HORIZONTAL_ALIGNMENT_CENTER, size.x, 14, Color(0.5, 0.5, 0.6))

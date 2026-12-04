# Tests for the Universe (D11a, sw1:R6, "o Universe é o agregado e o World é uma cena daquele Universe"): the Thing
# that holds a game, with the seeded draw of the match and a space of its own, the public channel of every Thing put
# in it; a Match is a universe with phases, turns and a die. A game with no turns plays on a universe alone.
#
# And the boot (D11b): the module names its universe in its `game.json`, the Game makes it and starts it, and the
# fact `started` it sends about itself is the boot of the module, heard by a mechanic inside it. The World, the
# scene of a universe, is a Node, so it may show a 3D map.
#
# They run on the rally's Things, which the runner activates, and on a universe of a game with no turns, `vazio`.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

var _heard: Array[String] = []

func tests() -> Array:
	return [
		"test_a_universe_with_no_turns_hosts_and_draws_by_seed",
		"test_a_match_is_a_universe_with_phases",
		"test_the_die_and_the_match_are_things_of_the_library_s_module",
		"test_a_match_throws_its_dice_with_its_draw",
		"test_a_mechanic_finds_the_universe_its_thing_is_in",
		"test_the_module_names_its_universe_and_the_game_starts_it",
		"test_a_universe_that_is_none_stops_the_boot",
		"test_a_world_is_a_node_that_holds_a_3d_map",
	]

# A universe with no match: what is put in it shares its space and hears there, and the same seed draws the same.
func test_a_universe_with_no_turns_hosts_and_draws_by_seed(h: TestHelper) -> void:
	var one: Universe = _bare()
	h.assert_true(one != null and not one is Match, "a universe of a game with no turns is made, and is no match")
	one.start(7)
	var ball: Thing = God.things.create("bola") as Thing
	one.put(ball)
	h.assert_true(ball.host == one, "a Thing put in it is inside it")
	h.assert_eq(ball.space, StringName(String(one.proper_name) + Channel.SPACE), "and shares its space")
	_heard.clear()
	Channel.of(one.space).subscribe(&"chegada", _hear)
	ball.send("event.chegada", { "lado": "esquerda" })
	h.assert_eq(_heard, ["chegada"] as Array[String], "what a Thing in it sends in public, its space hears")
	Channel.of(one.space).unsubscribe(&"chegada", _hear)
	var other: Universe = _bare()
	other.start(7)
	h.assert_eq([one.rng.randi(), one.rng.randi()], [other.rng.randi(), other.rng.randi()], "the same seed draws the same")
	h.assert_true(one.space != other.space, "and each universe has a space of its own")

# A Match is a universe: start opens it as a universe does, with its dice, and a turn plays its phases.
func test_a_match_is_a_universe_with_phases(h: TestHelper) -> void:
	var court: Match = God.things.create("quadra") as Match
	h.assert_true(court is Universe, "the court is a universe")
	court.start(7)
	var bare: Universe = _bare()
	bare.start(7)
	h.assert_eq(court.rng.seed, bare.rng.seed, "seeded as a universe is")
	h.assert_eq(court.space, StringName(String(court.proper_name) + Channel.SPACE), "with a space of its own")
	h.assert_true(court.dice != null and court.dice.host == court, "and its dice inside it")
	court.play_turn()
	h.assert_eq(court.turn, 1, "a turn plays its phases and counts")

# The die and the match are no natives (D13a): they are Things of the D5Star's own module, a heir of `thing` and a
# heir of `universe`, each with its script beside its JSON; a game names its own as their heirs.
func test_the_die_and_the_match_are_things_of_the_library_s_module(h: TestHelper) -> void:
	h.assert_true(not Drive.is_native("dice") and not Drive.is_native("match") and not Drive.is_native("table"),
		"neither is a native, and the table is gone")
	h.assert_eq(God.things.lineage("quadra"), [&"quadra", &"match", &"universe"] as Array[StringName], "the court is a match, a universe")
	h.assert_eq(God.things.lineage("thing.dice.rally"), [&"rally", &"dice", &"thing"] as Array[StringName], "the rally's die is a die, a thing")
	h.assert_eq(Drive.script_by_id("match").resource_path, "res://addons/d5star/module/content/things/match/match.gd",
		"the match's script is the module's")
	h.assert_true(God.things.create("dice") is Dice, "and a die made from the module is a Dice")

# A match throws its dice with its seeded draw (D13a): the same seed, the same throws; the mechanic asks its match.
func test_a_match_throws_its_dice_with_its_draw(h: TestHelper) -> void:
	var throws: Array = []
	for i: int in 2:
		var court: Match = God.things.create("quadra") as Match
		court.start(11)
		var outcome: D5.Outcome = court.versus(3, 2)
		var other: D5.Outcome = court.against(3, 6)
		throws.append([outcome.margin, other.margin])
	h.assert_eq(throws[0], throws[1], "the same seed throws the same")

# `universe()` is the first universe up the hosts of a mechanic's Thing, a Match too (D13a).
func test_a_mechanic_finds_the_universe_its_thing_is_in(h: TestHelper) -> void:
	var bare: Universe = _bare()
	var ball: Thing = God.things.create("bola") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var voo: Mechanic = ball.mechanics[0]
	h.assert_true(voo.universe() == null, "in no universe, it finds none")
	bare.put(racket)
	bare.put(ball, racket)
	h.assert_true(voo.universe() == bare, "inside a racket in the universe, it finds the universe")
	h.assert_true(not voo.universe() is Match, "and no match, since the universe is none")
	var court: Match = God.things.create("quadra") as Match
	court.put(racket)
	h.assert_true(voo.universe() == court, "moved to the court, it finds the court, a match")

# The rally names the court in its game.json; opened, the court sends `started` about itself, and its opening, a
# mechanic inside it that listens to `started`, puts the ball and the rackets on it.
func test_the_module_names_its_universe_and_the_game_starts_it(h: TestHelper) -> void:
	h.assert_eq(God.rules.current().get_universe(), "quadra", "the rally names its universe")
	h.assert_eq(Game.universe_error("quadra"), "", "and the court is a universe")
	_heard.clear()
	Channel.tap(_tapped)
	var court: Universe = Game.open_universe("quadra", 7)
	Channel.untap(_tapped)
	h.assert_true(court is Match, "the Game makes it")
	h.assert_eq(_heard[0], "started", "and starts it: the first fact is `started`")
	var names: Array[String] = []
	for one: Thing in court.inside:
		if not one is Mechanic and not one is Dice:
			names.append(one.thing_id)
	h.assert_eq(names, ["bola", "esquerda", "direita"] as Array[String], "the opening put the ball and the rackets on it")
	h.assert_eq(Game.pick_seed(PackedStringArray(["module=rally", "seed=42"])), 42, "the seed comes from the command line")

# A universe the module names that is no universe, or no Thing at all, stops the boot with the reason.
func test_a_universe_that_is_none_stops_the_boot(h: TestHelper) -> void:
	h.assert_eq(Game.universe_error(""), "", "a game that names no universe boots with none")
	h.assert_eq(Game.universe_error("bola"), "The universe 'bola' is no heir of 'universe': its chain ends in 'thing'.",
		"a Thing that is no universe stops the boot")
	h.assert_eq(Game.universe_error("nenhum"), "The universe 'nenhum' is no Thing of the module.",
		"and so does a name no Thing has")

# A World is a Node, not a Node2D: what it shows is a child of its own, a 3D map with no 2D root; it reads the
# universe of the game.
func test_a_world_is_a_node_that_holds_a_3d_map(h: TestHelper) -> void:
	var scene := GDScript.new()
	scene.source_code = "extends World
"
	h.assert_eq(scene.reload(), OK, "a scene extends World")
	var world: Node = scene.new()
	h.assert_true(not world is CanvasItem and not world is Node3D, "a World is neither 2D nor 3D")
	var map := Node3D.new()
	world.add_child(map)
	h.assert_true(map.get_parent() == world, "a 3D map goes inside it")
	var before: Universe = The.universe
	The.universe = _bare()
	h.assert_true(world.get("universe") == The.universe, "it reads the universe of the game")
	The.universe = before
	world.free()

func _tapped(e: Event, _channel: StringName) -> void:
	_heard.append(String(e.thing_id))

# A universe of a game with no turns, as a module would write it: `{ "id": "universe.vazio" }`.
func _bare() -> Universe:
	God.things.register_type({ "id": "universe.vazio" })
	return God.things.create("vazio") as Universe

func _hear(e: Event) -> void:
	_heard.append(String(e.thing_id))

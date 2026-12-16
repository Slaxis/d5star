# Tests for the Universe (D11a, sw1:R6, "o Universe é o agregado e o World é uma cena daquele Universe"): the Thing
# that holds a game, with the seeded draw of the match, the root its Things' facts go down from (D27), and a channel
# where a screen hears them; a Match is a universe with phases, turns and a die. A game with no turns plays on a universe alone.
#
# And the boot (D11b): the module names its universe in its `game.json`, the Game makes it and starts it, and the
# fact `started` it sends about itself is the boot of the module, heard by a mechanic inside it. The World, the
# scene of a universe, is a Node, so it may show a 3D map.
#
# And the roll in two steps (D51, sw1:R20, "é um dc roll de 'conseguir' e um roll de yield"): one call of the dice,
# a first throw that says whether it succeeds and, only then, a second that says how much, a prize and one more per
# step of it.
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
		"test_the_roll_in_two_steps_succeeds_then_yields",
		"test_a_first_throw_that_loses_yields_nothing",
		"test_the_yield_grows_one_per_step",
		"test_a_blow_is_the_roll_in_two_steps",
		"test_a_match_throws_the_roll_in_two_steps_with_its_draw",
		"test_a_mechanic_finds_the_universe_its_thing_is_in",
		"test_the_module_names_its_universe_and_the_game_starts_it",
		"test_a_universe_that_is_none_stops_the_boot",
		"test_a_world_is_a_node_that_holds_a_3d_map",
	]

# A universe with no match: what is put in it is inside it, its facts go down from it and are told on its channel,
# and the same seed draws the same.
func test_a_universe_with_no_turns_hosts_and_draws_by_seed(h: TestHelper) -> void:
	var one: Universe = _bare()
	h.assert_true(one != null and not one is Match, "a universe of a game with no turns is made, and is no match")
	one.start(7)
	var ball: Thing = God.things.create("bola") as Thing
	one.put(ball)
	h.assert_true(ball.host == one, "a Thing put in it is inside it")
	h.assert_true(ball.top() == one, "and it is the root of the ball's tree")
	_heard.clear()
	Channel.of(one.proper_name).subscribe(&"chegada", _hear)
	ball.send("event.chegada", { "lado": "esquerda" })
	h.assert_eq(_heard, ["chegada"] as Array[String], "what a Thing in it sends, its channel tells")
	Channel.of(one.proper_name).unsubscribe(&"chegada", _hear)
	var other: Universe = _bare()
	other.start(7)
	h.assert_eq([one.rng.randi(), one.rng.randi()], [other.rng.randi(), other.rng.randi()], "the same seed draws the same")
	h.assert_true(one.proper_name != other.proper_name, "and each universe has a channel of its own")

# A Match is a universe: start opens it as a universe does, with its dice, and a turn plays its phases.
func test_a_match_is_a_universe_with_phases(h: TestHelper) -> void:
	var court: Match = God.things.create("quadra") as Match
	h.assert_true(court is Universe, "the court is a universe")
	court.start(7)
	var bare: Universe = _bare()
	bare.start(7)
	h.assert_eq(court.rng.seed, bare.rng.seed, "seeded as a universe is")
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

# The rule: `base` and 2d5* past `dc` succeeds; then `power` and 2d5* yields the prize and one per whole step of it,
# when it comes out above 0. The same seed throws the same attempt.
func test_the_roll_in_two_steps_succeeds_then_yields(h: TestHelper) -> void:
	var seen: Dictionary = { "failed": 0, "yielded": 0, "fell_short": 0 }
	var broken: Array[int] = []
	for one_seed: int in range(1, 61):
		var go: D5.Attempt = D5.attempt(4, 9, 1, _rng(one_seed), 1, 5)
		var again: D5.Attempt = D5.attempt(4, 9, 1, _rng(one_seed), 1, 5)
		if _told(go) != _told(again):
			broken.append(one_seed)
		if not go.won():
			seen["failed"] += 1
			if go.amount != 0 or go.second != null or go.first.margin != 4 + go.first.rolled - 9:
				broken.append(one_seed)
		elif go.second.won():
			seen["yielded"] += 1
			if go.second.margin != 1 + go.second.rolled or go.amount != 1 + floori(go.second.margin / 5.0):
				broken.append(one_seed)
		else:
			seen["fell_short"] += 1
			if go.amount != 0:
				broken.append(one_seed)
	h.assert_eq(broken, [] as Array[int], "each attempt is its rule, and the same seed throws it again the same")
	h.assert_true(seen["failed"] > 0 and seen["yielded"] > 0 and seen["fell_short"] > 0,
		"and the seeds saw a failure, a yield and a yield that fell short: %s" % seen)
	h.assert_eq(D5.attempt(30, 0, 30, _rng(1), -100).amount, 0, "a yield is never below 0")

# A first throw that loses yields nothing and throws no second: the draw goes on as after the first throw alone.
func test_a_first_throw_that_loses_yields_nothing(h: TestHelper) -> void:
	var rng: RandomNumberGenerator = _rng(5)
	var twin: RandomNumberGenerator = _rng(5)
	var go: D5.Attempt = D5.attempt(-40, 0, 99, rng)
	D5.read(twin)
	h.assert_eq([go.won(), go.amount, go.second == null], [false, 0, true], "it fails, yields 0, and has no second throw")
	h.assert_eq(rng.randi(), twin.randi(), "and took only the dice of the first")
	var met: D5.Attempt = D5.attempt_versus(-40, 40, 99, 0, _rng(5))
	h.assert_eq([met.won(), met.amount, met.second == null], [false, 0, true], "so does a contest")

# One more step of power is one more of yield; a smaller step counts more of them.
func test_the_yield_grows_one_per_step(h: TestHelper) -> void:
	var grew: Array[int] = []
	var finer: Array[bool] = []
	for one_seed: int in range(1, 31):
		var go: D5.Attempt = D5.attempt(40, 0, 6, _rng(one_seed), 1, 5)
		var stronger: D5.Attempt = D5.attempt(40, 0, 6 + 5, _rng(one_seed), 1, 5)
		var fine: D5.Attempt = D5.attempt(40, 0, 6, _rng(one_seed), 1, 2)
		if go.second.won():
			grew.append(stronger.amount - go.amount)
			finer.append(fine.amount == 1 + floori(go.second.margin / 2.0) and fine.amount >= go.amount)
	h.assert_true(grew.size() > 20, "most yields come out above 0 with a power of 6")
	h.assert_eq(grew, _filled(grew.size(), 1), "5 more power, with a step of 5, is one more each time")
	h.assert_true(not finer.has(false), "and a step of 2 counts one per 2 of the same throw")

# The blow of a game, to hit and then to hurt (sw1's: both contests, `blow` and `per_degree` 1 per degree of 5 and
# `luck_damage` per star of the second), written with `attempt_versus`, gives the same damage from the same seed as
# the game's two `versus`, written out here, and leaves the draw at the same place.
func test_a_blow_is_the_roll_in_two_steps(h: TestHelper) -> void:
	var by_game: Array = []
	var by_attempt: Array = []
	var after: Array = []
	for one_seed: int in range(1, 13):
		var aim: int = 3 + one_seed % 4
		var dodge: int = 4
		var force: int = 2 + one_seed % 3
		var armor: int = 3
		var game_rng: RandomNumberGenerator = _rng(one_seed)
		var hit: D5.Outcome = D5.versus(aim, dodge, game_rng)
		var damage: int = 0
		if hit.won():
			var hurt: D5.Outcome = D5.versus(force, armor, game_rng)
			if hurt.won():
				damage = 1 + hurt.whole_degrees() * 1 + hurt.stars * 1
		by_game.append(damage)
		var rng: RandomNumberGenerator = _rng(one_seed)
		var blow: D5.Attempt = D5.attempt_versus(aim, dodge, force, armor, rng, 1)
		by_attempt.append(blow.amount + (blow.second.stars * 1 if blow.second != null and blow.second.won() else 0))
		after.append(game_rng.randi() == rng.randi())
	h.assert_eq(by_attempt, by_game, "the same damage, seed by seed: %s" % [by_game])
	h.assert_true(not after.has(false), "and the same dice taken")
	h.assert_true(by_game.max() > 0 and by_game.has(0), "the seeds saw blows that hurt and blows that did not")

# A match throws the attempt with its dice and its draw: the same seed, the same attempt; the step is the die's
# degree when the call names none.
func test_a_match_throws_the_roll_in_two_steps_with_its_draw(h: TestHelper) -> void:
	var thrown: Array = []
	for i: int in 2:
		var court: Match = God.things.create("quadra") as Match
		court.start(11)
		var go: D5.Attempt = court.attempt(30, 7, 3)
		var met: D5.Attempt = court.attempt_versus(30, 4, 3, 2, 2, 3)
		thrown.append([_told(go), _told(met)])
		h.assert_eq([go.first.degree, go.second.degree, met.second.degree], [court.dice.degree(), court.dice.degree(), 3],
			"the step is the die's degree when the call names none")
	h.assert_eq(thrown[0], thrown[1], "the same seed throws the same")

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
	for one: Thing in court.has_():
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

# A universe of a game with no turns, as a module would write it: `{ "id": "Universe.vazio" }`.
func _bare() -> Universe:
	God.things.register_type({ "id": "Universe.vazio" })
	return God.things.create("vazio") as Universe

func _hear(e: Event) -> void:
	_heard.append(String(e.thing_id))

func _rng(one_seed: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = one_seed
	return rng

# An attempt as numbers: whether it won, what it yields, and each throw's margin and stars.
static func _told(go: D5.Attempt) -> Array:
	var second: Array = [go.second.margin, go.second.stars] if go.second != null else []
	return [go.won(), go.amount, go.first.margin, go.first.stars, second]

static func _filled(size: int, value: int) -> Array[int]:
	var out: Array[int] = []
	for _i: int in size:
		out.append(value)
	return out

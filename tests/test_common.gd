# Tests for the common Things of the library's own module (D13b, "Ex Stat (um Variable) Box (Um variable com min,
# max, atual e função pra encher e esvaziar)"): two species a game names without writing either. A `stat` is a
# number of a Thing, an int from 0 up, as an AGI of 10; a `box` is how much there is now, `now`, between its `min`, 0
# when it says none, and its `max`: a number written over a box goes to its `now`, a map merges, and a Thing fills or
# empties a box of its own with `Box.fill` and `Box.empty`, never past its bounds.
#
# They run on the rally, which writes neither: the racket's skill is a stat, the ball's speed a `rapidez`, a heir of
# stat up to 12, and each racket keeps its points in a box, `pontos`, filled when the other side misses.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const PARTIDA: String = "res://addons/d5star/tests/game/modules/rally/scene/quadra/partida.gd"

func tests() -> Array:
	return [
		"test_a_stat_is_an_int_from_zero",
		"test_a_box_settles_now_between_min_and_max",
		"test_fill_and_empty_never_cross_the_bounds",
		"test_an_effect_over_a_box_fills_it_or_empties_it",
		"test_a_heir_grows_a_box_with_a_map",
		"test_a_game_uses_stat_and_box_writing_none",
	]

# A stat reads an int, never below 0; the rapidez is a stat with a top of its own.
func test_a_stat_is_an_int_from_zero(h: TestHelper) -> void:
	var stat: Species = Species.find("stat")
	h.assert_eq([stat.settle(4.0), stat.settle(-3)], [4, 0], "4.0 reads 4, and -3 reads 0")
	var racket: Thing = God.things.create("esquerda") as Thing
	h.assert_eq(racket.species_of("skill").thing_id, "stat", "the racket's skill is a stat")
	h.assert_eq(typeof(racket.attr("skill")), TYPE_INT, "and reads an int")
	h.assert_eq(God.things.lineage("rapidez"), [&"rapidez", &"stat", &"species"] as Array[StringName], "the rapidez is a stat")
	h.assert_eq(Species.find("rapidez").settle(-1.0), 0, "so it reads no less than 0, as a stat")

# What a box reads has its `now` between its `min` and its `max`; with no `min`, 0, and with no `max`, no top.
func test_a_box_settles_now_between_min_and_max(h: TestHelper) -> void:
	var box: Species = Species.find("box")
	h.assert_true(box is Box, "the box of the module is a Box")
	h.assert_eq(box.settle({ "now": 7.0, "max": 5.0 })["now"], 5.0, "7 in a box of 5 reads 5")
	h.assert_eq(box.settle({ "now": -2.0, "max": 5.0 })["now"], 0.0, "below 0 reads 0")
	h.assert_eq(box.settle({ "now": 1.0, "min": 2.0, "max": 5.0 })["now"], 2.0, "below its own min, its min")
	h.assert_eq(box.settle({ "now": 1000.0 })["now"], 1000.0, "and a box with no max has no top")

# Fill and empty change the box of one Thing only, and say how much went in or came out.
func test_fill_and_empty_never_cross_the_bounds(h: TestHelper) -> void:
	var left: Thing = God.things.create("esquerda") as Thing
	var right: Thing = God.things.create("direita") as Thing
	h.assert_eq(Box.fill(left, "pontos", 3), 3.0, "3 go in")
	h.assert_eq(Box.fill(left, "pontos", 200), 96.0, "of 200 more, only the 96 that fit")
	h.assert_eq(left.attr("pontos")["now"], 99.0, "the box is full")
	h.assert_eq(Box.empty(left, "pontos", 500), 99.0, "of 500 taken, only the 99 there")
	h.assert_eq(Box.fill(right, "pontos", 1), 1.0, "the other racket's box is its own")
	h.assert_eq(left.attr("pontos")["now"], 0.0, "and the first stays empty")
	h.assert_eq(Box.fill(left, "skill", 1), 0.0, "a field that is no box takes nothing")

# An effect over a box goes to its `now`, through the box: "+2" fills it, "-5" empties it, never below its min.
func test_an_effect_over_a_box_fills_it_or_empties_it(h: TestHelper) -> void:
	var racket: Thing = God.things.create("esquerda") as Thing
	var boost := Effect.new()
	boost.data = { "mods": { "pontos": "+2" } }
	racket.add(boost)
	h.assert_eq(racket.attr("pontos"), { "now": 2.0, "max": 99.0 }, "+2 over an empty box reads 2")
	racket.remove(boost)
	var drain := Effect.new()
	drain.data = { "mods": { "pontos": "-5" } }
	racket.add(drain)
	h.assert_eq(racket.attr("pontos")["now"], 0.0, "-5 over it reads 0, its min")

# A heir writes a map over its ancestor's box, and it merges: its `max` grows and its `now` stays.
func test_a_heir_grows_a_box_with_a_map(h: TestHelper) -> void:
	var grown: Dictionary = Species.merge_fields({ "species": { "vida": "box" }, "vida": { "now": 3.0, "max": 5.0 } },
		{ "vida": { "max": "+2" } })
	h.assert_eq(grown["vida"], { "now": 3.0, "max": 7.0 }, "a heir's { max: +2 } grows a box of 5 to 7")
	h.assert_eq(Species.merge_fields({ "species": { "vida": "box" }, "vida": { "now": 3.0, "max": 5.0 } },
		{ "vida": "+1" })["vida"], { "now": 4.0, "max": 5.0 }, "and a heir's +1 fills it")

# The rally writes neither species: they come from the D5Star's module. Its points are in the rackets' boxes, the
# same the placar counts.
func test_a_game_uses_stat_and_box_writing_none(h: TestHelper) -> void:
	h.assert_true(Drive.script_by_id("box").resource_path.begins_with("res://addons/d5star/module/"), "the box is the module's")
	h.assert_true(God.things.data("species.stat").get("type") == "int", "and so is the stat")
	var game: RefCounted = (load(PARTIDA) as Script).new()
	game.start(1)
	game.play(600)
	var court: Thing = game.court
	var placar: Dictionary = court.data["placar"]
	var score: Dictionary = game.score()
	h.assert_eq([score["esquerda"], score["direita"]], [int(placar["esquerda"]), int(placar["direita"])],
		"each racket's box holds the points the placar counts")
	h.assert_true(int(score["esquerda"]) + int(score["direita"]) > 0, "and points were played")

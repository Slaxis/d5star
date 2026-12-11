# Tests for the thing methods (D30, sw1:R16): a thing method ends in `_` and only asks what a Thing is or has, by
# the keys `is` and `has`; it answers and changes nothing. `has_(name)` is what a Thing has at the first level, the
# Things inside it, that are `name`, or all of them when it names none: a copy, never null. The list itself is
# private, `_has`, and only `add` and `remove` change it ("o has_ sem parametro vai tudo. e a lista pode ser _has,
# pq é privado so acessivel pelo add e remove").
#
# They run on the rally's Things, which the runner activates.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

func tests() -> Array:
	return [
		"test_has_lists_what_a_thing_holds",
		"test_has_with_a_name_gives_only_what_is_that",
		"test_has_gives_a_copy_and_changing_it_changes_nothing",
		"test_has_of_nothing_is_empty_not_null",
		"test_has_answers_only_the_first_level",
	]

# The ball's JSON writes `"has": ["Mechanic.voo", "Tag.rapida"]`: it has both, in that order, and what `add` puts in
# after them.
func test_has_lists_what_a_thing_holds(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(_ids(ball.has_()), ["voo", "rapida"], "the ball has its flight and its tag, as its JSON writes them")
	var racket: Thing = God.things.create("esquerda") as Thing
	racket.add(ball)
	h.assert_true(racket.has_().has(ball), "a Thing put in with add is among what its host has")
	racket.remove(ball)
	h.assert_true(not racket.has_().has(ball), "and taken out with remove, it is not")

# With a name, only what is that name, by its chain: a native's name gives every heir of it.
func test_has_with_a_name_gives_only_what_is_that(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(_ids(ball.has_(&"voo")), ["voo"], "by its own name")
	h.assert_eq(_ids(ball.has_(&"mechanic")), ["voo"], "by a name up its chain: the flight is a mechanic")
	h.assert_eq(_ids(ball.has_(&"tag")), ["rapida"], "the tag is a tag")
	h.assert_eq(_ids(ball.has_(&"raquete")), [], "and nothing it has is a racket")

# What it gives is a copy: emptying it, or putting a Thing in it, leaves the Thing as it was.
func test_has_gives_a_copy_and_changing_it_changes_nothing(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var given: Array[Thing] = ball.has_()
	given.clear()
	h.assert_eq(ball.has_().size(), 2, "emptying the list empties nothing of the ball")
	var also: Array[Thing] = ball.has_()
	also.append(God.things.create("esquerda") as Thing)
	h.assert_eq(_ids(ball.has_()), ["voo", "rapida"], "and a Thing put in the list is not in the ball")
	var named: Array[Thing] = ball.has_(&"voo")
	named.clear()
	h.assert_eq(_ids(ball.has_(&"voo")), ["voo"], "a list by a name is a copy too")

# A Thing that has nothing answers an empty list, typed, and so does a name nothing it has is.
func test_has_of_nothing_is_empty_not_null(h: TestHelper) -> void:
	var bare := Thing.new()
	var all: Array[Thing] = bare.has_()
	h.assert_true(all != null and all.is_empty(), "a Thing that has nothing has an empty list")
	var ball: Thing = God.things.create("bola") as Thing
	var none: Array[Thing] = ball.has_(&"quadra")
	h.assert_true(none != null and none.is_empty(), "and a name it has none of gives an empty list")

# Each Thing answers for itself: what is inside a Thing it has is not what it has.
func test_has_answers_only_the_first_level(h: TestHelper) -> void:
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	racket.add(ball)
	var flight: Thing = ball.has_(&"voo")[0]
	var tag: Thing = ball.has_(&"rapida")[0]
	h.assert_eq(_ids(racket.has_()), ["maquina", "bola"], "the racket has its player and the ball, and no more")
	h.assert_true(not racket.has_().has(flight) and not racket.has_().has(tag), "neither is among what the racket has")
	h.assert_eq(_ids(racket.has_(&"voo")), [], "asked by name, the ball's flight is not the racket's")

func _ids(things: Array[Thing]) -> Array:
	var out: Array = []
	for one: Thing in things:
		out.append(one.thing_id)
	return out

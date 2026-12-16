# Tests for the thing methods (D30, D31, sw1:R15, sw1:R16): a thing method ends in `_` and only asks what a Thing is
# or has, by the keys `is` and `has`; it answers and changes nothing.
#
# `has_(name)` is what a Thing has at the first level, the Things inside it, that are `name`, or all of them when it
# names none: a copy, never null. The list itself is private, `_has`, and only `add` and `remove` change it ("o has_
# sem parametro vai tudo. e a lista pode ser _has, pq é privado so acessivel pelo add e remove").
#
# `is_(name)` is what a Thing is: by its id's chain, by the Tags of its `is`, and by an Effect while it lasts ("um
# Effect é um Tag mais algo de temporalidade no contrato"). A Tag brings what it does to the Thing that carries it:
# its `has` plugs in there, its `mods` and `blocks` count in the Thing's union; taking it off takes it all off. A Tag
# goes only on what it reaches, and an Effect of a host counts for the Things inside it only when it is `around`.
#
# They run on the rally's Things, which the runner activates, and on Tags the tests register for a while.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

func tests() -> Array:
	return [
		"test_has_lists_what_a_thing_holds",
		"test_has_with_a_name_gives_only_what_is_that",
		"test_has_gives_a_copy_and_changing_it_changes_nothing",
		"test_has_of_nothing_is_empty_not_null",
		"test_has_answers_only_the_first_level",
		"test_is_reads_the_chain_the_tags_and_the_effects",
		"test_is_with_no_name_lists_the_tags_and_effects_it_carries",
		"test_every_copy_of_a_group_tag_is_the_group",
		"test_a_tag_brings_its_mechanics_to_its_host",
		"test_taking_a_tag_off_takes_off_what_it_brought",
		"test_a_tag_mods_count_in_the_union",
		"test_a_tag_that_does_not_reach_is_refused",
		"test_an_effect_is_a_tag_while_it_lasts",
		"test_an_effect_of_a_host_counts_inside_only_around",
		"test_an_add_in_one_tree_leaves_the_union_of_another_untouched",
		"test_an_effect_around_reaches_what_is_below_after_it_comes",
		"test_a_thing_moved_reads_the_effects_of_its_new_host",
		"test_what_comes_or_goes_counts_in_the_thing_and_in_each_host_above",
		"test_a_change_counts_in_no_sibling_and_in_no_other_tree",
		"test_a_thing_moved_counts_in_the_host_it_left_and_in_the_one_it_came_to",
		"test_a_tag_in_has_stops_the_boot",
		"test_what_only_an_effect_writes_stops_the_boot_elsewhere",
		"test_is_a_is_gone",
	]

# The ball's JSON writes `"is": ["Tag.rapida"], "has": ["Mechanic.voo"]`: it has its flight, and what `add` puts in
# after it; its tag is what it is, not what it has.
func test_has_lists_what_a_thing_holds(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(_ids(ball.has_()), ["voo", "skin"], "the ball has its flight and its skin (D39), as its JSON writes them, and not its tag")
	var racket: Thing = God.things.create("esquerda") as Thing
	racket.add(ball)
	h.assert_true(racket.has_().has(ball), "a Thing put in with add is among what its host has")
	racket.remove(ball)
	h.assert_true(not racket.has_().has(ball), "and taken out with remove, it is not")

# With a name, only what is that name (`is_`): by its chain, a native's name gives every heir of it, and by its Tags.
func test_has_with_a_name_gives_only_what_is_that(h: TestHelper) -> void:
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	racket.add(ball)
	h.assert_eq(_ids(racket.has_(&"bola")), ["bola"], "by its own name")
	h.assert_eq(_ids(racket.has_(&"mechanic")), ["maquina"], "by a name up its chain: the player is a mechanic")
	h.assert_eq(_ids(racket.has_(&"rapida")), ["bola"], "by a Tag it carries: the ball is rapida")
	h.assert_eq(_ids(racket.has_(&"raquete")), [], "and nothing it has is a racket")

# What it gives is a copy: emptying it, or putting a Thing in it, leaves the Thing as it was.
func test_has_gives_a_copy_and_changing_it_changes_nothing(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var given: Array[Thing] = ball.has_()
	given.clear()
	h.assert_eq(ball.has_().size(), 2, "emptying the list empties nothing of the ball")
	var also: Array[Thing] = ball.has_()
	also.append(God.things.create("esquerda") as Thing)
	h.assert_eq(_ids(ball.has_()), ["voo", "skin"], "and a Thing put in the list is not in the ball")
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
	h.assert_eq(_ids(racket.has_()), ["maquina", "skin", "bola"], "the racket has its player, its skin and the ball, and no more")
	h.assert_true(not racket.has_().has(flight), "the ball's flight is not among what the racket has")
	h.assert_eq(_ids(racket.has_(&"voo")), [], "asked by name, the ball's flight is not the racket's")

# What a Thing is: its id's chain, the Tags of its `is` and the names they inherit, and an Effect while it is on; a
# Thing that carries a Tag is no Tag.
func test_is_reads_the_chain_the_tags_and_the_effects(h: TestHelper) -> void:
	_register([{ "id": "Tag.veloz" }, { "id": "Tag.veloz.raio" }])
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_true(ball.is_(&"bola") and ball.is_(&"thing"), "the ball is its chain")
	h.assert_true(ball.is_(&"rapida") and ball.is_("Tag.rapida"), "and the Tag of its is, by name or by whole id")
	h.assert_true(not ball.is_(&"tag") and not ball.is_(&"raquete"), "but no Tag, and no racket")
	ball.add(God.things.create("raio") as Thing)
	h.assert_true(ball.is_(&"raio") and ball.is_(&"veloz"), "a Tag it carries counts with the names it inherits")
	var rush: Effect = God.things.create("embalo") as Effect
	ball.add(rush)
	h.assert_true(ball.is_(&"embalo") and not ball.is_(&"effect"), "an Effect on it counts too, and it is no Effect")
	ball.remove(rush)
	h.assert_true(not ball.is_(&"embalo"), "and once off, it no longer does")
	_forget()

# `is_()` with no name is what a Thing carries in its `is` (D32): a copy of its Tags and its Effects, in the order they
# came, as `has_()` with no name is all it has; empty and never null when it carries none.
func test_is_with_no_name_lists_the_tags_and_effects_it_carries(h: TestHelper) -> void:
	_register([{ "id": "Tag.veloz" }, { "id": "Tag.veloz.raio" }])
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(_ids(ball.is_()), ["rapida"], "the ball carries the Tag of its is")
	ball.add(God.things.create("raio") as Thing)
	var rush: Effect = God.things.create("embalo") as Effect
	ball.add(rush)
	h.assert_eq(_ids(ball.is_()), ["rapida", "raio", "embalo"], "then the Tag and the Effect it took, in their order")
	var carried: Array = ball.is_()
	carried.clear()
	h.assert_eq(ball.is_().size(), 3, "a copy: emptying it takes nothing off the ball")
	ball.remove(rush)
	h.assert_eq(_ids(ball.is_()), ["rapida", "raio"], "the Effect taken off is no longer carried")
	var racket: Thing = God.things.create("esquerda") as Thing
	var none: Variant = racket.is_()
	h.assert_true(none is Array and (none as Array).is_empty(), "a Thing that carries nothing gives an empty list, not null")
	h.assert_true(ball.is_(&"raio") == true, "with a name, it still answers yes or no")
	_forget()

# A Tag joins a group made in the match (D48, sw1:R18, "o comportamento do AutoTag tem q virar nativo do Tag"; a
# group, not a family, D55, sw1:R23): a name of its own, that no module writes, which `is_` answers by. A Tag has one host, so each member carries a copy, and
# every copy joins the same name: each member is the group, a Thing with no copy is not, and the content's chain of the
# Tag still holds. A Tag joins one group while it lives; taken off, its host leaves the group.
func test_every_copy_of_a_group_tag_is_the_group(h: TestHelper) -> void:
	_register([{ "id": "Tag.parentela" }])
	var ball: Thing = God.things.create("bola") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var other: Thing = God.things.create("direita") as Thing
	h.assert_true(God.things.type_of("casa_7") == null, "no module writes the name casa_7")
	var copies: Array[Tag] = []
	for member: Thing in [ball, racket]:
		var copy: Tag = God.things.create("parentela") as Tag
		h.assert_true(copy.join_group(&"casa_7") and member.add(copy), "a copy joins the group casa_7 and goes on a member")
		copies.append(copy)
	h.assert_true(ball.is_(&"casa_7") and racket.is_(&"casa_7"), "each member is casa_7")
	h.assert_true(not other.is_(&"casa_7"), "a Thing with no copy is not")
	h.assert_true(ball.is_(&"parentela") and not ball.is_(&"tag"), "the Tag's chain still holds, short of the native")
	h.assert_true(copies[0].is_(&"casa_7") and copies[0].group() == &"casa_7", "and the copy itself is its group")
	h.assert_true(not copies[0].join_group(&"casa_8") and copies[0].group() == &"casa_7",
		"a Tag joins one group while it lives")
	h.assert_true(copies[0].join_group(&"Casa_7"), "and joining the same again changes nothing")
	var next_door: Tag = God.things.create("parentela") as Tag
	next_door.join_group(&"casa_8")
	other.add(next_door)
	h.assert_true(other.is_(&"casa_8") and not other.is_(&"casa_7") and not ball.is_(&"casa_8"),
		"another group is another name")
	ball.remove(copies[0])
	h.assert_true(not ball.is_(&"casa_7") and racket.is_(&"casa_7"), "the copy taken off, the ball leaves, the racket stays")
	var bare := Tag.new()
	h.assert_true(bare.join_group(&"bando") and other.add(bare) and other.is_(&"bando"),
		"a Tag of no content joins one too")
	h.assert_true(not (God.things.create("parentela") as Tag).join_group(&""), "and an empty name is no group")
	_forget()

# A Tag's `has` plugs into the Thing that carries it, in the order written, after what the Thing has: added with
# `add`, or written in the Thing's `is`; the parts' host is that Thing, and `has_` counts them.
func test_a_tag_brings_its_mechanics_to_its_host(h: TestHelper) -> void:
	_register([{ "id": "Tag.selvagem", "has": ["Mechanic.voo", "Thing.bola"] },
		{ "id": "Thing.fera", "is": ["selvagem"], "has": ["Mechanic.jogador.maquina"] }])
	var racket: Thing = God.things.create("esquerda") as Thing
	h.assert_true(racket.add(God.things.create("selvagem") as Thing), "the racket takes the tag")
	h.assert_eq(_ids(racket.has_()), ["maquina", "skin", "voo", "bola"], "and has what the tag brought, in its order")
	var flight: Thing = racket.has_(&"voo")[0]
	h.assert_true(flight.host == racket and racket.mechanics.has(flight), "the flight's host is the racket: it plugs in")
	var beast: Thing = God.things.create("fera") as Thing
	h.assert_eq(_ids(beast.has_()), ["maquina", "voo", "bola"], "a Thing whose JSON writes the tag in its is has it too")
	h.assert_true(beast.is_(&"selvagem"), "and is it")
	_forget()

# Taking a Tag off takes off what it brought, and leaves what the Thing had of its own.
func test_taking_a_tag_off_takes_off_what_it_brought(h: TestHelper) -> void:
	_register([{ "id": "Tag.selvagem", "has": ["Mechanic.voo"], "mods": { "pace": "+5" } }])
	var racket: Thing = God.things.create("esquerda") as Thing
	var pace: int = int(racket.attr("pace"))
	var wild: Tag = God.things.create("selvagem") as Tag
	racket.add(wild)
	var flight: Thing = racket.has_(&"voo")[0]
	racket.remove(wild)
	h.assert_eq(_ids(racket.has_()), ["maquina", "skin"], "the flight it brought is gone, the racket's player and skin stay")
	h.assert_true(flight.host == null and not racket.mechanics.has(flight), "and the flight plugged out")
	h.assert_eq(int(racket.attr("pace")), pace, "its mods are gone too")
	h.assert_true(not racket.is_(&"selvagem") and wild.host == null, "and the racket is no longer wild")
	_forget()

# A Tag's `mods` and `blocks` count in the union of the Thing that carries it, as an Effect's do.
func test_a_tag_mods_count_in_the_union(h: TestHelper) -> void:
	_register([{ "id": "Tag.pesada", "mods": { "speed": "+3" }, "blocks": ["voo"] }])
	var ball: Thing = God.things.create("bola") as Thing
	var speed: int = int(ball.attr("speed"))
	var flight: Mechanic = ball.has_(&"voo")[0] as Mechanic
	h.assert_true(not flight.is_blocked(), "the flight hears, before")
	ball.add(God.things.create("pesada") as Thing)
	h.assert_eq(int(ball.attr("speed")), speed + 3, "the heavy tag's +3 counts on the ball")
	h.assert_true(flight.is_blocked() and ball.blocked("Mechanic.voo"), "and it blocks the flight")
	_forget()

# `reaches` says who may carry a Tag or an Effect: an `add` on a Thing it does not reach is refused, and the Thing is
# as it was; a JSON `is` on a Thing it does not reach stops the boot.
func test_a_tag_that_does_not_reach_is_refused(h: TestHelper) -> void:
	_register([{ "id": "Tag.lisa", "reaches": ["rapida"] }, { "id": "Thing.lenta", "is": ["lisa"] },
		{ "id": "Thing.ligeira", "is": ["Tag.rapida", "lisa"] }])
	var racket: Thing = God.things.create("esquerda") as Thing
	h.assert_true(not racket.add(God.things.create("embalo") as Thing), "the rush reaches only what is rapida: not a racket")
	h.assert_true(not racket.is_(&"embalo") and racket.effect() == null, "and the racket is as it was")
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_true(ball.add(God.things.create("embalo") as Thing) and ball.is_(&"embalo"), "the ball, rapida, takes it")
	var validator := HasValidator.new()
	h.assert_eq(validator.stops_of({ "id": "Thing.lenta", "is": ["lisa"] }, {}, God.things), [
		"Thing 'thing.lenta': 'lisa', in its is, does not reach it: it reaches only rapida",
	] as Array[String], "a Thing whose is writes a Tag that does not reach it stops the boot")
	h.assert_eq(validator.stops_of({ "id": "Thing.ligeira", "is": ["Tag.rapida", "lisa"] }, {}, God.things),
		[] as Array[String], "and one that is rapida before it does not")
	_forget()

# An Effect is a Tag with time: while it lasts the Thing is it, each turn of the match counts it down, and when it
# runs out it leaves, and the Thing is it no more.
func test_an_effect_is_a_tag_while_it_lasts(h: TestHelper) -> void:
	_register([{ "id": "Effect.chama", "turns": 2, "mods": { "speed": "+1" } }])
	var court: Match = God.things.create("quadra") as Match
	court.start(3)
	var ball: Thing = God.things.create("bola") as Thing
	court.put(ball)
	var fire: Effect = God.things.create("chama") as Effect
	h.assert_true(fire is Tag, "an Effect is a Tag")
	ball.add(fire)
	court.play_turn()
	h.assert_true(ball.is_(&"chama") and fire.left == 1, "after one turn the ball is still burning, one turn left")
	court.play_turn()
	h.assert_true(not ball.is_(&"chama") and fire.host == null, "after two it ran out: it left, and the ball is not burning")
	_forget()

# An Effect on a host counts for the Things inside it, at any depth, only when it is `around`; on its own host always.
func test_an_effect_of_a_host_counts_inside_only_around(h: TestHelper) -> void:
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	racket.add(ball)
	var speed: int = int(ball.attr("speed"))
	var near := Effect.new()
	near.data = { "mods": { "speed": "+1" } }
	racket.add(near)
	h.assert_eq(int(ball.attr("speed")), speed, "an effect on the racket, not around, does not reach the ball")
	h.assert_true(racket.effect() != null, "though the racket feels it")
	var aura := Effect.new()
	aura.data = { "around": true, "mods": { "speed": "+2" } }
	racket.add(aura)
	h.assert_eq(int(ball.attr("speed")), speed + 2, "one around does")

# What comes or goes in one tree is no news to another (D33): the union a Thing worked out stands, the same object,
# while Things and Tags come and go in a tree that is not its own; and it is worked out again when one comes to its own.
func test_an_add_in_one_tree_leaves_the_union_of_another_untouched(h: TestHelper) -> void:
	var here: Thing = God.things.create("esquerda") as Thing
	var there: Thing = God.things.create("esquerda") as Thing
	# Two effects: their union is an Effect made of both, a new one each time it is worked out.
	for n: int in 2:
		var slow := Effect.new()
		slow.data = { "stack": "add", "mods": { "speed": "-1" } }
		here.add(slow)
	var union: Tag = here.effect()
	h.assert_true(union != null and is_same(here.effect(), union), "the racket here feels its effects, and keeps their union")
	var ball: Thing = God.things.create("bola") as Thing
	there.add(ball)
	var aura := Effect.new()
	aura.data = { "around": true, "mods": { "speed": "+2" } }
	there.add(aura)
	there.remove(ball)
	h.assert_true(is_same(here.effect(), union), "a ball and an effect that come and go there leave the union here as it was")
	var more := Effect.new()
	more.data = { "stack": "add", "mods": { "speed": "-1" } }
	here.add(more)
	h.assert_true(not is_same(here.effect(), union), "an effect that comes here makes it anew")

# An effect around that comes to a host reaches what was already below it, at any depth, though each had read its
# fields before; and leaves them when it goes.
func test_an_effect_around_reaches_what_is_below_after_it_comes(h: TestHelper) -> void:
	var court: Thing = God.things.create("esquerda") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	court.add(racket)
	racket.add(ball)
	var speed: int = int(ball.attr("speed"))
	var aura := Effect.new()
	aura.data = { "around": true, "mods": { "speed": "+2" } }
	court.add(aura)
	h.assert_eq(int(ball.attr("speed")), speed + 2, "the ball, two hosts below, feels the aura that came after it read its speed")
	court.remove(aura)
	h.assert_eq(int(ball.attr("speed")), speed, "and reads as before once the aura goes")

# A Thing that changes host reads the effects of the new one, and what is inside it too: the ball moved with its
# flight, and the flight finds the universe its ball's new host is in.
func test_a_thing_moved_reads_the_effects_of_its_new_host(h: TestHelper) -> void:
	var plain: Thing = God.things.create("esquerda") as Thing
	var charged: Thing = God.things.create("esquerda") as Thing
	var aura := Effect.new()
	aura.data = { "around": true, "mods": { "speed": "+2" } }
	charged.add(aura)
	var ball: Thing = God.things.create("bola") as Thing
	var flight: Mechanic = ball.has_(&"voo")[0] as Mechanic
	plain.add(ball)
	var speed: int = int(ball.attr("speed"))
	h.assert_true(flight.universe() == null, "in a racket on no universe, the flight plays on none")
	charged.add(ball)
	h.assert_eq(int(ball.attr("speed")), speed + 2, "moved to the charged racket, the ball feels its aura")
	var match_: Universe = Universe.new()
	match_.put(charged)
	h.assert_true(flight.universe() == match_, "the racket put on a universe, the flight inside its ball plays on it")
	plain.add(ball)
	h.assert_eq(int(ball.attr("speed")), speed, "moved back, the ball reads as before")
	h.assert_true(flight.universe() == null, "and its flight plays on none again")

# Each Thing counts what came into it or left it, and into or out of anything inside it (D33): a Tag that comes to a
# ball counts in the ball, in its racket and in the court above, one each; and one more each when it goes. What a
# field holds is not counted.
func test_what_comes_or_goes_counts_in_the_thing_and_in_each_host_above(h: TestHelper) -> void:
	var court: Thing = God.things.create("esquerda") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	court.add(racket)
	racket.add(ball)
	var before: Array[int] = [court.changes, racket.changes, ball.changes]
	var slow := Effect.new()
	slow.data = { "mods": { "speed": "-1" } }
	ball.add(slow)
	h.assert_eq([court.changes, racket.changes, ball.changes] as Array[int], [before[0] + 1, before[1] + 1, before[2] + 1] as Array[int],
		"an effect that comes to the ball counts one in the ball, in its racket and in the court")
	ball.remove(slow)
	h.assert_eq([court.changes, racket.changes, ball.changes] as Array[int], [before[0] + 2, before[1] + 2, before[2] + 2] as Array[int],
		"and one more in each when it goes")
	ball.data["speed"] = 9
	h.assert_eq(ball.changes, before[2] + 2, "a field written counts nothing: it counts who came and went")
	racket.remove(ball)
	h.assert_eq([court.changes, racket.changes, ball.changes] as Array[int], [before[0] + 3, before[1] + 3, before[2] + 2] as Array[int],
		"a Thing that leaves counts in who lost it and above, not in itself")

# A change counts up its own chain only: a sibling, and a Thing of another tree, count nothing.
func test_a_change_counts_in_no_sibling_and_in_no_other_tree(h: TestHelper) -> void:
	var court: Thing = God.things.create("esquerda") as Thing
	var left: Thing = God.things.create("esquerda") as Thing
	var right: Thing = God.things.create("esquerda") as Thing
	var other: Thing = God.things.create("esquerda") as Thing
	court.add(left)
	court.add(right)
	var was_court: int = court.changes
	var was_right: int = right.changes
	var was_other: int = other.changes
	left.add(God.things.create("bola") as Thing)
	h.assert_eq(court.changes, was_court + 1, "a ball that comes to the left racket counts in the court above it")
	h.assert_eq(right.changes, was_right, "not in the racket beside it")
	h.assert_eq(other.changes, was_other, "and not in a racket of another tree")

# A Thing that changes host counts in both chains: in the one it left and in the one it came to.
func test_a_thing_moved_counts_in_the_host_it_left_and_in_the_one_it_came_to(h: TestHelper) -> void:
	var from: Thing = God.things.create("esquerda") as Thing
	var to: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	from.add(ball)
	var was_from: int = from.changes
	var was_to: int = to.changes
	to.add(ball)
	h.assert_eq(from.changes, was_from + 1, "the racket the ball left counts one")
	h.assert_eq(to.changes, was_to + 1, "and the racket it came to counts one")

# A Tag stays in `is`: a Tag written in `has` stops the boot and says where to write it; and a Thing in `is` that is
# no Tag stops it too.
func test_a_tag_in_has_stops_the_boot(h: TestHelper) -> void:
	var validator := HasValidator.new()
	var by_name: Dictionary = Validator.things_by_name(Drive.list_all_content())
	h.assert_eq(validator.stops_of({ "id": "Thing.caixa", "has": ["bola", "Tag.rapida", "Effect.embalo"] }, by_name, God.things), [
		"Thing 'thing.caixa': 'tag.rapida', in its has, is a Tag: write it in 'is'",
		"Thing 'thing.caixa': 'effect.embalo', in its has, is a Tag: write it in 'is'",
	] as Array[String], "the tag and the effect in has are said, the ball is not")
	h.assert_eq(validator.stops_of({ "id": "Thing.caixa", "is": ["Mechanic.voo", "Tag.nada"] }, by_name, God.things), [
		"Thing 'thing.caixa': 'mechanic.voo', in its is, is no Tag: write it in 'has'",
		"Thing 'thing.caixa': 'tag.nada', in its is, is no Thing",
	] as Array[String], "a mechanic in is, and a name that is no Thing, are said")
	h.assert_eq(validator.stops(God.things), [] as Array[String], "the rally stops nothing")

# Only an Effect has time and an aura: a Tag that writes `turns`, `stack` or `around` stops the boot, and so does an
# Effect that writes `lends`, the name of before of its `has`.
func test_what_only_an_effect_writes_stops_the_boot_elsewhere(h: TestHelper) -> void:
	var validator := HasValidator.new()
	h.assert_eq(validator.stops_of({ "id": "Tag.rapida", "turns": 2, "around": true }, {}, God.things), [
		"Thing 'tag.rapida': a Tag writes 'turns', which only an Effect has, a Tag with time (D31)",
		"Thing 'tag.rapida': a Tag writes 'around', which only an Effect has, a Tag with time (D31)",
	] as Array[String], "a Tag with time is said")
	h.assert_eq(validator.stops_of({ "id": "Effect.embalo", "lends": ["Mechanic.voo"] }, {}, God.things), [
		"Thing 'effect.embalo': an Effect writes 'lends': what it brings is its 'has' (D31): write 'has'",
	] as Array[String], "an Effect that lends is told to write has")

# `is_a` is gone, with no alias: `is_` asks.
func test_is_a_is_gone(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_true(not ball.has_method("is_a") and ball.has_method("is_"), "a Thing answers is_, and no is_a")
	var e := Event.new()
	h.assert_true(not e.has_method("is_a"), "nor does an event")

func _ids(things: Array) -> Array:
	var out: Array = []
	for one: Thing in things:
		out.append(one.thing_id)
	return out

func _register(specs: Array) -> void:
	for spec: Dictionary in specs:
		God.things.register_type(spec)

func _forget() -> void:
	God.things.catalog().clear_runtime_types()

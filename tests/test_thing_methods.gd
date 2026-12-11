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
		"test_a_tag_brings_its_mechanics_to_its_host",
		"test_taking_a_tag_off_takes_off_what_it_brought",
		"test_a_tag_mods_count_in_the_union",
		"test_a_tag_that_does_not_reach_is_refused",
		"test_an_effect_is_a_tag_while_it_lasts",
		"test_an_effect_of_a_host_counts_inside_only_around",
		"test_a_tag_in_has_stops_the_boot",
		"test_what_only_an_effect_writes_stops_the_boot_elsewhere",
		"test_is_a_is_gone",
	]

# The ball's JSON writes `"is": ["Tag.rapida"], "has": ["Mechanic.voo"]`: it has its flight, and what `add` puts in
# after it; its tag is what it is, not what it has.
func test_has_lists_what_a_thing_holds(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(_ids(ball.has_()), ["voo"], "the ball has its flight, as its JSON writes it, and not its tag")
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
	h.assert_eq(ball.has_().size(), 1, "emptying the list empties nothing of the ball")
	var also: Array[Thing] = ball.has_()
	also.append(God.things.create("esquerda") as Thing)
	h.assert_eq(_ids(ball.has_()), ["voo"], "and a Thing put in the list is not in the ball")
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
	h.assert_eq(_ids(racket.has_()), ["maquina", "bola"], "the racket has its player and the ball, and no more")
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

# A Tag's `has` plugs into the Thing that carries it, in the order written, after what the Thing has: added with
# `add`, or written in the Thing's `is`; the parts' host is that Thing, and `has_` counts them.
func test_a_tag_brings_its_mechanics_to_its_host(h: TestHelper) -> void:
	_register([{ "id": "Tag.selvagem", "has": ["Mechanic.voo", "Thing.bola"] },
		{ "id": "Thing.fera", "is": ["selvagem"], "has": ["Mechanic.jogador.maquina"] }])
	var racket: Thing = God.things.create("esquerda") as Thing
	h.assert_true(racket.add(God.things.create("selvagem") as Thing), "the racket takes the tag")
	h.assert_eq(_ids(racket.has_()), ["maquina", "voo", "bola"], "and has what the tag brought, in its order")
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
	h.assert_eq(_ids(racket.has_()), ["maquina"], "the flight it brought is gone, the racket's player stays")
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

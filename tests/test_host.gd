# Tests for the host (D9a, sw1:R2): any Thing goes inside any Thing, `host.add(thing)`, and from then on
# `thing.host` is its host and `host.inside` holds it; one relation in the place of `big_thing` and `above`. A
# mechanic inside a Thing plugs into it; an effect on a host reaches every Thing inside it, at any depth; the host
# owns what is inside it, and a Thing points to its host weakly. In the JSON, what goes inside a Thing is one
# list, `"inside": [...]` (D9c), a mechanic or any Thing, with the fields the Thing gives each. A tag is a Thing
# inside another (D9d): `is_a` asks, and an effect reaches only what is one of its `reaches`.
#
# They run on the rally's Things, which the runner activates, and on a mod of the user's that the test writes.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT: String = "user://test_host"
const MOD: String = "rally_caixa"

func tests() -> Array:
	return [
		"test_any_thing_goes_inside_any_thing",
		"test_a_thing_that_goes_in_leaves_the_host_it_was_in",
		"test_a_thing_never_goes_inside_itself_nor_inside_what_it_holds",
		"test_a_mechanic_inside_a_thing_plugs_into_it_and_out_when_it_leaves",
		"test_an_effect_on_a_host_reaches_what_is_inside_at_any_depth",
		"test_an_effect_is_no_effect_on_itself",
		"test_the_host_owns_what_is_inside_and_is_pointed_to_weakly",
		"test_the_table_puts_a_thing_inside_it_or_inside_another",
		"test_inside_puts_any_thing_inside_a_thing_when_it_is_made",
		"test_a_tag_is_a_thing_inside_and_is_a_asks_for_it",
		"test_an_effect_reaches_only_what_has_its_tag",
		"test_a_mechanic_finds_its_new_table_once_its_thing_moves",
		"test_the_kept_lineage_follows_a_new_id",
		"test_an_event_or_a_table_inside_a_thing_is_a_warning",
	]

func test_any_thing_goes_inside_any_thing(h: TestHelper) -> void:
	var court: Thing = God.things.create("quadra") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_true(court.add(racket) and racket.add(ball), "a racket in the court, a ball in the racket")
	h.assert_true(ball.host == racket and racket.host == court, "each knows its host")
	h.assert_true(court.inside.has(racket) and racket.inside.has(ball), "and each host holds what is inside it")
	h.assert_true(not court.inside.has(ball), "a host holds only what is directly inside it")

func test_a_thing_that_goes_in_leaves_the_host_it_was_in(h: TestHelper) -> void:
	var left: Thing = God.things.create("esquerda") as Thing
	var right: Thing = God.things.create("direita") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	left.add(ball)
	right.add(ball)
	h.assert_true(ball.host == right and not left.inside.has(ball), "the ball moved: it is in one host only")
	right.remove(ball)
	h.assert_true(ball.host == null and not right.inside.has(ball), "taken out, it is inside nothing")

func test_a_thing_never_goes_inside_itself_nor_inside_what_it_holds(h: TestHelper) -> void:
	var court: Thing = God.things.create("quadra") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	court.add(racket)
	h.assert_true(not court.add(court), "not inside itself")
	h.assert_true(not racket.add(court), "nor inside a Thing inside it")
	h.assert_true(court.host == null and racket.host == court, "and nothing moved")

func test_a_mechanic_inside_a_thing_plugs_into_it_and_out_when_it_leaves(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var voo: Mechanic = ball.mechanics[0]
	h.assert_true(voo.host == ball and ball.inside.has(voo), "the content's mechanic is inside the ball, and plugged in")
	var other: Mechanic = God.things.create("maquina") as Mechanic
	h.assert_true(ball.add(other), "a mechanic goes in as any Thing")
	h.assert_true(ball.mechanics.has(other) and other.host == ball, "and plugs in: it is among the ball's mechanics")
	ball.remove(other)
	h.assert_true(not ball.mechanics.has(other) and other.host == null, "taken out, it plugs out")

func test_an_effect_on_a_host_reaches_what_is_inside_at_any_depth(h: TestHelper) -> void:
	var court: Thing = God.things.create("quadra") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	court.add(racket)
	racket.add(ball)
	var speed: int = int(ball.attr("speed"))
	court.add(God.things.create("effect.embalo") as Thing)
	h.assert_eq(int(ball.attr("speed")), speed + 1, "the rush on the court reaches the ball two hosts down")
	racket.remove(ball)
	h.assert_eq(int(ball.attr("speed")), speed, "and the ball out of the court is out of its reach")

func test_an_effect_is_no_effect_on_itself(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var rush: Effect = God.things.create("effect.embalo") as Effect
	ball.add(rush)
	h.assert_true(rush.effect() == null, "a mechanic does not climb to its host: the rush is no effect on itself")
	h.assert_true(ball.effect() != null, "while the ball feels it")

func test_the_host_owns_what_is_inside_and_is_pointed_to_weakly(h: TestHelper) -> void:
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	racket.add(ball)
	var ball_ref: WeakRef = weakref(ball)
	ball = null
	h.assert_true(ball_ref.get_ref() != null, "the racket keeps the ball alive")
	var kept: Thing = ball_ref.get_ref() as Thing
	var racket_ref: WeakRef = weakref(racket)
	racket = null
	h.assert_true(racket_ref.get_ref() == null, "the ball keeps no hold on its host")
	h.assert_true(kept.host == null, "and its host is gone")

func test_the_table_puts_a_thing_inside_it_or_inside_another(h: TestHelper) -> void:
	var court: Match = God.things.create("quadra") as Match
	court.start(1)
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	court.put(racket)
	court.put(ball, racket)
	h.assert_true(racket.host == court and ball.host == racket, "put on the match, or inside a Thing on it")
	h.assert_true(court.dice != null and court.dice.host == court, "the dice are inside the match too")
	h.assert_true(ball.top() == court and racket.top() == court, "and the match is the root of both")

# `inside` names what goes in, a Thing or a mechanic, and gives each its fields; an heir inherits it, and takes one
# out with `{"-": [...]}`.
func test_inside_puts_any_thing_inside_a_thing_when_it_is_made(h: TestHelper) -> void:
	_wipe(ROOT)
	var folder: String = ROOT + "/user/" + MOD
	_write(folder + "/module.json", JSON.stringify({ "id": MOD, "requires": ["rally"] }))
	_write(folder + "/content/things/caixa.json", JSON.stringify([
		{ "id": "Thing.caixa", "inside": { "bola": { "speed": 9 }, "effect.embalo": {} } },
		{ "id": "Thing.caixa.vazia", "inside": { "-": ["bola"] } },
	]))
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	var user_root: String = modules.user_root
	modules.user_root = ROOT + "/user"
	modules.scan_user()
	var loaded: bool = Drive.set_module(MOD)
	h.assert_true(loaded, "the mod activates, on top of the rally")
	if loaded:
		h.assert_eq(Drive.def_errors(), [] as Array[String], "its Things are placed")
		var box: Thing = God.things.create("caixa") as Thing
		var ball: Thing = null
		for one: Thing in box.inside:
			if one.thing_id == "bola":
				ball = one
		h.assert_true(ball != null and ball.host == box, "the ball, a Thing that is no mechanic, is inside the box")
		h.assert_true(box.mechanics.size() == 1 and box.mechanics[0] is Effect, "and the rush, a mechanic, plugs into it")
		h.assert_true(ball != null and ball.mechanics.size() == 1, "the ball holds its own flight, as its JSON says")
		h.assert_eq(int(ball.attr("speed")) if ball != null else 0, 10, "it takes the box's 9 for speed, and the rush adds 1")
		var empty: Thing = God.things.create("vazia") as Thing
		h.assert_eq(empty.inside.size(), 1, "an heir inherits what is inside, and takes the ball out")
	modules.user_root = user_root
	modules.scan_user()
	h.assert_true(Drive.set_module("rally"), "the rally is back")
	_wipe(ROOT)

func test_a_tag_is_a_thing_inside_and_is_a_asks_for_it(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var tag: Thing = null
	for one: Thing in ball.inside:
		if one is Tag:
			tag = one
	h.assert_true(tag != null and tag.thing_id == "rapida", "the ball's JSON puts the tag rapida inside it")
	h.assert_true(ball.is_a(&"rapida") and not racket.is_a(&"rapida"), "the ball is rapida, the racket is not")
	h.assert_true(ball.is_a(&"bola") and ball.is_a(&"thing") and racket.is_a(&"raquete"), "and each is its chain too")
	h.assert_true(not ball.mechanics.has(tag), "a tag is no mechanic: it plugs into nothing")
	ball.remove(tag)
	h.assert_true(not ball.is_a(&"rapida"), "taken out, the ball is no longer rapida")
	racket.add(tag)
	h.assert_true(racket.is_a(&"rapida"), "and the racket that takes it in is")

func test_an_effect_reaches_only_what_has_its_tag(h: TestHelper) -> void:
	var court: Thing = God.things.create("quadra") as Thing
	var racket: Thing = God.things.create("esquerda") as Thing
	var ball: Thing = God.things.create("bola") as Thing
	court.add(racket)
	court.add(ball)
	court.add(God.things.create("effect.embalo") as Thing)
	h.assert_true(ball.effect() != null, "the rush on the court reaches the ball, which is rapida")
	h.assert_true(racket.effect() == null and court.effect() == null, "and not the racket nor the court, which are not")
	racket.add(God.things.create("tag.rapida") as Thing)
	h.assert_true(racket.effect() != null, "a racket made rapida is reached at once")

# The match a mechanic plays on is kept until a Thing goes in or out of another (D16): a move finds the new one.
func test_a_mechanic_finds_its_new_table_once_its_thing_moves(h: TestHelper) -> void:
	var one: Match = God.things.create("quadra") as Match
	var other: Match = God.things.create("quadra") as Match
	var ball: Thing = God.things.create("bola") as Thing
	var voo: Mechanic = ball.mechanics[0]
	h.assert_true(voo.universe() == null, "on no match, it plays on none")
	one.put(ball)
	h.assert_true(voo.universe() == one, "put on one match, it plays on it")
	other.put(ball)
	h.assert_true(voo.universe() == other, "moved to the other, it plays on the other")
	other.remove(ball)
	h.assert_true(voo.universe() == null, "and taken out, on none again")

# The lineage an instance keeps is the one of the id it has now (D16).
func test_the_kept_lineage_follows_a_new_id(h: TestHelper) -> void:
	var e: Event = Event.new()
	e.thing_id = "saque"
	e.ancestor = "event"
	h.assert_true(e.is_a("event.saque"), "an event is what its id says")
	e.thing_id = "ponto"
	h.assert_true(e.is_a("event.ponto") and not e.is_a("event.saque"), "and, given a new id, what the new one says")

# What makes no sense inside a Thing, a heir of `event` or of `universe`, a Match too (D11a), is a warning at the
# boot (D17). The box is
# checked among the rally's Things, and never activated: a warning of the boot would make the run red.
func test_an_event_or_a_table_inside_a_thing_is_a_warning(h: TestHelper) -> void:
	var validator := InsideValidator.new()
	h.assert_eq(validator.validate(God.things), [] as Array[String], "the rally puts nothing odd inside")
	var by_name: Dictionary = Validator.things_by_name(Drive.list_all_content())
	var box: Dictionary = { "id": "Thing.caixa", "inside": ["bola", "event.ponto", "quadra", "universe", "thing.dice.rally"] }
	h.assert_eq(validator.issues_of(box, by_name, God.things), [
		"Thing 'thing.caixa': 'event.ponto', inside it, is a heir of 'event': an event happens and is gone",
		"Thing 'thing.caixa': 'quadra', inside it, is a heir of 'universe': a universe holds a game and sits inside nothing",
		"Thing 'thing.caixa': 'universe', inside it, is a heir of 'universe': a universe holds a game and sits inside nothing",
	] as Array[String], "an event, a match and a universe inside the box are said; the ball and the dice are not")

func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)

func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for file: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(file))
	for dir: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(dir))
	DirAccess.remove_absolute(path)

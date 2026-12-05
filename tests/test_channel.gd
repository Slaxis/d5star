# Tests for the channel (D5, D6, D7). A channel is asked for by its name and born the first time; an ear hears an
# id and its heirs by priority, and one that holds stops the ones after it; a closed channel hears nothing; the
# telemetry sees every event of every channel. God names each Thing it makes, `bola#3`, and its name is its channel,
# which dies with it. A Thing is sent to on its own channel and sends in the space of its group, or in the air;
# there is no Bus and no Air any more.
#
# They run on the rally, which the runner activates: its events, `event.tick` and the family `event.saque`, and its
# Things, the ball and the paddles.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

func tests() -> Array:
	return [
		"test_a_channel_is_asked_by_its_name_and_born_once",
		"test_an_ear_hears_an_id_and_its_heirs_by_weight",
		"test_one_listener_hears_an_event_once_with_two_ears",
		"test_a_weight_may_weigh_each_event",
		"test_an_ear_that_holds_stops_the_ones_after_it",
		"test_a_closed_channel_hears_nothing_and_leaves_the_catalog",
		"test_the_telemetry_sees_every_event_of_every_channel",
		"test_the_telemetry_sees_a_held_event_too",
		"test_god_names_each_thing_it_makes_by_its_name_and_count",
		"test_the_channel_of_a_thing_dies_with_it",
		"test_a_thought_goes_on_the_things_own_channel",
		"test_an_event_says_the_channel_it_came_by",
		"test_a_fact_happens_in_the_space_of_the_group_or_in_the_air",
		"test_the_space_of_a_table_dies_with_the_table",
		"test_there_is_no_bus_and_no_air",
		"test_closing_every_channel_drops_the_ears_and_the_telemetry",
		"test_a_thing_an_ear_holds_ends_with_the_game",
	]

func test_a_channel_is_asked_by_its_name_and_born_once(h: TestHelper) -> void:
	h.assert_true(not Channel.has(&"test.born"), "no one asked for it yet")
	h.assert_true(Channel.find(&"test.born") == null, "and a look makes none")
	var first: Channel = Channel.of(&"test.born")
	h.assert_true(Channel.has(&"test.born"), "asking makes it")
	h.assert_true(Channel.of(&"test.born") == first, "and asking again gives the same")
	h.assert_eq(first.name, &"test.born", "it knows its name")
	Channel.close(&"test.born")

func test_an_ear_hears_an_id_and_its_heirs_by_weight(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.ears")
	var heard: Array[String] = []
	on.subscribe(&"event.saque", func(_e: Event) -> void: heard.append("saque, 1"), 1)
	on.subscribe(&"saque.alto", func(_e: Event) -> void: heard.append("alto, 5"), 5)
	on.subscribe(Channel.ANY, func(_e: Event) -> void: heard.append("any, 3"), 3)
	on.subscribe(&"event.tick", func(_e: Event) -> void: heard.append("tick"))
	on.dispatch(Event.make("saque.alto"))
	h.assert_eq(heard, ["alto, 5", "any, 3", "saque, 1"] as Array[String],
		"an ear of the family hears its heir, the heaviest first, and the ear of another id does not")
	Channel.close(&"test.ears")

# One callable hears an event once, even when two of its ears match it (D18): a family and its heir.
func test_one_listener_hears_an_event_once_with_two_ears(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.once")
	var heard: Array[String] = [] 
	var ear: Callable = func(e: Event) -> void: heard.append(e.thing_id)
	on.subscribe(&"event.saque", ear)
	on.subscribe(&"saque.alto", ear)
	on.dispatch(Event.make("event.saque.alto"))
	h.assert_eq(heard, ["alto"] as Array[String], "it hears the serve once")
	Channel.close(&"test.once")

# A weight may be asked of each event (D18): the same two ears, in another order for another event.
func test_a_weight_may_weigh_each_event(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.weigh")
	var heard: Array[String] = []
	on.subscribe(&"event.saque", func(_e: Event) -> void: heard.append("fixed"), 2)
	on.subscribe(&"event.saque", func(_e: Event) -> void: heard.append("weighs"), 0,
		func(e: Event) -> int: return 5 if e.thing_id == "alto" else 0)
	on.dispatch(Event.make("event.saque.alto"))
	on.dispatch(Event.make("event.saque.baixo"))
	h.assert_eq(heard, ["weighs", "fixed", "fixed", "weighs"] as Array[String],
		"the high serve weighs 5 to it, the low one 0")
	Channel.close(&"test.weigh")

func test_an_ear_that_holds_stops_the_ones_after_it(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.hold")
	var heard: Array[String] = []
	on.subscribe(&"event.tick", func(e: Event) -> void:
		heard.append("first")
		e.hold(), 2)
	on.subscribe(&"event.tick", func(_e: Event) -> void: heard.append("second"), 1)
	var fact: Event = Event.make("event.tick")
	on.dispatch(fact)
	h.assert_eq(heard, ["first"] as Array[String], "the second never hears a held event")
	h.assert_true(fact.held, "and the event says it was held")
	Channel.close(&"test.hold")

func test_a_closed_channel_hears_nothing_and_leaves_the_catalog(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.closed")
	var heard: Array[int] = [0]
	on.subscribe(Channel.ANY, func(_e: Event) -> void: heard[0] += 1)
	Channel.close(&"test.closed")
	on.dispatch(Event.make("event.tick"))
	Channel.send(&"test.closed", Event.make("event.tick"))
	h.assert_eq(heard[0], 0, "its ears hear nothing more")
	h.assert_true(on.closed and not Channel.has(&"test.closed"), "it is closed and out of the catalog")
	h.assert_true(Channel.of(&"test.closed") != on, "asking again makes a new one")
	Channel.close(&"test.closed")

func test_the_telemetry_sees_every_event_of_every_channel(h: TestHelper) -> void:
	var seen: Array[String] = []
	var tap: Callable = func(e: Event, channel: StringName) -> void: seen.append("%s on %s" % [e.thing_id, channel])
	Channel.tap(tap)
	Channel.of(&"test.a").dispatch(Event.make("event.tick"))
	Channel.new().dispatch(Event.make("event.posicao"))
	Channel.send(&"test.nobody", Event.make("event.chegada"))
	Channel.untap(tap)
	Channel.of(&"test.a").dispatch(Event.make("event.tick"))
	h.assert_eq(seen, ["tick on test.a", "posicao on ", "chegada on test.nobody"] as Array[String],
		"a named channel, one with no name and one no one opened; and nothing after untap")
	h.assert_true(not Channel.has(&"test.nobody"), "seeing a send opens no channel")
	Channel.close(&"test.a")

func test_the_telemetry_sees_a_held_event_too(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.held")
	on.subscribe(Channel.ANY, func(e: Event) -> void: e.hold())
	var seen: Array[int] = [0]
	var tap: Callable = func(_e: Event, _channel: StringName) -> void: seen[0] += 1
	Channel.tap(tap)
	on.dispatch(Event.make("event.tick"))
	Channel.untap(tap)
	h.assert_eq(seen[0], 1, "the telemetry sees it before the ear that holds it")
	Channel.close(&"test.held")

func test_god_names_each_thing_it_makes_by_its_name_and_count(h: TestHelper) -> void:
	var one: Thing = God.things.create("thing.bola") as Thing
	var two: Thing = God.things.create("thing.bola") as Thing
	var a: PackedStringArray = String(one.proper_name).split("#")
	var b: PackedStringArray = String(two.proper_name).split("#")
	h.assert_eq(a[0], "bola", "the name of the Thing, then its count")
	h.assert_eq(int(b[1]), int(a[1]) + 1, "the next ball is the next count")
	var voo: Mechanic = one.mechanics[0]
	h.assert_true(String(voo.proper_name).begins_with("voo#"), "its mechanic is named too: %s" % voo.proper_name)
	h.assert_true(one.clone().proper_name != one.proper_name, "a clone is another Thing, with a name of its own")

func test_the_channel_of_a_thing_dies_with_it(h: TestHelper) -> void:
	var ball: Thing = God.things.create("thing.bola") as Thing
	var named: StringName = ball.proper_name
	h.assert_true(Channel.has(named), "its mechanic plugged in, so its channel is open: %s" % named)
	ball = null
	h.assert_true(not Channel.has(named), "and the channel closes when the Thing dies")

func test_a_thought_goes_on_the_things_own_channel(h: TestHelper) -> void:
	var ball: Thing = God.things.create("thing.bola") as Thing
	var heard: Array[String] = []
	Channel.of(ball.proper_name).subscribe(&"event.posicao", func(e: Event) -> void: heard.append(e.thing_id))
	var seen: Array[StringName] = []
	var tap: Callable = func(_e: Event, channel: StringName) -> void: seen.append(channel)
	Channel.tap(tap)
	ball.send_to(ball, "event.posicao")
	Channel.untap(tap)
	h.assert_eq(heard, ["posicao"] as Array[String], "an ear on its channel hears what is sent to it")
	h.assert_eq(seen, [ball.proper_name] as Array[StringName], "and the telemetry sees it on its channel")

# The one hook reads where an event came from (D10a): the Thing's own channel, the space, a public channel.
func test_an_event_says_the_channel_it_came_by(h: TestHelper) -> void:
	var court: Match = God.things.create("universe.match.quadra") as Match
	court.start(1)
	var ball: Thing = God.things.create("thing.bola") as Thing
	court.put(ball)
	var thought: Event = ball.send_to(ball, "event.posicao")
	h.assert_eq(thought.channel, ball.proper_name, "a thought comes on the Thing's own channel")
	var fact: Event = ball.send("event.chegada")
	h.assert_eq(fact.channel, court.space, "a fact of the space comes on the space")
	var radio: Event = Event.make("event.tick")
	Channel.of(&"test.radio").dispatch(radio)
	h.assert_eq(radio.channel, &"test.radio", "and one sent on a public channel, on it")
	Channel.close(&"test.radio")

func test_a_fact_happens_in_the_space_of_the_group_or_in_the_air(h: TestHelper) -> void:
	var court: Match = God.things.create("universe.match.quadra") as Match
	court.start(1)
	var ball: Thing = God.things.create("thing.bola") as Thing
	var alone: Thing = God.things.create("thing.bola") as Thing
	court.put(ball)
	var seen: Array[StringName] = []
	var tap: Callable = func(_e: Event, channel: StringName) -> void: seen.append(channel)
	Channel.tap(tap)
	ball.send("event.chegada")
	alone.send("event.chegada")
	Channel.untap(tap)
	h.assert_eq(court.space, StringName(String(court.proper_name) + "/space"), "the match opens a space by its name")
	h.assert_eq(seen, [court.space, Channel.AIR] as Array[StringName],
		"a Thing on the match sends in its space, and a Thing in no group in the air")

func test_the_space_of_a_table_dies_with_the_table(h: TestHelper) -> void:
	var court: Match = God.things.create("universe.match.quadra") as Match
	court.start(1)
	var space: StringName = court.space
	h.assert_true(Channel.has(space), "the match's mechanic watches in its space, so it is open")
	court = null
	h.assert_true(not Channel.has(space), "and it closes when the match dies")

func test_there_is_no_bus_and_no_air(h: TestHelper) -> void:
	var classes: Array[String] = []
	for one: Dictionary in ProjectSettings.get_global_class_list():
		classes.append(String(one["class"]))
	h.assert_true(classes.has("Channel") and not classes.has("Bus"), "the class is Channel, and Bus is gone")
	var root: Window = (Engine.get_main_loop() as SceneTree).root
	h.assert_true(not root.has_node("Air"), "and no autoload Air")

# What the library does when the game ends (D24): every channel closes and the telemetry is dropped.
func test_closing_every_channel_drops_the_ears_and_the_telemetry(h: TestHelper) -> void:
	var heard: Array[String] = []
	var seen: Array[String] = []
	Channel.of(&"test.all.a").subscribe(&"event.tick", func(_e: Event) -> void: heard.append("a"))
	Channel.of(&"test.all.b").subscribe(Channel.ANY, func(_e: Event) -> void: heard.append("b"))
	Channel.tap(func(e: Event, _channel: StringName) -> void: seen.append(e.thing_id))
	var kept: WeakRef = _held_by_its_own_ear(heard)
	h.assert_true(kept.get_ref() != null, "an ear that uses a Thing, on its own channel, keeps it alive")
	var its_name: StringName = (kept.get_ref() as Thing).proper_name
	Channel.close_all()
	h.assert_eq(Channel.names(), [] as Array[StringName], "no channel is left in the catalog")
	h.assert_true(kept.get_ref() == null, "and the Thing an ear held is gone, its channel closed twice with no harm")
	Channel.send(&"test.all.a", Event.make("event.tick"))
	Channel.send(&"test.all.b", Event.make("event.tick"))
	Channel.send(its_name, Event.make("event.tick"))
	h.assert_eq(heard, [] as Array[String], "nobody hears after it")
	h.assert_eq(seen, [] as Array[String], "the telemetry neither")
	h.assert_true(not Channel.of(&"test.all.a").closed, "and asking for a name again makes a new channel")
	Channel.close(&"test.all.a")

# A Thing only an ear of its own channel holds: made here, so that nothing of the test keeps it.
func _held_by_its_own_ear(heard: Array[String]) -> WeakRef:
	var held: Thing = God.things.create("bola")
	held.own_channel().subscribe(&"event.tick", func(_e: Event) -> void: heard.append(held.thing_id))
	return weakref(held)

# The proof is the end of this very process: the ears below are left on purpose, each holding a Thing with its own
# channel open, as a screen of a game does. `God` closes every channel as the tree goes (D24), so they die there;
# were they left for Godot to take down with the classes, each would end in "Nonexistent function 'close' in base
# 'GDScript'" and the process in a crash, exit 139, which the host reads as red.
func test_a_thing_an_ear_holds_ends_with_the_game(h: TestHelper) -> void:
	var kept: Array[WeakRef] = []
	for at: int in 20:
		var held: Thing = God.things.create("bola")
		held.own_channel()
		Channel.of(&"test.kept").subscribe(&"event.tick", func(_e: Event) -> void: held.attribute("x"))
		var own: Thing = God.things.create("bola")
		own.own_channel().subscribe(&"event.tick", func(_e: Event) -> void: own.attribute("x"))
		kept.append(weakref(held))
		kept.append(weakref(own))
	var alive: int = 0
	for one: WeakRef in kept:
		alive += 1 if one.get_ref() != null else 0
	h.assert_eq(alive, 40, "each ear keeps its Thing alive, until the game ends")
	h.assert_true(God.has_method("_exit_tree"), "and God closes every channel as it leaves the tree")

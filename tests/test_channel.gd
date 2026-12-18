# Tests for the channel (D5, D6, D7). A channel is asked for by its name and born the first time; an ear hears an
# id and its heirs by priority, and one that holds stops the ones after it; a closed channel hears nothing; the
# telemetry sees every event of every channel. God names each Thing it makes, `bola#3`. No Thing uses a channel
# (D27): a fact that went down from a root is told, when its walk ends, on the root's channel, where a screen hears a
# universe, and the universe's channel dies with it; there is no Bus and no Air any more.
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
		"test_a_fact_is_told_on_the_channel_of_its_root",
		"test_the_channel_of_a_universe_dies_with_it",
		"test_there_is_no_bus_and_no_air",
		"test_closing_every_channel_drops_the_ears_and_the_telemetry",
		"test_a_thing_an_ear_holds_ends_with_the_game",
		"test_an_event_sent_in_a_thread_is_heard_on_the_main_thread",
		"test_events_of_a_thread_are_heard_in_the_order_sent",
		"test_an_event_sent_on_the_main_thread_is_heard_at_once",
		"test_a_channel_closed_on_a_thread_closes_at_the_flush",
		"test_a_thread_posts_nothing_when_nobody_hears",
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
	on.subscribe(&"Event.saque", func(_e: Event) -> void: heard.append("saque, 1"), 1)
	on.subscribe(&"saque.alto", func(_e: Event) -> void: heard.append("alto, 5"), 5)
	on.subscribe(Channel.ANY, func(_e: Event) -> void: heard.append("any, 3"), 3)
	on.subscribe(&"Event.tick", func(_e: Event) -> void: heard.append("tick"))
	on.dispatch(Event.make("saque.alto"))
	h.assert_eq(heard, ["alto, 5", "any, 3", "saque, 1"] as Array[String],
		"an ear of the family hears its heir, the heaviest first, and the ear of another id does not")
	Channel.close(&"test.ears")

# One callable hears an event once, even when two of its ears match it (D18): a family and its heir.
func test_one_listener_hears_an_event_once_with_two_ears(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.once")
	var heard: Array[String] = [] 
	var ear: Callable = func(e: Event) -> void: heard.append(e.__name__)
	on.subscribe(&"Event.saque", ear)
	on.subscribe(&"saque.alto", ear)
	on.dispatch(Event.make("Event.saque.alto"))
	h.assert_eq(heard, ["alto"] as Array[String], "it hears the serve once")
	Channel.close(&"test.once")

# A weight may be asked of each event (D18): the same two ears, in another order for another event.
func test_a_weight_may_weigh_each_event(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.weigh")
	var heard: Array[String] = []
	on.subscribe(&"Event.saque", func(_e: Event) -> void: heard.append("fixed"), 2)
	on.subscribe(&"Event.saque", func(_e: Event) -> void: heard.append("weighs"), 0,
		func(e: Event) -> int: return 5 if e.__name__ == "alto" else 0)
	on.dispatch(Event.make("Event.saque.alto"))
	on.dispatch(Event.make("Event.saque.baixo"))
	h.assert_eq(heard, ["weighs", "fixed", "fixed", "weighs"] as Array[String],
		"the high serve weighs 5 to it, the low one 0")
	Channel.close(&"test.weigh")

func test_an_ear_that_holds_stops_the_ones_after_it(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.hold")
	var heard: Array[String] = []
	on.subscribe(&"Event.tick", func(e: Event) -> void:
		heard.append("first")
		e.hold(), 2)
	on.subscribe(&"Event.tick", func(_e: Event) -> void: heard.append("second"), 1)
	var fact: Event = Event.make("Event.tick")
	on.dispatch(fact)
	h.assert_eq(heard, ["first"] as Array[String], "the second never hears a held event")
	h.assert_true(fact.held, "and the event says it was held")
	Channel.close(&"test.hold")

func test_a_closed_channel_hears_nothing_and_leaves_the_catalog(h: TestHelper) -> void:
	var on: Channel = Channel.of(&"test.closed")
	var heard: Array[int] = [0]
	on.subscribe(Channel.ANY, func(_e: Event) -> void: heard[0] += 1)
	Channel.close(&"test.closed")
	on.dispatch(Event.make("Event.tick"))
	Channel.send(&"test.closed", Event.make("Event.tick"))
	h.assert_eq(heard[0], 0, "its ears hear nothing more")
	h.assert_true(on.closed and not Channel.has(&"test.closed"), "it is closed and out of the catalog")
	h.assert_true(Channel.of(&"test.closed") != on, "asking again makes a new one")
	Channel.close(&"test.closed")

func test_the_telemetry_sees_every_event_of_every_channel(h: TestHelper) -> void:
	var seen: Array[String] = []
	var tap: Callable = func(e: Event, channel: StringName) -> void: seen.append("%s on %s" % [e.__name__, channel])
	Channel.tap(tap)
	Channel.of(&"test.a").dispatch(Event.make("Event.tick"))
	Channel.new().dispatch(Event.make("Event.posicao"))
	Channel.send(&"test.nobody", Event.make("Event.chegada"))
	Channel.untap(tap)
	Channel.of(&"test.a").dispatch(Event.make("Event.tick"))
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
	on.dispatch(Event.make("Event.tick"))
	Channel.untap(tap)
	h.assert_eq(seen[0], 1, "the telemetry sees it before the ear that holds it")
	Channel.close(&"test.held")

func test_god_names_each_thing_it_makes_by_its_name_and_count(h: TestHelper) -> void:
	var one: Thing = God.things.create("Thing.bola") as Thing
	var two: Thing = God.things.create("Thing.bola") as Thing
	var a: PackedStringArray = String(one.proper_name).split("#")
	var b: PackedStringArray = String(two.proper_name).split("#")
	h.assert_eq(a[0], "bola", "the name of the Thing, then its count")
	h.assert_eq(int(b[1]), int(a[1]) + 1, "the next ball is the next count")
	var voo: Mechanic = one.mechanics[0]
	h.assert_true(String(voo.proper_name).begins_with("voo#"), "its mechanic is named too: %s" % voo.proper_name)
	h.assert_true(one.clone().proper_name != one.proper_name, "a clone is another Thing, with a name of its own")

# A screen hears a universe on its channel (D27): each fact that went down from the universe is told there once, when
# its walk ends, with its marks as they were left; a Thing in no universe is the root of its own.
func test_a_fact_is_told_on_the_channel_of_its_root(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var ball: Thing = God.things.create("Thing.bola") as Thing
	var alone: Thing = God.things.create("Thing.bola") as Thing
	court.put(ball)
	var heard: Array[String] = []
	Channel.of(court.proper_name).subscribe(&"Event.chegada", func(e: Event) -> void: heard.append(String(e.data.get("lado", ""))))
	var seen: Array[StringName] = []
	var tap: Callable = func(_e: Event, channel: StringName) -> void: seen.append(channel)
	Channel.tap(tap)
	var fact: Event = ball.send("Event.chegada", { "lado": "oeste" })
	alone.send("Event.chegada", { "lado": "leste" })
	Channel.untap(tap)
	h.assert_eq(heard, ["oeste"] as Array[String], "a screen on the match's channel hears the fact of a Thing in it")
	h.assert_eq(fact.channel, court.proper_name, "which says the channel it was told on")
	h.assert_eq(seen, [court.proper_name, alone.proper_name] as Array[StringName],
		"and the telemetry sees each fact once, on the channel of its root: the match, and a Thing in none")

func test_the_channel_of_a_universe_dies_with_it(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var named: StringName = court.proper_name
	Channel.of(named)
	h.assert_true(Channel.has(named), "a screen asked for the match's channel: %s" % named)
	court = null
	h.assert_true(not Channel.has(named), "and it closes when the match dies")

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
	Channel.of(&"test.all.a").subscribe(&"Event.tick", func(_e: Event) -> void: heard.append("a"))
	Channel.of(&"test.all.b").subscribe(Channel.ANY, func(_e: Event) -> void: heard.append("b"))
	Channel.tap(func(e: Event, _channel: StringName) -> void: seen.append(e.__name__))
	var kept: WeakRef = _held_by_its_own_ear(heard)
	h.assert_true(kept.get_ref() != null, "an ear that uses a Thing, on its own channel, keeps it alive")
	var its_name: StringName = (kept.get_ref() as Thing).proper_name
	Channel.close_all()
	h.assert_eq(Channel.names(), [] as Array[StringName], "no channel is left in the catalog")
	h.assert_true(kept.get_ref() == null, "and the Thing an ear held is gone")
	Channel.send(&"test.all.a", Event.make("Event.tick"))
	Channel.send(&"test.all.b", Event.make("Event.tick"))
	Channel.send(its_name, Event.make("Event.tick"))
	h.assert_eq(heard, [] as Array[String], "nobody hears after it")
	h.assert_eq(seen, [] as Array[String], "the telemetry neither")
	h.assert_true(not Channel.of(&"test.all.a").closed, "and asking for a name again makes a new channel")
	Channel.close(&"test.all.a")

# A Thing only an ear of its own channel holds: made here, so that nothing of the test keeps it.
func _held_by_its_own_ear(heard: Array[String]) -> WeakRef:
	var held: Thing = God.things.create("bola")
	Channel.of(held.proper_name).subscribe(&"Event.tick", func(_e: Event) -> void: heard.append(held.__name__))
	return weakref(held)

# The proof is the end of this very process: the ears below are left on purpose, each holding a Thing with its own
# channel open, as a screen of a game does. `God` closes every channel as the tree goes (D24), so they die there;
# were they left for Godot to take down with the classes, each would end in "Nonexistent function 'close' in base
# 'GDScript'" and the process in a crash, exit 139, which the host reads as red.
func test_a_thing_an_ear_holds_ends_with_the_game(h: TestHelper) -> void:
	var kept: Array[WeakRef] = []
	for at: int in 20:
		var held: Thing = God.things.create("bola")
		Channel.of(&"test.kept").subscribe(&"Event.tick", func(_e: Event) -> void: held.attribute("x"))
		var own: Thing = God.things.create("bola")
		Channel.of(own.proper_name).subscribe(&"Event.tick", func(_e: Event) -> void: own.attribute("x"))
		kept.append(weakref(held))
		kept.append(weakref(own))
	var alive: int = 0
	for one: WeakRef in kept:
		alive += 1 if one.get_ref() != null else 0
	h.assert_eq(alive, 40, "each ear keeps its Thing alive, until the game ends")
	h.assert_true(God.has_method("_exit_tree"), "and God closes every channel as it leaves the tree")

# --- The threads (D34) ---

# Who hears a channel is a screen, a log, a test: it is called on the main thread. An event a Thing sends on a
# thread apart is posted, and heard when the main thread flushes, by the ears, `on_event` and the telemetry.
func test_an_event_sent_in_a_thread_is_heard_on_the_main_thread(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var main: int = OS.get_main_thread_id()
	var on: Array[int] = []
	var seen: Array[int] = []
	var tap := func(e: Event, _channel: StringName) -> void:
		if e.__name__ == "tick":
			seen.append(OS.get_thread_caller_id())
	Channel.of(court.proper_name).subscribe(&"Event.tick", func(_e: Event) -> void: on.append(OS.get_thread_caller_id()))
	Channel.tap(tap)
	var sender: Array[int] = [main]
	var task: int = WorkerThreadPool.add_task(_tick_in.bind(court, 1, sender))
	WorkerThreadPool.wait_for_task_completion(task)
	h.assert_true(sender[0] != main, "the tick was sent on a thread apart")
	h.assert_eq(on, [] as Array[int], "sent, it is not heard yet")
	h.assert_true(Channel.pending() > 0, "it is posted")
	Channel.flush()
	h.assert_eq(on, [main] as Array[int], "flushed, the ear hears it, on the main thread")
	h.assert_eq(seen, [main] as Array[int], "and the telemetry sees it there too")
	h.assert_eq(Channel.pending(), 0, "with nothing left posted")
	Channel.untap(tap)
	Channel.close(court.proper_name)

# What a thread sent is heard in the order it sent it; and `God` flushes each frame.
func test_events_of_a_thread_are_heard_in_the_order_sent(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var turns: Array[int] = []
	Channel.of(court.proper_name).subscribe(&"Event.tick", func(e: Event) -> void: turns.append(int(e.data["turn"])))
	var task: int = WorkerThreadPool.add_task(_tick_in.bind(court, 40, [0] as Array[int]))
	WorkerThreadPool.wait_for_task_completion(task)
	God._process(0.0)
	var sent: Array[int] = []
	for n: int in 40:
		sent.append(n)
	h.assert_eq(turns, sent, "forty ticks of a thread, heard in the frame of God, in the order sent")
	Channel.close(court.proper_name)

# On the main thread nothing changed: an event is heard before `send` returns.
func test_an_event_sent_on_the_main_thread_is_heard_at_once(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var turns: Array[int] = []
	Channel.of(court.proper_name).subscribe(&"Event.tick", func(e: Event) -> void: turns.append(int(e.data["turn"])))
	court.send("tick", { "turn": 7 })
	h.assert_eq(turns, [7] as Array[int], "heard at once")
	h.assert_eq(Channel.pending(), 0, "and nothing is posted")
	Channel.close(court.proper_name)

# A channel closed on a thread apart, as the one of a universe that dies there, closes at the flush, after what the
# thread sent before it: the ears are the main thread's.
func test_a_channel_closed_on_a_thread_closes_at_the_flush(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var named: StringName = court.proper_name
	var turns: Array[int] = []
	Channel.of(named).subscribe(&"Event.tick", func(e: Event) -> void: turns.append(int(e.data["turn"])))
	var task: int = WorkerThreadPool.add_task(_tick_and_close_in.bind(court))
	WorkerThreadPool.wait_for_task_completion(task)
	h.assert_true(Channel.has(named), "closed on the thread, it is open still")
	Channel.flush()
	h.assert_eq(turns, [0] as Array[int], "the tick sent before it closed is heard")
	h.assert_true(not Channel.has(named), "and then it closes")

# A thread that sends with nobody there to hear, no ear on that channel and no tap, posts nothing: a match played on
# a thread apart costs the main thread nothing.
func test_a_thread_posts_nothing_when_nobody_hears(h: TestHelper) -> void:
	var court: Match = God.things.create("Universe.match.quadra") as Match
	court.start(1)
	var task: int = WorkerThreadPool.add_task(_tick_in.bind(court, 5, [0] as Array[int]))
	WorkerThreadPool.wait_for_task_completion(task)
	h.assert_eq(Channel.pending(), 0, "nobody opened its channel, nobody taps: nothing is posted")

static func _tick_in(court: Match, times: int, sender: Array[int]) -> void:
	sender[0] = OS.get_thread_caller_id()
	for n: int in times:
		court.send("tick", { "turn": n })

static func _tick_and_close_in(court: Match) -> void:
	court.send("tick", { "turn": 0 })
	Channel.close(court.proper_name)


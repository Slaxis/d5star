# Tests for what a Thing hears and where an event goes (D10b, D27, sw1:R9). A Thing hears only what an event
# addresses to it: a fact goes down from the root of the sender's tree, from each Thing to the Things inside it that
# listen, by `priority`, then `order`, then as declared, a Thing and what is inside it before the next of its host.
# The event carries its route and walks it at once: who hears it may send it on, `now` or `later`, or stop it,
# `hold`; it reaches each Thing once, and goes nowhere nothing listens. Where it starts is its definition's `route`,
# mechanics of `route`, which a heir writes whole. A mechanic that listens writes `_on_received`, or the boot warns.
#
# They run on a mod of the user's that the test writes, on top of the rally: an ear that writes down, on its Thing,
# each event it hears, and on the event the name of each Thing that heard it; a doorman that holds what it hears; a
# mechanic that sends an event on; and the events and the way to start of the mod.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT: String = "user://test_listens"
const MOD: String = "rally_ouvido"

func tests() -> Array:
	return [
		"test_a_thing_hears_only_what_the_event_addresses_to_it",
		"test_a_fact_goes_down_from_the_root_host_by_host",
		"test_a_host_orders_its_inside_by_priority_then_order_then_declaration",
		"test_a_host_gives_a_priority_where_it_declares_a_thing",
		"test_a_thing_and_what_is_inside_it_hear_before_its_next_sibling",
		"test_now_goes_in_front_and_later_goes_last",
		"test_hold_empties_the_route",
		"test_an_event_reaches_each_thing_once",
		"test_a_mechanic_taken_out_while_an_event_walks_does_not_hear_it",
		"test_a_mechanic_moved_while_an_event_walks_does_not_hear_it_by_the_old_host",
		"test_what_is_inside_a_thing_taken_out_hears_no_more_of_the_event",
		"test_a_listener_moved_inside_the_tree_hears_once",
		"test_what_is_inside_a_thing_that_self_destructs_hears_no_more_of_the_event_under_way",
		"test_the_host_hears_the_exit_with_the_thing_still_in_it",
		"test_the_exit_goes_up_one_host_at_a_time",
		"test_a_thing_leaves_whole_and_hears_again_once_taken_back",
		"test_a_branch_where_nothing_listens_is_skipped",
		"test_an_event_starts_where_its_route_says",
		"test_route_about_goes_down_inside_the_target_only",
		"test_an_heir_replaces_the_route_it_inherits",
		"test_a_new_start_is_a_mechanic",
		"test_a_star_in_listens_places_every_event_no_other_key_names",
		"test_a_pulse_nobody_hears_is_freed_after_send",
		"test_a_screen_hears_the_fact_on_the_universe_channel_at_the_end",
		"test_on_and_weights_of_events_stop_the_boot",
		"test_a_mechanic_that_listens_without_the_hook_is_a_warning",
		"test_a_template_that_listens_without_the_hook_is_no_warning",
		"test_an_heir_of_a_template_without_the_hook_is_still_a_warning",
		"test_a_mechanic_with_no_source_is_read_from_its_compiled_script",
	]

func test_a_thing_hears_only_what_the_event_addresses_to_it(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var inside: Thing = _named("alvo", "dentro")
	var outside: Thing = _named("alvo", "fora")
	court.put(inside)
	var point: Event = court.send("Event.ponto", { "lado": "esquerda" })
	h.assert_eq(point.data.get("ordem"), ["dentro"], "the Thing in the match hears its fact; one out of it does not")
	outside.send("Event.ponto", { "lado": "esquerda" })
	h.assert_eq([_heard(inside), _heard(outside)], [["ponto"], ["ponto"]],
		"and a Thing in no tree is the root of its own: it hears what it sends, and the match does not")
	court.send("Event.chegada", {})
	h.assert_eq(_heard(inside), ["ponto"], "what nothing of it listens to never reaches it")
	_off(h)

func test_a_fact_goes_down_from_the_root_host_by_host(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var house: Thing = _named("casa", "casa")
	court.put(house)
	var deep: Thing = house.has_().back()
	deep.data["nome"] = "funda"
	var point: Event = deep.send("Event.ponto", { "lado": "esquerda" })
	h.assert_true(point.root() == court, "a Thing deep in the match sends: the root of its tree is the match")
	h.assert_eq(point.data.get("ordem"), ["casa", "funda"], "and the fact goes down from it, the house, then the Thing in it")
	_off(h)

func test_a_host_orders_its_inside_by_priority_then_order_then_declaration(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var far: Thing = _named("alvo", "longe")
	far.data["priority"] = 20
	var late: Thing = _named("tardio", "tarde")
	var first: Thing = _named("alvo", "primeiro")
	var second: Thing = _named("alvo", "segundo")
	for one: Thing in [far, late, first, second]:
		court.put(one)
	var point: Event = court.send("Event.ponto", { "lado": "esquerda" })
	h.assert_eq(point.data.get("ordem"), ["primeiro", "segundo", "tarde", "longe"],
		"priority 0 before 20; within it, the place 0 before 5, which the late one's ear writes in its listens; with the same, as they came")
	var other: Event = court.send("Event.recado", {})
	h.assert_eq(other.data.get("ordem"), ["tarde", "primeiro", "segundo", "longe"],
		"the place is of one event: for another, the late one's ear says 0, and it hears as it came")
	h.assert_eq([far.priority(), late.order(point), late.order(other)], [20, 5, 0], "what each says")
	_off(h)

# The host gives the place (D27, "um host quando declarar as suas things define uma prioridade pra elas"): the
# guarded Thing of the mod writes its doorman second, with priority 0, and its ear first, with 10.
func test_a_host_gives_a_priority_where_it_declares_a_thing(h: TestHelper) -> void:
	if not _on(h):
		return
	var guarded: Thing = God.things.create("guardado") as Thing
	var names: Array[String] = []
	for one: Thing in guarded.has_():
		names.append("%s %d" % [one.__name__, one.priority()])
	h.assert_eq(names, ["ouvido 10", "porteiro 0"] as Array[String], "each Thing inside it takes the priority its host wrote")
	_off(h)

func test_a_thing_and_what_is_inside_it_hear_before_its_next_sibling(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var house: Thing = _named("casa", "casa")
	var next: Thing = _named("alvo", "vizinho")
	court.put(house)
	court.put(next)
	(house.has_().back() as Thing).data["nome"] = "morador"
	var point: Event = court.send("Event.ponto", { "lado": "esquerda" })
	h.assert_eq(point.data.get("ordem"), ["casa", "morador", "vizinho"], "the house, the one who lives in it, then the neighbour")
	_off(h)

# Who hears it sends it on (D27, "adicionar endereços na frente (vai agora) ou no fundo (vai qnd der)"): the
# detour of the mod puts the Thing its marks name in the route.
func test_now_goes_in_front_and_later_goes_last(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var detour: Thing = _named("desviador", "desvio")
	var one: Thing = _named("alvo", "um")
	var two: Thing = _named("alvo", "dois")
	var away: Thing = _named("alvo", "longe")
	for at: Thing in [detour, one, two]:
		court.put(at)
	var now: Event = court.send("Event.recado", { "agora": away })
	h.assert_eq(now.data.get("ordem"), ["desvio", "longe", "um", "dois"], "now: the Thing it names hears next")
	var later: Event = court.send("Event.recado", { "depois": away })
	h.assert_eq(later.data.get("ordem"), ["desvio", "um", "dois", "longe"], "later: after every Thing still ahead")
	var deaf: Thing = God.things.create("caixa") as Thing
	(deaf.has_()[0] as Thing).data["nome"] = "dentro"
	deaf.remove(deaf.has_()[0])
	var skipped: Event = court.send("Event.recado", { "agora": deaf })
	h.assert_eq(skipped.data.get("ordem"), ["desvio", "um", "dois"], "a Thing where nothing listens is no address")
	_off(h)

func test_hold_empties_the_route(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var guarded: Thing = _named("guardado", "guardado")
	var after: Thing = _named("alvo", "depois")
	court.put(guarded)
	court.put(after)
	var told: Array[String] = []
	Channel.of(court.proper_name).subscribe(Channel.ANY, func(e: Event) -> void: told.append(e.__name__))
	var point: Event = court.send("Event.ponto", { "lado": "esquerda" })
	h.assert_true(point.held, "the doorman, priority 0, holds it")
	h.assert_eq(told, [] as Array[String], "a screen on the match does not hear what was held")
	h.assert_eq([_heard(guarded), _heard(after)], [[], []], "the ear after it in the house hears nothing, nor the next Thing")
	h.assert_eq(point.route(), [] as Array[Thing], "and its route is empty")
	_off(h)

func test_an_event_reaches_each_thing_once(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var one: Thing = _named("alvo", "um")
	var target: Thing = _named("alvo", "alvo")
	court.put(one)
	court.put(target)
	var blow: Event = court.send("Event.golpe", {}, target)
	h.assert_eq(blow.data.get("ordem"), ["alvo", "um"], "its target first, by its route, and not again on the way down")
	court.put(_named("desviador", "desvio"))
	var again: Event = court.send("Event.recado", { "agora": one })
	h.assert_eq(again.data.get("ordem"), ["um", "alvo", "desvio"], "a Thing it reached is no address any more")
	_off(h)

# D72: an event reaches a Thing by the host that had it when it went by. The first mechanic of a pair takes the
# second out of their Thing as it hears; the second, a witness, writes on the event the name of the Thing it is in.
func test_a_mechanic_taken_out_while_an_event_walks_does_not_hear_it(h: TestHelper) -> void:
	if not _on(h):
		return
	var whole: Thing = _named("par", "inteiro")
	whole.data["fica"] = true
	h.assert_eq(whole.send("Event.recado").data.get("viu", []), ["inteiro"], "left where it is, the second mechanic hears after the first")
	var pair: Thing = _named("par", "par")
	var sent: Event = pair.send("Event.recado")
	h.assert_eq(pair.has_("testemunha").size(), 0, "the first takes the second out of their Thing, as it hears")
	h.assert_eq(sent.data.get("viu", []), [], "and the second, out before its turn, does not hear")
	_off(h)

func test_a_mechanic_moved_while_an_event_walks_does_not_hear_it_by_the_old_host(h: TestHelper) -> void:
	if not _on(h):
		return
	var pair: Thing = _named("par", "par")
	var room: Thing = _named("sala", "sala")
	pair.data["para"] = room
	var sent: Event = pair.send("Event.recado")
	h.assert_eq(room.has_("testemunha").size(), 1, "the first moves the second into another Thing, as it hears")
	h.assert_eq(sent.data.get("viu", []), [], "the event does not go there, and the old host has it no more: it does not hear")
	var told: Thing = _named("par", "avisado")
	var hall: Thing = _named("sala", "salao")
	told.data["para"] = hall
	told.data["avisa"] = true
	h.assert_eq(told.send("Event.recado").data.get("viu", []), ["salao"], "sent on to its new host, `now`, it hears there, once")
	_off(h)

# D81: an event reaches who is still in the tree it went in by. The first mechanic of a pair has their Thing taken
# out of its host as it hears: the second, inside a Thing that left, whole, hears no more of that event.
func test_what_is_inside_a_thing_taken_out_hears_no_more_of_the_event(h: TestHelper) -> void:
	if not _on(h):
		return
	var room: Thing = _named("sala", "sala")
	var pair: Thing = _named("par", "par")
	pair.data["sai"] = true
	room.add(pair)
	var sent: Event = room.send("Event.recado")
	h.assert_true(pair.host == null and pair.has_("testemunha").size() == 1, "the pair leaves the room whole, as its first mechanic hears")
	h.assert_eq(sent.data.get("viu", []), [], "and its second mechanic, inside a Thing that left, does not hear")
	_off(h)

# D81: one moved inside the tree the event walks is still in it: it hears, once, where it is now.
func test_a_listener_moved_inside_the_tree_hears_once(h: TestHelper) -> void:
	if not _on(h):
		return
	var building: Thing = _named("sala", "predio")
	var pair: Thing = _named("par", "par")
	var room: Thing = _named("sala", "quarto")
	building.add(pair)
	building.add(room)
	pair.data["para"] = room
	var sent: Event = building.send("Event.recado")
	h.assert_eq(room.has_("testemunha").size(), 1, "the first moves the second into another Thing of the same tree")
	h.assert_eq(sent.data.get("viu", []), ["quarto"], "still in the tree the event walks, it hears, once, where it is now")
	_off(h)

# D81, the going of a Thing: `self_destruct` marks it, tells its going to what is inside it and to its host, and
# takes it out, whole. A fatal message goes to its target first: its first mechanic, `morte`, makes it go; the
# second, a witness, was still to hear that message.
func test_what_is_inside_a_thing_that_self_destructs_hears_no_more_of_the_event_under_way(h: TestHelper) -> void:
	if not _on(h):
		return
	var ward: Thing = _named("ala", "ala")
	var one: Thing = _named("vivo", "vivo")
	ward.add(one)
	one.data["fica"] = true
	h.assert_eq(ward.send("Event.recado.fatal", {}, one).data.get("viu", []), ["vivo"], "one that stays: its second mechanic hears after the first")
	one.data["fica"] = false
	var sent: Event = ward.send("Event.recado.fatal", {}, one)
	h.assert_true(one.destructing and one.host == null, "its first mechanic makes it go: it is marked, and out of its host")
	h.assert_eq(sent.data.get("viu", []), [], "and its second mechanic, inside a Thing that is going, hears no more of the message, though it was sent to that Thing")
	_off(h)

func test_the_host_hears_the_exit_with_the_thing_still_in_it(h: TestHelper) -> void:
	if not _on(h):
		return
	var ward: Thing = _named("ala", "ala")
	var one: Thing = _named("vivo", "vivo")
	var other: Thing = _named("vivo", "outro")
	ward.add(one)
	ward.add(other)
	one.self_destruct()
	h.assert_eq(one.data.get("ultimas"), "adeus, de dentro de ala", "what is inside it hears its going, with its host still set")
	h.assert_eq(ward.data.get("saidas"), ["vivo"], "then its host hears, with the Thing still inside it")
	h.assert_true(not other.data.has("ultimas") and other.host == ward and not other.destructing, "the one beside it hears the going and is not the one going")
	h.assert_true(one.host == null and ward.has_("vivo") == [other], "and then it is out")
	_off(h)

# The heart and the body: a host that hears the going of a Thing of its own decides its own, which its host hears.
func test_the_exit_goes_up_one_host_at_a_time(h: TestHelper) -> void:
	if not _on(h):
		return
	var city: Thing = _named("ala", "cidade")
	var ward: Thing = _named("ala", "ala")
	var one: Thing = _named("vivo", "vivo")
	city.add(ward)
	ward.add(one)
	one.self_destruct()
	h.assert_eq(ward.data.get("saidas"), ["vivo"], "the host hears")
	h.assert_true(not city.data.has("saidas") and ward.host == city, "and the host of the host does not: the going goes up no further by itself")
	var next: Thing = _named("vivo", "seguinte")
	ward.add(next)
	ward.data["segue"] = true
	next.self_destruct()
	h.assert_eq(city.data.get("saidas"), ["ala"], "a host that decides to go as it hears tells its own going, to its own host")
	h.assert_true(ward.host == null and ward.destructing and next.host == null, "and both are out, each by its own going")
	_off(h)

func test_a_thing_leaves_whole_and_hears_again_once_taken_back(h: TestHelper) -> void:
	if not _on(h):
		return
	var ward: Thing = _named("ala", "ala")
	var one: Thing = _named("vivo", "vivo")
	ward.self_destruct()
	h.assert_true(not ward.destructing, "a Thing inside nothing has no host to leave: it does nothing")
	ward.add(one)
	one.self_destruct()
	one.self_destruct()
	h.assert_eq(ward.data.get("saidas"), ["vivo"], "going already, it does not go twice")
	h.assert_eq(one.has_("morte").size() + one.has_("testemunha").size() + one.has_("ultimo").size(), 3, "it leaves whole: what is inside it stays in it")
	h.assert_eq(one.send("Event.recado").data.get("viu", []), [], "gone, it is deaf: an event of its own goes into it no more")
	h.assert_eq(ward.send("Event.recado.fatal", { "fica": true }, one).data.get("viu", []), [], "nor one sent to it")
	one.data["fica"] = true
	ward.add(one)
	h.assert_true(not one.destructing, "a host that takes it in clears the mark")
	h.assert_eq(ward.send("Event.recado").data.get("viu", []), ["vivo"], "and it hears again")
	_off(h)

func test_a_branch_where_nothing_listens_is_skipped(h: TestHelper) -> void:
	if not _on(h):
		return
	var box: Thing = God.things.create("caixa") as Thing
	var point: Event = Event.make("Event.ponto")
	h.assert_true(box.hears_below(point) and not box.listens_to(point), "the box listens to nothing, the ear inside it does")
	var ear: Thing = box.has_()[0]
	box.remove(ear)
	h.assert_true(not box.hears_below(point), "with the ear out, nothing in it listens: an event skips it")
	box.add(ear)
	h.assert_true(box.hears_below(point), "and back in, it goes in again")
	var watcher: Thing = God.things.create("vigia") as Thing
	h.assert_true(watcher.hears_below(Event.make("fato.de.fora")), "an ear of every event, `*`, hears what no content names")
	_off(h)

# Where it starts (D27, "E que resolve pra onde ele vai"): the point of the rally writes no route, so it goes to its
# definition and then the root; the message of the mod writes `Mechanic.route.other`.
func test_an_event_starts_where_its_route_says(h: TestHelper) -> void:
	if not _on(h):
		return
	h.assert_eq(God.things.resolve_type("ponto").data.get("route"), null, "the point writes no route")
	h.assert_eq(God.things.resolve_type("golpe").data.get("route"), ["Mechanic.route.other", "Mechanic.route"] as Array,
		"the blow starts at its target, then as any fact")
	var court: Match = _court()
	var ball: Thing = God.things.create("bola") as Thing
	court.put(ball)
	court.send("Event.ponto", { "lado": "esquerda" }, ball)
	h.assert_true(ball.is_(&"embalo"), "with no route, its definition is reached: its rush lands on the ball")
	_off(h)

func test_route_about_goes_down_inside_the_target_only(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var house: Thing = _named("casa", "casa")
	var next: Thing = _named("alvo", "vizinho")
	court.put(house)
	court.put(next)
	(house.has_().back() as Thing).data["nome"] = "morador"
	var seen: Array[StringName] = []
	var tap: Callable = func(_e: Event, channel: StringName) -> void: seen.append(channel)
	Channel.tap(tap)
	var sent: Event = court.send("Event.recado.direto", {}, house)
	Channel.untap(tap)
	h.assert_eq(sent.data.get("ordem"), ["casa", "morador"], "the house and what is inside it; not the neighbour")
	h.assert_eq(seen, [house.proper_name] as Array[StringName], "and it is told on its target, not on the match")
	_off(h)

func test_an_heir_replaces_the_route_it_inherits(h: TestHelper) -> void:
	if not _on(h):
		return
	h.assert_eq(God.things.resolve_type("forte").data.get("route"), ["Mechanic.route"] as Array,
		"the strong blow writes its route whole, and does not join the blow's")
	var court: Match = _court()
	var one: Thing = _named("alvo", "um")
	var target: Thing = _named("alvo", "alvo")
	court.put(one)
	court.put(target)
	var blow: Event = court.send("Event.golpe.forte", {}, target)
	h.assert_eq(blow.data.get("ordem"), ["um", "alvo"], "so its target hears in its turn")
	_off(h)

# A way to start is a mechanic (D27, "start é uma mecanica com substarts"): the mod's `Mechanic.route.lar` starts at
# the host of the Thing that sent it.
func test_a_new_start_is_a_mechanic(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var house: Thing = _named("casa", "casa")
	var next: Thing = _named("alvo", "vizinho")
	court.put(house)
	court.put(next)
	var dweller: Thing = house.has_().back()
	dweller.data["nome"] = "morador"
	var warning: Event = dweller.send("Event.aviso", {})
	h.assert_eq(warning.data.get("ordem"), ["casa", "morador"], "the warning goes down the house of who sent it, not the match")
	_off(h)

# The place is in `listens` (D27: "order" was a field of the games' own, as the sections of a form of the w4v3s):
# `"*"` places every event that no other key names (D25). The ear of the watcher of the mod writes
# `{ "*": 9, "Event.chegada": 2 }`, and a Thing takes the nearest place of what listens in it.
func test_a_star_in_listens_places_every_event_no_other_key_names(h: TestHelper) -> void:
	if not _on(h):
		return
	var watcher: Thing = God.things.create("vigia") as Thing
	h.assert_eq(watcher.order(Event.make("Event.ponto")), 9, "an event of the content it does not name takes the `*`")
	h.assert_eq(watcher.order(Event.make("Event.saque.alto")), 9, "an heir of a family too")
	h.assert_eq(watcher.order(Event.make("fato.de.fora")), 9, "and a fact that is no event of the content")
	h.assert_eq(watcher.order(Event.make("Event.chegada")), 2, "a key of the event's lineage wins over the `*`")
	var plain: Thing = God.things.create("alvo") as Thing
	h.assert_eq(plain.order(Event.make("Event.tick")), 0, "with no place, 0, the next")
	var both: Thing = God.things.create("dupla") as Thing
	h.assert_eq([both.order(Event.make("Event.ponto")), both.order(Event.make("Event.chegada")), both.order(Event.make("Event.recado"))],
		[5, 2, 0], "a Thing with two ears is at the nearest place of those that listen")
	_off(h)

func test_a_pulse_nobody_hears_is_freed_after_send(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var target: Thing = _named("alvo", "alvo")
	court.put(target)
	var nobody: WeakRef = weakref(court.send("Event.chegada", {}))
	h.assert_true(nobody.get_ref() == null, "a fact nobody hears is gone once sent")
	var heard: WeakRef = weakref(court.send("Event.ponto", { "lado": "esquerda" }))
	h.assert_true(heard.get_ref() == null, "and one that was heard too: nothing keeps it")
	var kept: Event = court.send("Event.ponto", { "lado": "esquerda" })
	h.assert_eq(kept.route(), [] as Array[Thing], "one that is kept holds no Thing of its way")
	_off(h)

func test_a_screen_hears_the_fact_on_the_universe_channel_at_the_end(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	court.put(_named("alvo", "um"))
	court.put(_named("alvo", "dois"))
	var told: Array = []
	Channel.of(court.proper_name).subscribe(&"Event.ponto", func(e: Event) -> void: told.append((e.data.get("ordem", []) as Array).duplicate()))
	court.send("Event.ponto", { "lado": "esquerda" })
	h.assert_eq(told, [["um", "dois"]], "the screen hears it once, after every Thing did, with its marks as they were left")
	_off(h)

func test_on_and_weights_of_events_stop_the_boot(h: TestHelper) -> void:
	if not _on(h, [
		{ "id": "Mechanic.ouvido.radio", "on": ["radio.teste"] },
		{ "id": "Mechanic.ouvido.pesado", "weights": { "Event.ponto": 5 } },
		{ "id": "Thing.pesos", "weights": { "pedra": 3 } },
		{ "id": "Thing.camada", "on": "every" },
		{ "id": "Thing.secoes", "order": ["intro", "refrao"] },
	]):
		return
	# What stops the boot, in a mod of the player, leaves the mod out and says why (D29): the reasons are the lines.
	var broken: Array[String] = []
	for mod: Dictionary in Drive.skipped_mods():
		broken.assign(broken + (mod["reasons"] as Array))
	h.assert_eq([Drive.skipped_mods().size(), God.things.broken()], [1, []], "the player's file that wrote them is left out")
	h.assert_true(broken.any(func(line: String) -> bool: return line.contains("'Mechanic.ouvido.radio': `on` is gone")), "`on` stops the boot")
	h.assert_true(broken.any(func(line: String) -> bool: return line.contains("'Mechanic.ouvido.pesado': `weights` of events is the place in `listens` now")),
		"and so do weights of events")
	h.assert_true(not broken.any(func(line: String) -> bool: return line.contains("pesos")), "weights of anything else are a game's field")
	h.assert_true(not broken.any(func(line: String) -> bool: return line.contains("camada")),
		"and so is an `on` that is no list on a mechanic, as a layer of the w4v3s writes")
	var warned: Array[String] = EarsValidator.new().check([
		{ "id": "Thing.longe", "listens": { "*": 300 }, "priority": -1 },
		{ "id": "Thing.secoes", "order": ["intro", "refrao"] },
	] as Array[Dictionary], God.things)
	h.assert_eq(warned, [
		"Thing 'Thing.longe': priority -1 is no number from 0 to 100",
		"Thing 'Thing.longe': the place of * in listens is no number from 0 to 100",
	] as Array[String], "a place out of 0 to 100 is a warning; `order` is a game's field, as the sections of a form of the w4v3s")
	_off(h)

func test_a_mechanic_that_listens_without_the_hook_is_a_warning(h: TestHelper) -> void:
	var hooks := HookValidator.new()
	var plain: Script = Drive.script_by_id("mechanic")
	h.assert_eq(hooks.deaf("Mechanic.surdo", plain, ["Event.ponto"]),
		"Thing 'Mechanic.surdo': listens to Event.ponto and writes no _on_received, so nobody hears them",
		"a mechanic of only JSON that listens is said")
	h.assert_eq(hooks.deaf("Mechanic.voo", Drive.script_by_id("voo"), ["Event.tick"]), "", "the flight writes it: nothing to say")
	h.assert_eq(hooks.deaf("Effect.impulso.embalo", Drive.script_by_id("effect"), []), "", "and an effect listens to nothing")
	h.assert_eq(hooks.validate(God.things), [] as Array[String], "the rally says nothing")

# A template, a Thing written `abstract`, is never made: it may write the `listens` its heirs inherit and no hook
# (D23, sw1:R12). The rally's `Mechanic.jogador` is one, with no script of its own, and the machine is its heir.
func test_a_template_that_listens_without_the_hook_is_no_warning(h: TestHelper) -> void:
	var hooks := HookValidator.new()
	var template: Type = God.things.resolve_type("jogador")
	h.assert_true(template != null and template.is_abstract, "the rally has a template of mechanics, the player")
	h.assert_true(not (template.data.get("listens", []) as Array).is_empty(), "which writes what its heirs listen to")
	h.assert_eq(hooks.deaf_type("Mechanic.jogador", template), "", "so the boot says nothing of it")
	h.assert_eq(hooks.validate(God.things), [] as Array[String], "and nothing of the rally")

# The heir is asked for itself, with the `listens` it inherits: the machine writes the hook; an heir that does not
# is as deaf as any mechanic of only JSON.
func test_an_heir_of_a_template_without_the_hook_is_still_a_warning(h: TestHelper) -> void:
	var hooks := HookValidator.new()
	var heir: Type = God.things.resolve_type("maquina")
	h.assert_true(heir != null and not heir.is_abstract, "the machine is an heir of the template, and is made")
	h.assert_eq(heir.data.get("listens"), ["Event.tick", "Event.posicao", "Event.chegada", "Event.ponto"] as Array,
		"it writes no `listens`: it inherits the template's")
	h.assert_eq(hooks.deaf_type("Mechanic.jogador.maquina", heir), "", "its script writes the hook: nothing to say")
	var deaf := Type.new()
	deaf.__qualname__ = heir.__qualname__
	deaf.script_id = "mechanic"
	deaf.data = heir.data
	h.assert_eq(hooks.deaf_type("Mechanic.jogador.surdo", deaf),
		"Thing 'Mechanic.jogador.surdo': listens to Event.tick, Event.posicao, Event.chegada, Event.ponto and writes no _on_received, so nobody hears them",
		"an heir born of the plain mechanic, with the same inherited `listens`, is said by its own name")

# An exported game compiles its scripts and keeps no source of them (D50, tcs:R8): the boot reads the methods a
# mechanic declares from its compiled script. One that writes `_on_received` is no warning; one that does not is,
# though the Mechanic it extends writes one of its own.
func test_a_mechanic_with_no_source_is_read_from_its_compiled_script(h: TestHelper) -> void:
	var ear := GDScript.new()
	ear.source_code = "extends Mechanic\nfunc _on_received(_e: Event) -> void:\n\tpass\n"
	h.assert_eq(ear.reload(), OK, "the mechanic that hears compiles")
	ear.source_code = ""
	h.assert_true(not ear.has_source_code(), "and keeps no source, as in an exported game")
	h.assert_eq(HookValidator.new().deaf("Mechanic.ouvido", ear, ["Event.ponto"]), "", "it writes the hook: nothing to say")
	var deaf := GDScript.new()
	deaf.source_code = "extends Mechanic\nfunc _anota() -> void:\n\tpass\n"
	h.assert_eq(deaf.reload(), OK, "the mechanic that does not hear compiles")
	deaf.source_code = ""
	h.assert_eq(HookValidator.new().deaf("Mechanic.surdo", deaf, ["Event.ponto"]),
		"Thing 'Mechanic.surdo': listens to Event.ponto and writes no _on_received, so nobody hears them",
		"it writes none: it is said, as with the source")

# --- The mod ---

func _on(h: TestHelper, extra: Array = []) -> bool:
	_wipe(ROOT)
	var folder: String = ROOT + "/user/" + MOD
	_write(folder + "/module.json", JSON.stringify({ "id": MOD, "requires": ["rally"] }))
	_write(folder + "/content/things/ouvido.json", JSON.stringify([
		{ "id": "Mechanic.ouvido", "listens": ["Event.ponto", "Event.recado", "Event.golpe", "Event.aviso"] },
		{ "id": "Mechanic.porteiro", "listens": ["Event.ponto"] },
		{ "id": "Mechanic.desvio", "listens": ["Event.recado"] },
		{ "id": "Mechanic.ouvido.tudo", "listens": { "*": 9, "Event.chegada": 2 } },
		{ "id": "Mechanic.ouvido.atrasado", "listens": { "Event.ponto": 5, "Event.recado": 0, "Event.golpe": 0, "Event.aviso": 0 } },
		{ "id": "Mechanic.route.lar" },
		{ "id": "Mechanic.testemunha", "listens": ["Event.recado"] },
		{ "id": "Mechanic.expulsa", "listens": ["Event.recado"] },
		{ "id": "Thing.par", "has": ["expulsa", "testemunha"] },
		{ "id": "Thing.sala" },
		{ "id": "Event.recado.fatal", "route": ["Mechanic.route.other", "Mechanic.route"] },
		{ "id": "Mechanic.morte", "listens": ["Event.recado.fatal"] },
		{ "id": "Mechanic.ultimo", "listens": ["Event.self_destruct"] },
		{ "id": "Mechanic.legista", "listens": ["Event.self_destruct"] },
		{ "id": "Thing.vivo", "has": ["morte", "testemunha", "ultimo"] },
		{ "id": "Thing.ala", "has": ["legista"] },
		{ "id": "Thing.vigia", "has": ["tudo"] },
		{ "id": "Thing.tardio", "has": ["atrasado"] },
		{ "id": "Thing.dupla", "has": ["tudo", "atrasado"] },
		{ "id": "Thing.alvo", "has": ["ouvido"] },
		{ "id": "Thing.casa", "has": ["ouvido", "alvo"] },
		{ "id": "Thing.caixa", "has": ["alvo"] },
		{ "id": "Thing.desviador", "has": ["desvio"] },
		{ "id": "Thing.guardado", "has": { "ouvido": { "priority": 10 }, "porteiro": { "priority": 0 } } },
		{ "id": "Event.recado" },
		{ "id": "Event.recado.direto", "route": ["Mechanic.route.other"] },
		{ "id": "Event.golpe", "route": ["Mechanic.route.other", "Mechanic.route"] },
		{ "id": "Event.golpe.forte", "route": ["Mechanic.route"] },
		{ "id": "Event.aviso", "route": ["Mechanic.route.lar"] },
	] + extra))
	_write(folder + "/content/things/ouvido.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	var heard: Array = host.data.get(\"ouvidos\", [])",
		"	heard.append(e.__name__)",
		"	host.data[\"ouvidos\"] = heard",
		"	var order: Array = e.data.get(\"ordem\", [])",
		"	order.append(host.data.get(\"nome\", host.__name__))",
		"	e.data[\"ordem\"] = order",
		"",
	]))
	_write(folder + "/content/things/desvio.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	var order: Array = e.data.get(\"ordem\", [])",
		"	order.append(host.data.get(\"nome\", host.__name__))",
		"	e.data[\"ordem\"] = order",
		"	if e.data.get(\"agora\") is Thing:",
		"		e.now(e.data[\"agora\"])",
		"	if e.data.get(\"depois\") is Thing:",
		"		e.later(e.data[\"depois\"])",
		"",
	]))
	_write(folder + "/content/things/testemunha.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	var seen: Array = e.data.get(\"viu\", [])",
		"	seen.append(\"sem host\" if host == null else str(host.data.get(\"nome\", host.__name__)))",
		"	e.data[\"viu\"] = seen",
		"",
	]))
	_write(folder + "/content/things/expulsa.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	var mine: Thing = host",
		"	if mine.data.get(\"fica\", false):",
		"		return",
		"	if mine.data.get(\"sai\", false):",
		"		mine.host.remove(mine)",
		"		return",
		"	for one: Thing in mine.has_(\"testemunha\"):",
		"		if mine.data.get(\"para\") is Thing:",
		"			(mine.data[\"para\"] as Thing).add(one)",
		"			if mine.data.get(\"avisa\", false):",
		"				e.now(mine.data[\"para\"])",
		"		else:",
		"			mine.remove(one)",
		"",
	]))
	_write(folder + "/content/things/morte.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	if e.target == host and not host.data.get(\"fica\", false):",
		"		host.self_destruct()",
		"",
	]))
	_write(folder + "/content/things/ultimo.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	if e.target == host:",
		"		host.data[\"ultimas\"] = \"adeus, de dentro de %s\" % host.host.data.get(\"nome\", \"\")",
		"",
	]))
	_write(folder + "/content/things/legista.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	if e.target.host != host:",
		"		return",
		"	var seen: Array = host.data.get(\"saidas\", [])",
		"	seen.append(e.target.data.get(\"nome\", \"\"))",
		"	host.data[\"saidas\"] = seen",
		"	if host.data.get(\"segue\", false):",
		"		host.self_destruct()",
		"",
	]))
	_write(folder + "/content/things/porteiro.gd", "
".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"	e.hold()",
		"",
	]))
	_write(folder + "/content/things/lar.gd", "
".join([
		"extends Mechanic",
		"func _on_sent(e: Event) -> void:",
		"	e.later(e.source.host)",
		"",
	]))
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	_user_root = modules.user_root
	modules.user_root = ROOT + "/user"
	modules.scan_user()
	var loaded: bool = Drive.set_module(MOD)
	h.assert_true(loaded and God.things.errors().is_empty(), "the mod activates, on top of the rally")
	if not loaded:
		_off(h)
	return loaded

var _user_root: String = ""

func _off(h: TestHelper) -> void:
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	modules.user_root = _user_root
	modules.scan_user()
	h.assert_true(Drive.set_module("rally"), "the rally is back")
	_wipe(ROOT)

func _court() -> Match:
	var court: Match = God.things.create("quadra") as Match
	court.start(1)
	return court

func _heard(thing: Thing) -> Array:
	var all: Array = []
	for one: Thing in [thing] + thing.has_():
		all.append_array(one.data.get("ouvidos", []))
	return all

# A Thing of the mod, with the name its ear writes down.
func _named(id: String, nome: String) -> Thing:
	var made: Thing = God.things.create(id) as Thing
	made.data["nome"] = nome
	return made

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

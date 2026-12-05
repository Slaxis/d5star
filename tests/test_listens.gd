# Tests for what a mechanic hears (D10b, D18, sw1:R5): one list, `listens`, on its Thing's own channel only, the
# mind: what is addressed to its Thing comes there first, before the space, when it may hold it; what happens in the
# space, or on a public channel of `on`, its Thing hears and passes on, once. The heaviest hears first, among the
# mechanics of a Thing and among the Things of a space. A mechanic that listens writes `_on_received`, or the boot
# warns.
#
# They run on a mod of the user's that the test writes, on top of the rally: an ear that writes down, on its
# Thing, each event it hears and the channel it came by, and a doorman that holds what it hears.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT: String = "user://test_listens"
const MOD: String = "rally_ouvido"

func tests() -> Array:
	return [
		"test_a_mechanic_hears_an_event_once_where_it_passes_first",
		"test_what_is_held_on_the_things_channel_reaches_no_space",
		"test_a_mechanic_listens_on_a_public_channel_it_names",
		"test_a_mechanic_that_listens_without_the_hook_is_a_warning",
		"test_a_template_that_listens_without_the_hook_is_no_warning",
		"test_an_heir_of_a_template_without_the_hook_is_still_a_warning",
		"test_send_to_reaches_only_the_things_channel",
		"test_a_mechanic_listens_only_on_its_things_channel",
		"test_the_heaviest_thing_of_a_space_hears_first",
		"test_a_star_in_weights_weighs_every_event_no_other_key_names",
		"test_a_mechanic_that_hears_everything_first_is_written_in_weights",
		"test_a_thing_weighs_as_the_heaviest_of_its_mechanics_that_listen",
		"test_a_weight_below_zero_hears_after_the_ones_that_say_nothing",
	]

func test_a_mechanic_hears_an_event_once_where_it_passes_first(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var target: Thing = God.things.create("alvo") as Thing
	court.put(target)
	court.send("event.ponto", { "lado": "esquerda" }, target)
	h.assert_eq(_heard(target), ["ponto@" + String(target.proper_name)],
		"a fact about its Thing comes on the Thing's channel, and not again on the space")
	court.send("event.ponto", { "lado": "esquerda" })
	court.send("event.chegada", {})
	h.assert_eq(_heard(target).slice(1), ["ponto@" + String(court.space)],
		"a fact about nobody comes on the space; one it does not listen to, nowhere")
	_off(h)

func test_what_is_held_on_the_things_channel_reaches_no_space(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var guarded: Thing = God.things.create("guardado") as Thing
	var other: Thing = God.things.create("alvo") as Thing
	court.put(guarded)
	court.put(other)
	court.send("event.ponto", { "lado": "esquerda" }, guarded)
	h.assert_eq([_heard(guarded), _heard(other)], [[], []],
		"the doorman, sooner by its priority, holds it: the ear after it and the space hear nothing")
	_off(h)

func test_a_mechanic_listens_on_a_public_channel_it_names(h: TestHelper) -> void:
	if not _on(h):
		return
	var target: Thing = God.things.create("alvo") as Thing
	Channel.send(&"radio.teste", Event.make("event.ponto"))
	Channel.send(&"radio.outro", Event.make("event.ponto"))
	h.assert_eq(_heard(target), ["ponto@radio.teste"], "it hears on the channel its `on` names, and on no other")
	_off(h)

func test_a_mechanic_that_listens_without_the_hook_is_a_warning(h: TestHelper) -> void:
	var hooks := HookValidator.new()
	var plain: Script = Drive.script_by_id("mechanic")
	h.assert_eq(hooks.deaf("mechanic.surdo", plain, ["event.ponto"]),
		"Thing 'mechanic.surdo': listens to event.ponto and writes no _on_received, so nobody hears them",
		"a mechanic of only JSON that listens is said")
	h.assert_eq(hooks.deaf("mechanic.voo", Drive.script_by_id("voo"), ["event.tick"]), "", "the flight writes it: nothing to say")
	h.assert_eq(hooks.deaf("effect.embalo", Drive.script_by_id("effect"), []), "", "and an effect listens to nothing")
	h.assert_eq(hooks.validate(God.things), [] as Array[String], "the rally says nothing")

# A template, a Thing written `abstract`, is never made: it may write the `listens` its heirs inherit and no hook
# (D23, sw1:R12). The rally's `Mechanic.jogador` is one, with no script of its own, and the machine is its heir.
func test_a_template_that_listens_without_the_hook_is_no_warning(h: TestHelper) -> void:
	var hooks := HookValidator.new()
	var template: ThingType = God.things.resolve_type("jogador")
	h.assert_true(template != null and template.is_abstract, "the rally has a template of mechanics, the player")
	h.assert_true(not (template.data.get("listens", []) as Array).is_empty(), "which writes what its heirs listen to")
	h.assert_eq(hooks.deaf_type("Mechanic.jogador", template), "", "so the boot says nothing of it")
	h.assert_eq(hooks.validate(God.things), [] as Array[String], "and nothing of the rally")

# The heir is asked for itself, with the `listens` it inherits: the machine writes the hook; an heir that does not
# is as deaf as any mechanic of only JSON.
func test_an_heir_of_a_template_without_the_hook_is_still_a_warning(h: TestHelper) -> void:
	var hooks := HookValidator.new()
	var heir: ThingType = God.things.resolve_type("maquina")
	h.assert_true(heir != null and not heir.is_abstract, "the machine is an heir of the template, and is made")
	h.assert_eq(heir.data.get("listens"), ["Event.tick", "Event.posicao", "Event.chegada", "Event.ponto"] as Array,
		"it writes no `listens`: it inherits the template's")
	h.assert_eq(hooks.deaf_type("Mechanic.jogador.maquina", heir), "", "its script writes the hook: nothing to say")
	var deaf := ThingType.new()
	deaf.type_id = heir.type_id
	deaf.script_id = "mechanic"
	deaf.data = heir.data
	h.assert_eq(hooks.deaf_type("Mechanic.jogador.surdo", deaf),
		"Thing 'Mechanic.jogador.surdo': listens to Event.tick, Event.posicao, Event.chegada, Event.ponto and writes no _on_received, so nobody hears them",
		"an heir born of the plain mechanic, with the same inherited `listens`, is said by its own name")

# The directed send (D10c): on the channel of the Thing it goes to, and nowhere else; nothing lands.
func test_send_to_reaches_only_the_things_channel(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var target: Thing = God.things.create("alvo") as Thing
	var other: Thing = God.things.create("alvo") as Thing
	court.put(target)
	court.put(other)
	var seen: Array[StringName] = []
	var tap: Callable = func(_e: Event, channel: StringName) -> void: seen.append(channel)
	Channel.tap(tap)
	var sent: Event = court.send_to(target, "event.ponto", { "lado": "esquerda" })
	Channel.untap(tap)
	h.assert_eq([_heard(target), _heard(other)], [["ponto@" + String(target.proper_name)], []],
		"the Thing it goes to hears it, on its own channel; the other on the match does not")
	h.assert_eq(seen, [target.proper_name] as Array[StringName], "it never reaches the space")
	h.assert_true(sent.source == court and sent.target == target, "from the court, to the target")
	h.assert_true(target.mechanics.size() == 1, "and nothing lands: the point's rush stays out")
	_off(h)

# The mind (D18): in a space only Things listen, and each passes on to its mechanics on its own channel.
func test_a_mechanic_listens_only_on_its_things_channel(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var target: Thing = God.things.create("alvo") as Thing
	court.put(target)
	var in_space: Array = []
	for ears: Variant in Channel.find(court.space)._ears.values():
		for ear: Channel.Ear in ears:
			in_space.append(ear.callback.get_object() is Mechanic)
	h.assert_true(not in_space.is_empty() and not in_space.has(true), "no mechanic listens on the space itself")
	court.send("event.ponto", { "lado": "esquerda" })
	h.assert_eq(_heard(target), ["ponto@" + String(court.space)], "yet the ear hears the space, by its Thing, once")
	_off(h)

# The weight decides who hears first (D18): a Thing weighs as its heaviest mechanic, whatever order they came in.
func test_the_heaviest_thing_of_a_space_hears_first(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var light: Thing = God.things.create("alvo") as Thing
	var heavy: Thing = God.things.create("pesado") as Thing
	court.put(light)
	court.put(heavy)
	var point: Event = court.send("event.ponto", { "lado": "esquerda" })
	h.assert_eq([light.weight(point), heavy.weight(point)], [0, 5], "the target weighs 0, the heavy one 5, as its mechanic")
	h.assert_eq(point.data.get("ordem"), ["pesado", "alvo"], "so the heavy one hears first, though it came second")
	_off(h)

# `"*"` in `weights` (D25, sw1:R14), as in `listens`: every event, of the content or not, that no other key names.
# The watcher of the mod writes `{ "*": 9, "event.chegada": 2 }`.
func test_a_star_in_weights_weighs_every_event_no_other_key_names(h: TestHelper) -> void:
	if not _on(h):
		return
	var watcher: Thing = God.things.create("vigia") as Thing
	h.assert_eq(watcher.weight(Event.make("event.ponto")), 9, "an event of the content it does not name weighs the `*`")
	h.assert_eq(watcher.weight(Event.make("event.saque.alto")), 9, "an heir of a family too")
	h.assert_eq(watcher.weight(Event.make("fato.de.fora")), 9, "and a fact that is no event of the content")
	h.assert_eq(watcher.weight(Event.make("event.chegada")), 2, "a key of the event's lineage wins over the `*`")
	var plain: Thing = God.things.create("pesado") as Thing
	h.assert_eq(plain.weight(Event.make("event.tick")), 0, "with no `*`, what it does not name weighs 0, as before")
	_off(h)

# What a log of a match needs: it listens to everything, `"listens": ["*"]`, and hears each fact before the others
# of the space, by `"weights": { "*": n }`, with no key for each event.
func test_a_mechanic_that_hears_everything_first_is_written_in_weights(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var light: Thing = God.things.create("alvo") as Thing
	var heavy: Thing = God.things.create("pesado") as Thing
	var watcher: Thing = God.things.create("vigia") as Thing
	court.put(light)
	court.put(heavy)
	court.put(watcher)
	var point: Event = court.send("event.ponto", { "lado": "esquerda" })
	h.assert_eq(point.data.get("ordem"), ["vigia", "pesado", "alvo"],
		"the watcher, 9 by its `*`, hears the point before the heavy one, 5, and the target, 0, though it came last")
	var arrival: Event = court.send("event.chegada", {})
	h.assert_eq(arrival.data.get("ordem"), ["vigia"], "and it hears what the others do not listen to")
	_off(h)

# A Thing hears for its mechanics as heavy as the heaviest of those that listen to the event (D26): the late one of
# the mod holds an ear that weighs the point -5, and another that listens only to the arrival, and says no weight.
func test_a_thing_weighs_as_the_heaviest_of_its_mechanics_that_listen(h: TestHelper) -> void:
	if not _on(h):
		return
	var late: Thing = God.things.create("atrasado") as Thing
	var point: Event = Event.make("event.ponto")
	h.assert_eq(late.weight(point), -5, "its only ear for the point weighs -5: the one that does not listen to it lifts nothing")
	h.assert_eq(late.weight(Event.make("event.chegada")), 0, "the arrival, its other ear hears, and says no weight: 0")
	h.assert_eq(late.weight(Event.make("event.tick")), 0, "and what nothing in it hears weighs 0")
	var guarded: Thing = God.things.create("guardado") as Thing
	h.assert_eq(guarded.weight(point), 1, "two ears for the point, 0 and 1: the heaviest, as before")
	var own: Thing = God.things.create("atrasado") as Thing
	own.data["weights"] = { "event.ponto": -9, "event.tick": 3 }
	h.assert_eq([own.weight(point), own.weight(Event.make("event.tick"))], [-5, 3],
		"its own weight counts where its `weights` names the event, beside its mechanics'")
	_off(h)

# What a `priority` above the others was in 0.17: an ear that hears after everyone, across the Things of a space.
func test_a_weight_below_zero_hears_after_the_ones_that_say_nothing(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Match = _court()
	var late: Thing = God.things.create("atrasado") as Thing
	var light: Thing = God.things.create("alvo") as Thing
	var heavy: Thing = God.things.create("pesado") as Thing
	court.put(late)
	court.put(light)
	court.put(heavy)
	var point: Event = court.send("event.ponto", { "lado": "esquerda" })
	h.assert_eq(point.data.get("ordem"), ["pesado", "alvo", "atrasado"],
		"the late one came first and hears last, -5; the heavy one, 5, first; the target, which says nothing, between them")
	_off(h)

# --- The mod ---

func _on(h: TestHelper) -> bool:
	_wipe(ROOT)
	var folder: String = ROOT + "/user/" + MOD
	_write(folder + "/module.json", JSON.stringify({ "id": MOD, "requires": ["rally"] }))
	_write(folder + "/content/things/ouvido.json", JSON.stringify([
		{ "id": "Mechanic.ouvido", "listens": ["event.ponto"], "on": ["radio.teste"] },
		{ "id": "Mechanic.porteiro", "weights": { "event.ponto": 1 }, "listens": ["event.ponto"] },
		{ "id": "Mechanic.ouvido.forte", "weights": { "event.ponto": 5 } },
		{ "id": "Mechanic.ouvido.tudo", "listens": ["*"], "weights": { "*": 9, "event.chegada": 2 } },
		{ "id": "Thing.vigia", "inside": ["tudo"] },
		{ "id": "Mechanic.ouvido.tardio", "weights": { "event.ponto": -5 } },
		{ "id": "Mechanic.outro", "listens": ["event.chegada"] },
		{ "id": "Thing.atrasado", "inside": ["tardio", "outro"] },
		{ "id": "Thing.alvo", "inside": ["ouvido"] },
		{ "id": "Thing.guardado", "inside": ["ouvido", "porteiro"] },
		{ "id": "Thing.pesado", "inside": ["forte"] },
	]))
	_write(folder + "/content/things/ouvido.gd", "\n".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"\tvar heard: Array = host.data.get(\"ouvidos\", [])",
		"\theard.append(\"%s@%s\" % [e.thing_id, e.channel])",
		"\thost.data[\"ouvidos\"] = heard",
		"\tvar order: Array = e.data.get(\"ordem\", [])",
		"\torder.append(host.thing_id)",
		"\te.data[\"ordem\"] = order",
		"",
	]))
	_write(folder + "/content/things/outro.gd", "\n".join([
		"extends Mechanic",
		"func _on_received(_e: Event) -> void:",
		"\tpass",
		"",
	]))
	_write(folder + "/content/things/porteiro.gd", "\n".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"\te.hold()",
		"",
	]))
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	_user_root = modules.user_root
	modules.user_root = ROOT + "/user"
	modules.scan_user()
	var loaded: bool = Drive.set_module(MOD)
	h.assert_true(loaded and Drive.def_errors().is_empty(), "the mod activates, on top of the rally")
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
	return thing.data.get("ouvidos", [])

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

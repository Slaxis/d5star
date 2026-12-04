# Tests for what a mechanic hears (D10b, sw1:R5): one list, `listens`, and it hears each event once, where the
# event passes first: on its Thing's own channel what is addressed to its Thing, before the space, when it may hold
# it; on the space every other; on the public channels of `on` too. A mechanic that listens writes `_on_received`,
# or the boot warns.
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
		"test_send_to_reaches_only_the_things_channel",
	]

func test_a_mechanic_hears_an_event_once_where_it_passes_first(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Table = _court()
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
	var court: Table = _court()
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

# The directed send (D10c): on the channel of the Thing it goes to, and nowhere else; nothing lands.
func test_send_to_reaches_only_the_things_channel(h: TestHelper) -> void:
	if not _on(h):
		return
	var court: Table = _court()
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
		"the Thing it goes to hears it, on its own channel; the other on the table does not")
	h.assert_eq(seen, [target.proper_name] as Array[StringName], "it never reaches the space")
	h.assert_true(sent.source == court and sent.target == target, "from the court, to the target")
	h.assert_true(target.mechanics.size() == 1, "and nothing lands: the point's rush stays out")
	_off(h)

# --- The mod ---

func _on(h: TestHelper) -> bool:
	_wipe(ROOT)
	var folder: String = ROOT + "/user/" + MOD
	_write(folder + "/module.json", JSON.stringify({ "id": MOD, "requires": ["rally"] }))
	_write(folder + "/content/things/ouvido.json", JSON.stringify([
		{ "id": "mechanic.ouvido", "listens": ["event.ponto"], "on": ["radio.teste"] },
		{ "id": "mechanic.porteiro", "priority": -1, "listens": ["event.ponto"] },
		{ "id": "thing.alvo", "inside": ["ouvido"] },
		{ "id": "thing.guardado", "inside": ["ouvido", "porteiro"] },
	]))
	_write(folder + "/content/things/ouvido.gd", "\n".join([
		"extends Mechanic",
		"func _on_received(e: Event) -> void:",
		"\tvar heard: Array = host.data.get(\"ouvidos\", [])",
		"\theard.append(\"%s@%s\" % [e.thing_id, e.channel])",
		"\thost.data[\"ouvidos\"] = heard",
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

func _court() -> Table:
	var court: Table = God.things.create("quadra") as Table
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

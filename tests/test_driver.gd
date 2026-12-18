# Tests for who drives a Thing (D42, tcs:R5): the driver it has gives one command a frame, sent to it as
# `Event.command` and heard by its state, which sees only what it accepts; one driver per Thing.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const DT := 1.0 / 60.0

func tests() -> Array:
	return [
		"test_a_thing_is_driven_by_the_driver_it_has_one_command_a_frame",
		"test_a_press_counts_once_and_a_hold_every_frame",
		"test_a_state_sees_only_what_it_accepts",
		"test_a_muted_driver_gives_an_empty_command",
		"test_two_things_have_two_drivers_and_no_command_crosses",
		"test_the_keys_driver_registers_its_keys_from_data",
		"test_the_keys_driver_reads_an_axis_a_hold_and_a_press_once",
		"test_a_pilot_that_writes_fill_and_its_own_calls_is_no_warning",
		"test_a_pilot_with_no_source_is_read_as_with_its_source",
	]

func test_a_thing_is_driven_by_the_driver_it_has_one_command_a_frame(h: TestHelper) -> void:
	var cart: Thing = God.things.create("carrinho")
	var hands: Driver = Driver.of(cart)
	h.assert_true(hands != null and hands.is_("hands"), "the cart has its driver, the hands")
	hands.hold("virar", -1.0)
	h.assert_eq(Driver.drive(cart, DT), { "virar": -1.0 }, "the command of the frame")
	Driver.drive(cart, DT)
	h.assert_eq(cart.data["comandos"], 2, "sent to the cart, once a frame, and heard by its state")
	h.assert_eq(Driver.of(God.things.create("parede")), null, "a Thing with no driver: nobody drives it")
	h.assert_eq(Driver.drive(God.things.create("parede"), DT), {}, "and its command is empty")

func test_a_press_counts_once_and_a_hold_every_frame(h: TestHelper) -> void:
	var cart: Thing = God.things.create("carrinho")
	var hands: Driver = Driver.of(cart)
	hands.press("buzina")
	hands.hold("turbo")
	h.assert_eq(Driver.drive(cart, DT), { "buzina": true, "turbo": true }, "the press and the hold")
	h.assert_eq(Driver.drive(cart, DT), { "turbo": true }, "the press is spent, the hold stays")
	hands.release("turbo")
	h.assert_eq(Driver.drive(cart, DT), {}, "released")

func test_a_state_sees_only_what_it_accepts(h: TestHelper) -> void:
	var cart: Thing = God.things.create("carrinho")
	var hands: Driver = Driver.of(cart)
	hands.hold("virar", 1.0)
	hands.hold("turbo")
	Driver.drive(cart, DT)
	h.assert_eq(cart.data["visto"], { "virar": 1.0 }, "the state accepts `virar` and `buzina`: the turbo is not seen")
	h.assert_eq(Driver.only({ "a": 1, "b": 2 }, ["b", "c"]), { "b": 2 }, "only what is accepted, and nothing more")

func test_a_muted_driver_gives_an_empty_command(h: TestHelper) -> void:
	var cart: Thing = God.things.create("carrinho")
	var hands: Driver = Driver.of(cart)
	hands.data["muted"] = true
	hands.hold("virar", 1.0)
	hands.press("buzina")
	h.assert_eq(Driver.drive(cart, DT), {}, "muted: nothing")
	h.assert_eq([cart.data["comandos"], cart.data["visto"]], [1, {}], "still sent: the state hears that nobody presses")
	hands.data["muted"] = false
	h.assert_eq(Driver.drive(cart, DT), { "virar": 1.0 }, "the press made while muted was spent; the hold stays")

func test_two_things_have_two_drivers_and_no_command_crosses(h: TestHelper) -> void:
	var one: Thing = God.things.create("carrinho")
	var other: Thing = God.things.create("carrinho")
	h.assert_true(Driver.of(one) != Driver.of(other), "a driver each, never one for all")
	Driver.of(one).hold("virar", -1.0)
	h.assert_eq([Driver.drive(one, DT), Driver.drive(other, DT)], [{ "virar": -1.0 }, {}], "one command each")
	h.assert_eq([one.data["visto"], other.data["visto"]], [{ "virar": -1.0 }, {}], "each state hears its own")

func test_the_keys_driver_registers_its_keys_from_data(h: TestHelper) -> void:
	var cart: Thing = God.things.create("carrinho_de_teclado")
	Driver.drive(cart, DT)
	h.assert_true(InputMap.has_action("virar:-") and InputMap.has_action("virar:+"), "an axis, under its two names")
	h.assert_eq(_keys("virar:-"), [KEY_LEFT], "the first key of the axis goes to -1")
	h.assert_eq(_keys("virar:+"), [KEY_RIGHT], "the second to +1")
	h.assert_eq([_keys("buzina"), _keys("turbo")], [[KEY_H], [KEY_SHIFT]], "a press and a hold under their names")

func test_the_keys_driver_reads_an_axis_a_hold_and_a_press_once(h: TestHelper) -> void:
	var cart: Thing = God.things.create("carrinho_de_teclado")
	Driver.drive(cart, DT)
	Input.action_press("virar:+")
	Input.action_press("turbo")
	Input.action_press("buzina")
	h.assert_eq(Driver.drive(cart, DT), { "virar": 1.0, "turbo": true, "buzina": true }, "the keys down")
	h.assert_eq(Driver.drive(cart, DT)["buzina"], false, "the horn still down: a press counts once")
	h.assert_eq(cart.data["visto"], { "virar": 1.0, "buzina": false }, "and the state sees what it accepts")
	Input.action_release("buzina")
	Driver.drive(cart, DT)
	Input.action_press("buzina")
	h.assert_eq(Driver.drive(cart, DT)["buzina"], true, "pressed again: once more")
	for action: String in ["virar:+", "turbo", "buzina"]:
		Input.action_release(action)

func _keys(action: String) -> Array:
	var out: Array = []
	for event: InputEvent in InputMap.action_get_events(action):
		out.append((event as InputEventKey).physical_keycode)
	return out

# A game's pilot extends Driver and writes `fill`, the hook it names open, and the calls its game makes of it; the
# boot says nothing of either. Overriding another method of the Driver is still a warning (D47, tcs:R6).
func test_a_pilot_that_writes_fill_and_its_own_calls_is_no_warning(h: TestHelper) -> void:
	var pilot := GDScript.new()
	pilot.source_code = "extends Driver\nfunc fill(_c: Dictionary, _h: Thing, _d: float) -> void:\n\tpass\nfunc seat() -> void:\n\tpass\n"
	h.assert_eq(pilot.reload(), OK, "the pilot compiles")
	var hooks := HookValidator.new()
	h.assert_eq(hooks._check("Driver.pilot", pilot), [] as Array[String], "fill is a hook, seat is its own: nothing to say")
	var bad := GDScript.new()
	bad.source_code = "extends Driver\nfunc press(_a: String) -> void:\n\tpass\n"
	h.assert_eq(bad.reload(), OK, "the other pilot compiles")
	h.assert_eq(HookValidator.new()._check("Driver.bad", bad),
		["Thing 'Driver.bad': overrides press of Driver, which is no hook"] as Array[String], "press is the Driver's own")

# An exported game compiles its scripts and keeps no source of them, the library's as the game's (D50, tcs:R8): the
# boot reads the methods each one declares from the compiled script, and says of a pilot what it says with the source.
func test_a_pilot_with_no_source_is_read_as_with_its_source(h: TestHelper) -> void:
	var pilot := _sourceless(h, "extends Driver\nfunc fill(_c: Dictionary, _h: Thing, _d: float) -> void:\n\tpass\nfunc seat() -> void:\n\tpass\n")
	var bad := _sourceless(h, "extends Driver\nfunc press(_a: String) -> void:\n\tpass\n")
	var driver: Script = bad.get_base_script()
	var source: String = driver.source_code
	driver.source_code = ""
	var exported: bool = not pilot.has_source_code() and not bad.has_source_code() and not driver.has_source_code()
	var said_of_pilot: Array[String] = HookValidator.new()._check("Driver.pilot", pilot)
	var said_of_bad: Array[String] = HookValidator.new()._check("Driver.bad", bad)
	driver.source_code = source
	h.assert_true(exported, "the pilots and the Driver keep no source, as in an exported game")
	h.assert_eq(said_of_pilot, [] as Array[String], "fill is a hook, seat is its own: nothing to say")
	h.assert_eq(said_of_bad, ["Thing 'Driver.bad': overrides press of Driver, which is no hook"] as Array[String],
		"press is still the Driver's own")

# A script compiled from `source` that then keeps none, as every script of an exported game.
func _sourceless(h: TestHelper, source: String) -> GDScript:
	var script := GDScript.new()
	script.source_code = source
	h.assert_eq(script.reload(), OK, "the script compiles")
	script.source_code = ""
	return script

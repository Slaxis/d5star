# Tests for the names in the tree (D60, SPEC 25): a Thing is its whole chain, its `__qualname__`, and its name,
# `__name__`, is unique only among its siblings; a reference is a path, its first word found by scope and the rest
# walking down the children. The Things are written by the test under user://, as a mod of the player over the rally,
# so the rally's own Things sit one module below them.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT: String = "user://test_names"
# Two drums and a cymbal: `leve` twice, under different parents; `pesado` names its sibling by its name, `banda` by a
# path. Two ends of a bar: `fim` twice, under two events.
const KIT: Array = [
	{ "id": "Thing.tambor", "som": "tum" },
	{ "id": "Thing.tambor.leve", "peso": 1 },
	{ "id": "Thing.tambor.pesado", "peso": 3, "has": ["leve"] },
	{ "id": "Thing.prato", "som": "tsss" },
	{ "id": "Thing.prato.leve", "peso": 2 },
	{ "id": "Thing.banda", "has": ["prato.leve"] },
	{ "id": "Thing.ouvinte", "listens": ["compasso.fim"] },
	{ "id": "Thing.ouvinte.todos", "listens": ["fim"] },
	{ "id": "Event.compasso" },
	{ "id": "Event.compasso.fim" },
	{ "id": "Event.musica" },
	{ "id": "Event.musica.fim" },
]

func tests() -> Array:
	return [
		"test_two_things_of_one_name_live_under_different_parents",
		"test_a_thing_knows_its_name_its_qualname_its_base_and_its_mro",
		"test_a_path_finds_its_first_word_by_scope_and_walks_down",
		"test_a_sibling_wins_over_a_thing_far_away",
		"test_a_path_counts_only_when_it_reaches_its_end",
		"test_the_things_of_a_mod_do_not_make_the_base_ambiguous",
		"test_two_candidates_at_the_same_distance_stop_the_boot_and_are_named",
		"test_a_dunder_written_in_content_stops_the_boot",
		"test_a_table_keeps_the_name_and_tells_apart_only_the_repeated",
		"test_family_gives_whole_chains",
		"test_a_listener_of_a_path_hears_only_that_event",
		"test_a_repeated_name_takes_the_script_of_its_path",
	]

func test_two_things_of_one_name_live_under_different_parents(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	h.assert_true(_boot(h) and God.boot_errors().is_empty(), "the rally boots with two leves: %s" % [God.boot_errors()])
	var drum: Thing = God.things.create("Thing.tambor.leve")
	var cymbal: Thing = God.things.create("Thing.prato.leve")
	h.assert_eq([drum.attr("peso") if drum != null else null, cymbal.attr("peso") if cymbal != null else null], [1.0, 2.0],
		"each is made by its qualname, with its own data")
	h.assert_eq([drum.attr("som") if drum != null else null, cymbal.attr("som") if cymbal != null else null], ["tum", "tsss"],
		"and inherits from its own parent")
	h.assert_true(God.things.create("leve") == null, "the name alone, from no Thing, is two: it makes nothing")
	_back(h)

func test_a_thing_knows_its_name_its_qualname_its_base_and_its_mro(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	var drum: Thing = God.things.create("tambor.leve")
	h.assert_eq([drum.__name__, drum.__qualname__, drum.__base__] if drum != null else [], ["leve", "Thing.tambor.leve", "Thing.tambor"],
		"its name, its whole chain as written, and what it inherits")
	h.assert_eq(drum.__mro__ if drum != null else [], ["Thing.tambor.leve", "Thing.tambor", "thing"] as Array[String],
		"its chain up to the native, as Python's __mro__")
	h.assert_eq(drum.__module__ if drum != null else "", "rally", "and the module that wrote it")
	h.assert_true(drum != null and drum.is_(&"leve") and drum.is_(&"tambor") and drum.is_(&"Thing.tambor") and not drum.is_(&"prato.leve"),
		"is_ reads a name, and a path only for the chain it ends")
	_back(h)

func test_a_path_finds_its_first_word_by_scope_and_walks_down(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	var band: Thing = God.things.create("banda")
	var inside: Array[Thing] = band.has_(&"leve") if band != null else [] as Array[Thing]
	h.assert_eq(inside.map(func(one: Thing) -> String: return one.__qualname__), ["Thing.prato.leve"],
		"the band has the cymbal's leve, by the path prato.leve")
	h.assert_eq(God.things.qualname("prato.leve"), "Thing.prato.leve", "and the path finds it from anywhere")
	_back(h)

func test_a_sibling_wins_over_a_thing_far_away(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	var heavy: Thing = God.things.create("tambor.pesado")
	var inside: Array[Thing] = heavy.has_(&"leve") if heavy != null else [] as Array[Thing]
	h.assert_eq(inside.map(func(one: Thing) -> String: return one.__qualname__), ["Thing.tambor.leve"],
		"the heavy drum's leve is its sibling, with no error, though the cymbal has one too")
	h.assert_eq(God.things.create("leve", "thing.prato.qualquer").__qualname__ if God.things.create("leve", "thing.prato.qualquer") != null else "",
		"Thing.prato.leve", "and from the cymbal's side, the cymbal's")
	_back(h)

func test_a_path_counts_only_when_it_reaches_its_end(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	h.assert_eq([God.things.qualname("tambor.leve"), God.things.qualname("banda.leve")], ["Thing.tambor.leve", "banda.leve"],
		"tambor.leve walks down to a Thing; banda.leve does not, and finds none")
	_back(h)

func test_the_things_of_a_mod_do_not_make_the_base_ambiguous(h: TestHelper) -> void:
	_mod("kit.json", KIT + [{ "id": "Thing.prato.bola", "peso": 5 }])
	var loaded: bool = _boot(h)
	h.assert_true(loaded and God.boot_errors().is_empty(), "the rally boots with a second bola in the mod: %s" % [God.boot_errors()])
	h.assert_eq(Content.written(Content.resolve("bola", "thing.raquete")), "Thing.bola",
		"from a Thing of the game, bola is the game's ball: the mod sits a module above")
	var made: Thing = God.things.create("bola")
	h.assert_eq(made.__qualname__ if made != null else "", "Thing.prato.bola", "from no Thing, the scope starts at the active layer, the mod's")
	_back(h)

func test_two_candidates_at_the_same_distance_stop_the_boot_and_are_named(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_mod("palco/palco.json", [{ "id": "Thing.palco", "has": ["leve"] }])
	_boot(h)
	var skipped: Array[Dictionary] = Drive.skipped_mods()
	h.assert_eq(skipped.map(func(one: Dictionary) -> String: return String(one["path"]).get_file()), ["palco"],
		"the mod whose stage names a leve it cannot tell apart is left out, and the game boots")
	var reasons: Array = skipped[0]["reasons"] if not skipped.is_empty() else []
	h.assert_true(reasons.size() == 1 and String(reasons[0]).contains("'Thing.prato.leve' or 'Thing.tambor.leve'"),
		"saying both: %s" % [reasons])
	_back(h)

func test_a_dunder_written_in_content_stops_the_boot(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_mod("falso/falso.json", [{ "id": "Thing.falso", "__name__": "verdadeiro" }])
	_boot(h)
	var skipped: Array[Dictionary] = Drive.skipped_mods()
	var reasons: Array = skipped[0]["reasons"] if not skipped.is_empty() else []
	h.assert_true(skipped.size() == 1 and String(reasons[0]).contains("'__name__': a name written __x__ is the engine's"),
		"a name of the engine written in content leaves its mod out: %s" % [reasons])
	_back(h)

func test_a_table_keeps_the_name_and_tells_apart_only_the_repeated(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	var things: KindDef = Drive.def("thing") as KindDef
	var keys: Array[String] = things.ids() if things != null else [] as Array[String]
	h.assert_true(keys.has("tambor.leve") and keys.has("prato.leve") and not keys.has("leve"),
		"the two leves are told apart by their parents: %s" % [keys])
	h.assert_true(keys.has("pesado") and keys.has("bola"), "and every other Thing keeps its name")
	h.assert_eq([things.qualname_of("tambor.leve"), things.get_thing("Thing.prato.leve").get("peso")] if things != null else [],
		["thing.tambor.leve", 2.0], "a key finds its qualname, and a qualname its row")
	_back(h)

func test_family_gives_whole_chains(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	h.assert_eq(God.things.family("tambor"), [&"Thing.tambor", &"Thing.tambor.leve", &"Thing.tambor.pesado"] as Array[StringName],
		"the family of the drum, each by its qualname")
	_back(h)

func test_a_listener_of_a_path_hears_only_that_event(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_boot(h)
	var one: Thing = God.things.create("ouvinte")
	var all: Thing = God.things.create("ouvinte.todos")
	var bar: Event = Event.make("compasso.fim")
	var song: Event = Event.make("musica.fim")
	h.assert_eq([bar.__qualname__, song.__qualname__], ["Event.compasso.fim", "Event.musica.fim"], "each end knows who it is")
	h.assert_eq([one.listens_to(bar), one.listens_to(song)], [true, false], "compasso.fim hears only the end of the bar")
	h.assert_eq([all.listens_to(bar), all.listens_to(song)], [true, true], "and fim hears every end")
	_back(h)

func test_a_repeated_name_takes_the_script_of_its_path(h: TestHelper) -> void:
	_mod("kit.json", KIT)
	_write(ROOT + "/user/rally/content/things/prato.leve.gd", "extends Thing\nfunc som() -> String:\n\treturn \"prato leve\"\n")
	_boot(h)
	var cymbal: Thing = God.things.create("prato.leve")
	var drum: Thing = God.things.create("tambor.leve")
	h.assert_true(cymbal != null and cymbal.has_method("som") and cymbal.call("som") == "prato leve",
		"the cymbal's leve is born from prato.leve.gd")
	h.assert_true(drum != null and not drum.has_method("som"), "and the drum's, with no file of its path, from its ancestors'")
	_back(h)

# --- The mod of the player ---

func _mod(file: String, things: Array) -> void:
	_write(ROOT + "/user/rally/content/things/" + file, JSON.stringify(things))

var _user_root: String = ""

func _boot(_h: TestHelper) -> bool:
	# The listeners of the kit hear by a script of their own, as a game's do.
	_write(ROOT + "/user/rally/content/things/ouvinte.gd", "extends Thing\nfunc _on_received(_e: Event) -> void:\n\tpass\n")
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	_user_root = modules.user_root
	modules.user_root = ROOT + "/user"
	modules.scan_user()
	return Drive.set_module("rally")

func _back(h: TestHelper) -> void:
	var modules: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	modules.user_root = _user_root
	modules.scan_user()
	_wipe(ROOT)
	h.assert_true(Drive.set_module("rally"), "the rally is back")

func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _wipe(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	for sub: String in dir.get_directories():
		_wipe(path + "/" + sub)
	for file: String in dir.get_files():
		DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)

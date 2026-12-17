# Tests for the threads (D28, pf:R22): the content is compiled at the boot and only read after it, so a Thing is made
# and an event is sent on any thread, and a match played on a thread apart is the match played on the main one.
#
# The catalog compiles when the module activates, after the validation: each type, each prototype, each lineage, the
# definition of each event, the species and the names. Its tables close, and nobody writes them again; an id the
# content does not write is kept in a table apart, under a lock. The definition of an event is shared by every time
# the event happens, on any thread, so it is frozen: it takes no Thing and loses none.
#
# What stays the game's: one tree of Things is played by one thread at a time. Each match here is a tree of its own.
#
# A race does not fail every time it is run: `stress` on the command line plays the matches at once many times over.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const MODULE: String = "rally"
const SEEDS: Array[int] = [1, 2, 3]
const TURNS: int = 600
const ROUNDS: int = 3
const STRESS: int = 50
const KEPT: String = "res://addons/d5star/tests/match.json"
const PARTIDA: String = "res://addons/d5star/tests/game/modules/rally/scene/quadra/partida.gd"

func tests() -> Array:
	return [
		"test_after_the_boot_a_match_writes_no_table_of_the_content",
		"test_a_match_in_a_thread_is_the_match_on_the_main_thread",
		"test_matches_played_at_once_are_the_matches_played_one_by_one",
		"test_the_main_thread_and_a_thread_play_at_once",
		"test_a_definition_takes_no_thing_after_the_boot",
		"test_an_id_out_of_the_content_is_kept_apart",
		"test_a_new_mark_is_warned_once_across_threads",
	]

# The boot compiled all the match asks of the content: played whole, it brings no key late to a table.
func test_after_the_boot_a_match_writes_no_table_of_the_content(h: TestHelper) -> void:
	Drive.set_module(MODULE)
	var catalog: ThingCatalog = God.things.catalog()
	h.assert_eq(catalog.late_keys(), [], "the boot leaves no table with a key apart")
	var score: Dictionary = _play(load(PARTIDA) as Script, SEEDS[0])
	h.assert_true(int(score["embalos"]) > 0, "a match is played, with its effects: %s" % score)
	var of_content: Array = []
	for key: Variant in catalog.late_keys() + Thing.late_names():
		if catalog.resolve_type(String(key)) != null:
			of_content.append(key)
	h.assert_eq(of_content, [], "the match asked nothing of the content that the boot did not compile")
	h.assert_eq(Species.late_species(), [], "nor a species")

# The same seed, on a thread apart, plays the same match: the one of the main thread, and the one kept.
func test_a_match_in_a_thread_is_the_match_on_the_main_thread(h: TestHelper) -> void:
	Drive.set_module(MODULE)
	var game: Script = load(PARTIDA) as Script
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	for match_seed: int in SEEDS:
		var here: Dictionary = _play(game, match_seed)
		var box: Array = [{}]
		var task: int = WorkerThreadPool.add_task(_play_in.bind(box, 0, game, match_seed))
		WorkerThreadPool.wait_for_task_completion(task)
		h.assert_eq(box[0], here, "seed %d: on a thread, the match of the main thread" % match_seed)
		if kept is Dictionary:
			h.assert_eq(box[0], _ints((kept as Dictionary).get("%s/%d" % [MODULE, match_seed], {})), "seed %d: and the one kept" % match_seed)

# Several matches at once, each on its thread, each a tree of its own, from a module just read, with nothing asked
# of the content yet: each is the match kept. Before the content was compiled, the first to ask filled the tables,
# and here every thread is the first.
func test_matches_played_at_once_are_the_matches_played_one_by_one(h: TestHelper) -> void:
	var game: Script = load(PARTIDA) as Script
	var seeds: Array[int] = [1, 2, 3, 1, 2, 3]
	var kept: Array = _kept(seeds)
	var rounds: int = STRESS if OS.get_cmdline_user_args().has("stress") else ROUNDS
	var wrong: int = 0
	for _round: int in rounds:
		Drive.set_module(MODULE)
		var box: Array = []
		box.resize(seeds.size())
		var tasks: Array[int] = []
		for n: int in seeds.size():
			tasks.append(WorkerThreadPool.add_task(_play_in.bind(box, n, game, seeds[n])))
		for task: int in tasks:
			WorkerThreadPool.wait_for_task_completion(task)
		if box != kept:
			wrong += 1
	h.assert_eq(wrong, 0, "%d rounds of %d matches at once, the module just read: every one as kept" % [rounds, seeds.size()])

# The case of a game that composes on a thread while its stage plays: the main thread plays too, at the same time,
# from a module just read.
func test_the_main_thread_and_a_thread_play_at_once(h: TestHelper) -> void:
	var game: Script = load(PARTIDA) as Script
	var kept: Array = _kept([1, 2])
	var rounds: int = STRESS if OS.get_cmdline_user_args().has("stress") else ROUNDS
	var wrong: int = 0
	for _round: int in rounds:
		Drive.set_module(MODULE)
		var box: Array = [{}]
		var task: int = WorkerThreadPool.add_task(_play_in.bind(box, 0, game, 2))
		var here: Dictionary = _play(game, 1)
		WorkerThreadPool.wait_for_task_completion(task)
		if here != kept[0] or box[0] != kept[1]:
			wrong += 1
	h.assert_eq(wrong, 0, "%d rounds: the match of the main thread and the one of the thread, each as kept" % rounds)

# The definition of an event is one Thing for every time the event happens, on every thread: it is as the content
# wrote it, and `add` and `remove` on it are refused and said.
func test_a_definition_takes_no_thing_after_the_boot(h: TestHelper) -> void:
	Drive.set_module(MODULE)
	var point: Thing = Event.make("ponto").definition()
	h.assert_true(point != null, "the point has a definition")
	var had: Array[Thing] = point.has_()
	h.assert_true(not point.add(Thing.new()), "it takes no Thing")
	if not had.is_empty():
		point.remove(had[0])
	h.assert_eq(point.has_(), had, "and loses none")
	var extra := Effect.new()
	extra.data = { "mods": { "weight": "+1" } }
	h.assert_true(not point.add(extra) and point.is_().is_empty(), "nor an effect")
	h.assert_true(is_same(Event.make("ponto").definition(), point), "every point shares it")
	var racket: Thing = God.things.create("esquerda") as Thing
	h.assert_true(not racket.add(point), "and it goes in no Thing")

# An id no module wrote is worked out once and kept apart, under the lock; the tables of the boot stay as they were.
func test_an_id_out_of_the_content_is_kept_apart(h: TestHelper) -> void:
	Drive.set_module(MODULE)
	var catalog: ThingCatalog = God.things.catalog()
	var before: int = catalog.late()
	var chain: Array[StringName] = catalog.lineage("coisa_que_ninguem_escreveu")
	h.assert_eq(chain, [&"coisa_que_ninguem_escreveu"] as Array[StringName], "an id of no module is only its name")
	h.assert_eq(catalog.late(), before + 1, "kept apart")
	h.assert_true(is_same(catalog.lineage("coisa_que_ninguem_escreveu"), chain), "and found there the next time")
	h.assert_eq(catalog.late(), before + 1, "with nothing more kept")
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_true(not ball.is_(&"nome_que_ninguem_escreveu"), "a name of no module is asked")
	h.assert_true(Thing.late_names().has(&"nome_que_ninguem_escreveu"), "and kept apart too")
	Drive.set_module(MODULE)
	h.assert_eq(catalog.late(), 0, "the module read again, the tables apart are empty")

# A mark an event does not declare is warned of once, whichever thread sends it first.
func test_a_new_mark_is_warned_once_across_threads(h: TestHelper) -> void:
	Drive.set_module(MODULE)
	var mark: String = "marca_%d" % Time.get_ticks_usec()
	var box: Array = []
	box.resize(6)
	var tasks: Array[int] = []
	for n: int in box.size():
		tasks.append(WorkerThreadPool.add_task(_warn_in.bind(box, n, mark)))
	for task: int in tasks:
		WorkerThreadPool.wait_for_task_completion(task)
	var lines: Array = []
	for said: Array in box:
		lines.append_array(said)
	h.assert_eq(lines, ["Event 'posicao': the mark '%s' is not declared in its species" % mark], "six threads send it at once, one line is said")

func _play(game: Script, match_seed: int) -> Dictionary:
	var played: RefCounted = game.new()
	played.start(match_seed)
	played.play(TURNS)
	return played.score()

func _play_in(box: Array, at: int, game: Script, match_seed: int) -> void:
	box[at] = _play(game, match_seed)

func _warn_in(box: Array, at: int, mark: String) -> void:
	var sent := Event.new()
	sent.__qualname__ = "posicao"
	sent.data = { mark: 1 }
	box[at] = Event.warn_marks("posicao", sent)

# The matches kept, of these seeds, in this order.
func _kept(seeds: Array[int]) -> Array:
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(KEPT))
	var out: Array = []
	for match_seed: int in seeds:
		out.append(_ints((kept as Dictionary).get("%s/%d" % [MODULE, match_seed], {})) if kept is Dictionary else {})
	return out

# JSON reads every number as a float.
func _ints(score: Variant) -> Dictionary:
	var out: Dictionary = {}
	if score is Dictionary:
		for key: Variant in (score as Dictionary):
			out[key] = int((score as Dictionary)[key])
	return out

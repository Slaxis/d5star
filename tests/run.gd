# The runner of the library's suites, in the D5Star Demo: it loads each suite, runs each test through a helper,
# prints a PASS or FAIL line for each, and exits 0 when all passed, 1 when not. It came from Scrap Tribes (T16).
#
#   python tools/host.py --run res://addons/d5star/tests/run.tscn
#   python tools/host.py --run res://addons/d5star/tests/run.tscn only=merge
#   python tools/host.py --run res://addons/d5star/tests/run.tscn record      the match by seed, kept again
#
# With `only=`, it runs only the suites whose file name holds that word. It runs as a scene, never with
# `--script`: a script run starts before the autoloads, and a suite that names Drive or God does not compile.
#
# Nothing in tests/ declares a `class_name`: the folder is behind a `.gdignore`, so its classes never reach the
# global registry. Each suite preloads the helper instead.
extends Node

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const MODULE: String = "rally"
const SUITES: Array[String] = [
	"res://addons/d5star/tests/test_rally.gd",
	"res://addons/d5star/tests/test_modules.gd",
	"res://addons/d5star/tests/test_merge.gd",
	"res://addons/d5star/tests/test_defs.gd",
	"res://addons/d5star/tests/test_names.gd",
	"res://addons/d5star/tests/test_mod.gd",
	"res://addons/d5star/tests/test_broken_mod.gd",
	"res://addons/d5star/tests/test_layers.gd",
	"res://addons/d5star/tests/test_save.gd",
	"res://addons/d5star/tests/test_guide.gd",
	"res://addons/d5star/tests/test_channel.gd",
	"res://addons/d5star/tests/test_host.gd",
	"res://addons/d5star/tests/test_universe.gd",
	"res://addons/d5star/tests/test_species.gd",
	"res://addons/d5star/tests/test_common.gd",
	"res://addons/d5star/tests/test_listens.gd",
	"res://addons/d5star/tests/test_thing_methods.gd",
	"res://addons/d5star/tests/test_threads.gd",
	"res://addons/d5star/tests/test_star.gd",
	"res://addons/d5star/tests/test_paths.gd",
	"res://addons/d5star/tests/test_driver.gd",
	"res://addons/d5star/tests/test_flow.gd",
	"res://addons/d5star/tests/test_dialog.gd",
]

func _ready() -> void:
	if not Drive.set_module(MODULE):
		print("✗ the module %s does not activate: the suites would have no content" % MODULE)
		get_tree().quit(1)
		return
	# One frame first: inside _ready the tree is still building its children.
	await get_tree().process_frame
	_run()

func _run() -> void:
	var t0: int = Time.get_ticks_msec()
	var passed: int = 0
	var failed: int = 0
	var failed_names: Array[String] = []
	var only: String = ""
	for word: String in OS.get_cmdline_user_args():
		if word.begins_with("only="):
			only = word.substr(5)
	for suite_path: String in SUITES:
		var suite_label: String = suite_path.get_file().get_basename()
		if only != "" and not suite_label.contains(only):
			continue
		var suite_script: Script = load(suite_path) as Script
		# A script with a parse error still loads, but cannot be instantiated.
		if suite_script == null or not suite_script.can_instantiate():
			print("\n[%s]\n  ✗ could not load suite (parse error?)" % suite_label)
			failed += 1
			failed_names.append(suite_label)
			continue
		var suite: Object = suite_script.new()
		print("\n[%s]" % suite_label)
		for test_name: String in (suite.tests() as Array):
			var helper := TestHelper.new()
			# A test that waits for frames (the Flow's, D53) is awaited; the others return at once.
			await suite.call(test_name, helper)
			# GDScript has no exceptions: a runtime error ends the test with nothing recorded, so a test that
			# asserted nothing counts as a failure.
			if helper.checks() == 0:
				failed += 1
				failed_names.append("%s::%s" % [suite_label, test_name])
				print("  ✗ %s\n      · asserted nothing — runtime error?" % test_name)
			elif helper.has_failures():
				failed += 1
				failed_names.append("%s::%s" % [suite_label, test_name])
				print("  ✗ %s" % test_name)
				for f: String in helper.failures():
					print("      · %s" % f)
			else:
				passed += 1
				print("  ✓ %s" % test_name)
		# A suite may leave another module active; the next starts from the demo's.
		Drive.set_module(MODULE)
	print("\n———————————————————————")
	print("%d passed · %d failed · %d ms" % [passed, failed, Time.get_ticks_msec() - t0])
	if failed > 0:
		print("\nFailed:")
		for name: String in failed_names:
			print("  - %s" % name)
	get_tree().quit(0 if failed == 0 else 1)

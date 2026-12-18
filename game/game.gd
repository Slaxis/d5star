# Game entrypoint: activate the module the command line names, or the first one,
# stop if any of its Things has no Def to hold it, load rules, make and start the
# universe the rules name (D11b), hand the active Flow to a Flow runtime that
# survives scene swaps. It is a Node: what a game shows is its scenes' (D11b,
# "Pq game.gd é Node2D?").
extends Node
class_name Game

const MODULE_ARG: String = "module="
## The seed of the universe on the command line, `-- seed=7`; the clock when
## it says none.
const SEED_ARG: String = "seed="

var _flow: Flow = null

# The module to open: the one `-- module=<id>` names on the command line, or the
# first by the `order` of its module.json. Empty when there is none.
static func pick_module(modules: Array[ModuleInfo], args: PackedStringArray) -> String:
	for arg: String in args:
		if arg.begins_with(MODULE_ARG):
			return arg.substr(MODULE_ARG.length()).strip_edges().to_lower()
	return modules[0].id if not modules.is_empty() else ""

# The seed the command line names, or the clock.
static func pick_seed(args: PackedStringArray) -> int:
	for arg: String in args:
		if arg.begins_with(SEED_ARG) and arg.substr(SEED_ARG.length()).strip_edges().is_valid_int():
			return int(arg.substr(SEED_ARG.length()).strip_edges())
	return int(Time.get_unix_time_from_system())

# What is wrong with the universe a game names, `id`: "" when it is a Thing
# heir of `universe`, or when the game names none.
static func universe_error(id: String) -> String:
	if id == "":
		return ""
	var chain: Array[StringName] = God.things.lineage(id)
	var root: String = String(chain.back()) if not chain.is_empty() else ""
	if not Drive.is_native(root):
		return "The universe '%s' is no Thing of the module." % id
	if not Validator.extends_script(Drive.script_by_id(root), Universe):
		return "The universe '%s' is no heir of 'Universe': its chain ends in '%s'." % [id, root]
	return ""

# Makes the universe `id` and starts it with `match_seed`: it sends `started`,
# the boot of the module. Null when it is no universe.
static func open_universe(id: String, match_seed: int) -> Universe:
	var made: Universe = God.things.create(id) as Universe
	if made != null:
		made.start(match_seed)
	return made

func _ready() -> void:
	var modules: Array[ModuleInfo] = Drive.list_modules()
	if modules.is_empty():
		_boot_error("No modules found under game/modules/.")
		return
	var module_id: String = pick_module(modules, OS.get_cmdline_user_args())
	if not Drive.set_module(module_id):
		var ids: Array[String] = []
		for info: ModuleInfo in modules:
			ids.append(info.id)
		_boot_error("Failed to activate module: " + module_id + "
Modules: " + ", ".join(ids))
		return
	var lost: Array[String] = God.boot_errors()
	if not lost.is_empty():
		_boot_error("The content is broken: Things with no Def to hold them, or ids that point to nothing:\n" + "\n".join(lost))
		return
	var the_rules: Codex = God.rules.current()
	if not the_rules.is_valid():
		_boot_error("Invalid rules — check content/system/game.json in module '" + module_id + "'.")
		return
	var named: String = the_rules.get_universe()
	var wrong: String = universe_error(named)
	if wrong != "":
		_boot_error(wrong)
		return
	if named != "":
		The.universe = open_universe(named, pick_seed(OS.get_cmdline_user_args()))
		if The.universe == null:
			_boot_error("The universe '%s' could not be made." % named)
			return
	# The flows of screens are Things of the Def `flow`, which D5Star infers.
	var flow_id: String = the_rules.get_flow()
	var flows: KindDef = God.things.def("Flow") as KindDef
	var flow_data: Dictionary = flows.get_thing(flow_id) if flows != null else {}
	if flow_data.is_empty():
		_boot_error("Flow '" + flow_id + "' not found — no Thing of the module with \"def\": \"flow\" has that id.")
		return
	# Flow lives as a child of the SceneTree root so it survives the
	# change_scene_to_packed calls it issues to swap screens; otherwise
	# Game (which IS the boot scene) would take Flow down with it on
	# the first transition.
	_flow = Flow.new()
	_flow.name = "FlowRuntime"
	# "$exit" ends the flow, and the boot layer is what decides what that
	# means. Game IS the boot scene and starts exactly one flow, so there is no
	# parent scope to hand control back to: a finished flow is a finished
	# application.
	#
	# DECLARED, not listened for. Connecting to `flow_finished` here looks
	# right and does nothing: the line below hands the tree a new scene on the
	# first transition, which frees Game, and a signal whose target has been
	# freed reaches nobody. Flow is the node built to survive that, so Flow is
	# the one that carries the policy out.
	_flow.quit_on_finish = true
	get_tree().root.add_child.call_deferred(_flow)
	_flow.start.call_deferred(flow_data)

# R8 — show a visible error screen instead of a blank window on boot failure.
func _boot_error(message: String) -> void:
	Log.log(self, "error", "Boot: " + message)
	var layer: CanvasLayer = CanvasLayer.new()
	var bg: ColorRect = ColorRect.new()
	bg.color = Color(0.08, 0.05, 0.06)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	layer.add_child(bg)
	var label: Label = Label.new()
	var title: String = String(ProjectSettings.get_setting("application/config/name", "d5star"))
	label.text = title + " — boot failed\n\n" + message
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.55))
	layer.add_child(label)
	add_child(layer)

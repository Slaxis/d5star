# Flow runtime — drives the player through a sequence of Scenes.
# Loads the JSON declaration (a Thing of the Def `flow`), instantiates each
# step's scene_file via God.media.scene(), validates that the required
# Snapshots exist in The.board before entering, and routes
# `transition_requested` signals against the step's transitions map.
#
# Reserved transition targets:
#  "$exit" — end the flow (emits `flow_finished`). The boot layer declares
#            what that means by setting `quit_on_finish` BEFORE start();
#            Flow is what carries it out, because the boot scene is gone by
#            then — the first change_scene_to_packed frees it, and a signal
#            connected to a freed node reaches nobody.
#
# Flow lives as a child of get_tree().root so it survives the
# change_scene_to_packed calls it issues to swap screens.
#
# The transition (D53, tcs:R9): every swap goes behind a cover the Flow keeps in
# front of everything, the HUD too (a CanvasLayer on top, with a TextureRect over
# the whole screen that holds the mouse while it covers). The Transition of the
# swap closes it, the scene swaps in a frame of its own, never inside the
# physics step that asked for it (a `go()` from a `body_entered` once took an
# exported game down), and the Transition opens it on the next scene. The flow
# names its transition, `"transition": "curtain"`, the fade when it names none;
# an exit may ask for another, `"won": { "to": "map", "with": "eye" }`, next to
# the plain `"won": "map"`. A `go()` that comes while a swap is under way is
# ignored, as before: the scene that asked is on its way out. What a scene keeps across the swap it keeps itself, as a
# Record in `The` (`_on_exit`), never the Flow.
class_name Flow
extends Node

const EXIT_TARGET: String = "$exit"
## The keys of an exit written as a dictionary, and of the flow's own transition.
const TO := "to"
const WITH := "with"
const TRANSITION := "transition"
## The layer of the cover: above every layer a game draws.
const COVER_LAYER := 128

signal flow_finished

## What "$exit" means. The boot layer sets it before `start()`: true when the
## flow is the whole application, false when something outside is waiting to
## take control back. Either way `flow_finished` still fires first, so a live
## listener can act before the tree goes down.
var quit_on_finish: bool = false

var _flow_data: Dictionary = {}
var _steps_by_id: Dictionary = {}    # step_id -> step Dictionary
var _current_step: Dictionary = {}
var _current_scene_instance: Node = null
var _transitioning: bool = false
var _transition: String = Transition.DEFAULT
var _transitions: Dictionary = {}    # name -> Transition, made once
var _cover_layer: CanvasLayer = null
## The cover in front of everything; its Transition draws it (D53).
var cover: TextureRect = null

func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_cover_layer = CanvasLayer.new()
	_cover_layer.name = "Cover"
	_cover_layer.layer = COVER_LAYER
	cover = TextureRect.new()
	cover.name = "Cover"
	cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	cover.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cover.stretch_mode = TextureRect.STRETCH_SCALE
	cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cover.visible = false
	_cover_layer.add_child(cover)
	add_child(_cover_layer)

func start(flow_data: Dictionary) -> void:
	_flow_data = flow_data
	_steps_by_id.clear()
	var steps: Variant = _flow_data.get("steps", [])
	if steps is Array:
		for step: Variant in (steps as Array):
			if step is Dictionary:
				var sid: String = String((step as Dictionary).get("id", ""))
				if sid != "":
					_steps_by_id[sid] = step
	_transition = String(_flow_data.get(TRANSITION, Transition.DEFAULT))
	var entry: String = String(_flow_data.get("entry", ""))
	if entry == "":
		Log.log(self, "error", "Flow.start: flow has no `entry` step.")
		return
	# The first scene opens out of the cover too: the game starts shut.
	var first: Transition = transition_of(_transition)
	if first != null:
		first.dress(cover)
		await first.move(cover, 1.0, 0.0)
	_goto(entry)

## The Transition named `name`, made once; the flow's own for "". Null, with an
## error, for a name no Thing of the def `transition` has.
func transition_of(name: String) -> Transition:
	var key: String = name if name != "" else _transition
	if _transitions.has(key):
		return _transitions[key]
	var made: Transition = God.things.create(key) as Transition
	if made == null:
		Log.log(self, "error", "Flow: transition '%s' is no Thing of the def `transition`." % key)
	_transitions[key] = made
	return made

func _goto(step_id: String, chosen: String = "") -> void:
	if not _steps_by_id.has(step_id):
		Log.log(self, "error", "Flow: unknown step '%s'" % step_id)
		return
	var step: Dictionary = _steps_by_id[step_id]
	if not _validate_consumes(step):
		return
	_transitioning = true
	var tree: SceneTree = get_tree()
	var transition: Transition = transition_of(chosen)
	if transition != null and _current_scene_instance != null:
		await transition.close(cover)
	# The swap is never inside the physics step that asked for it: a `go()` from
	# a `body_entered` waits for the next frame of the process.
	await tree.process_frame

	if _current_scene_instance != null and is_instance_valid(_current_scene_instance):
		if _current_scene_instance.has_method("_on_exit"):
			_current_scene_instance.call("_on_exit", The.board)
		if _current_scene_instance.has_signal("transition_requested"):
			var sig: Signal = _current_scene_instance.transition_requested
			if sig.is_connected(_on_transition_requested):
				sig.disconnect(_on_transition_requested)

	var scene_file: String = String(step.get("scene_file", ""))
	var packed: PackedScene = God.media.scene(scene_file)
	if packed == null:
		Log.log(self, "error", "Flow: scene_file '%s' not found for step '%s'." % [scene_file, step_id])
		await _done(transition)
		return

	_current_step = step
	_current_scene_instance = await _swap(packed)
	if _current_scene_instance == null:
		Log.log(self, "error", "Flow: change_scene_to_packed produced null current_scene for step '%s'." % step_id)
		await _done(transition)
		return

	# Inject the brain metadata if the new instance is a Scene adapter.
	if "scene_flow" in _current_scene_instance:
		_current_scene_instance.scene_flow.flow_step = step
		_current_scene_instance.scene_flow.flow_id = step_id

	if _current_scene_instance.has_signal("transition_requested"):
		_current_scene_instance.transition_requested.connect(_on_transition_requested)

	if _current_scene_instance.has_method("_on_enter"):
		_current_scene_instance.call("_on_enter", The.board)

	await _done(transition)

## Puts `packed` in the place of the scene on screen and returns it, once its
## `_ready` has run: the tree's current scene. Called behind the cover, in a
## frame of the process, never of physics.
func _swap(packed: PackedScene) -> Node:
	var tree: SceneTree = get_tree()
	tree.change_scene_to_packed(packed)
	# Wait for the swap to take effect (change_scene_to_packed is
	# deferred internally) and for the new scene's _ready to run.
	await tree.process_frame
	await tree.process_frame
	return tree.current_scene

# The cover opens on the scene, and the swap is over.
func _done(transition: Transition) -> void:
	if transition != null:
		await transition.open(cover)
	_transitioning = false

func _validate_consumes(step: Dictionary) -> bool:
	var needs: Variant = step.get("consumes", [])
	if not needs is Array:
		return true
	for key: Variant in (needs as Array):
		var key_str: String = String(key)
		if not The.board.has(key_str):
			Log.log(self, "error",
				"Flow: step '%s' requires Record '%s' which is not on the board."
				% [step.get("id", "?"), key_str])
			return false
	return true

func _on_transition_requested(transition_name: String) -> void:
	if _transitioning:
		return
	var trans: Variant = _current_step.get("transitions", {})
	if not trans is Dictionary:
		Log.log(self, "warning",
			"Flow: step '%s' has no transitions table." % _current_step.get("id", "?"))
		return
	var exit: Variant = (trans as Dictionary).get(transition_name, "")
	var target: String = String((exit as Dictionary).get(TO, "")) if exit is Dictionary else String(exit)
	var chosen: String = String((exit as Dictionary).get(WITH, "")) if exit is Dictionary else ""
	if target == "":
		Log.log(self, "warning",
			"Flow: step '%s' has no transition '%s'."
			% [_current_step.get("id", "?"), transition_name])
		return
	if target == EXIT_TARGET:
		flow_finished.emit()
		if quit_on_finish:
			Log.log(self, "info", "Flow: reached $exit — quitting.")
			get_tree().quit()
		return
	_goto(target, chosen)

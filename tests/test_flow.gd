# Tests for the transition of the Flow (D53, tcs:R9): every swap goes behind a cover the Flow keeps in front of
# everything; the Transition of the swap closes it, the scene swaps in a frame of the process, never inside the
# physics step that asked, and the Transition opens it. The fade when nothing is written; the flow and each exit may
# choose another; a module brings its own, as data or with a script.
#
# The Flow here is a `Stage`: the same Flow, whose swap puts the scene under itself instead of in the place of the
# tree's current scene, which is the runner of the suites.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const LIB: Array[String] = ["cut", "fade", "curtain", "eye", "iris", "wipe", "clock_wipe", "dissolve"]
# Frames a swap may take before a test gives up on it.
const PATIENCE := 600

class Stage extends Flow:
	var scene: Node = null
	## Per swap: whether it ran in a physics step, and how shut the cover was.
	var in_physics: Array[bool] = []
	var shut_at_swap: Array[float] = []
	var mask_at_swap: Array[int] = []

	func _swap(packed: PackedScene) -> Node:
		in_physics.append(Engine.is_in_physics_frame())
		shut_at_swap.append(Transition.progress_of(cover))
		mask_at_swap.append(int((cover.material as ShaderMaterial).get_shader_parameter("mask")) if cover.material != null else -1)
		if scene != null:
			scene.queue_free()
		scene = packed.instantiate()
		add_child(scene)
		# The opening of the rally goes on by itself after a while; here the test says when.
		for child: Node in scene.get_children():
			if child is Timer:
				(child as Timer).stop()
		await get_tree().process_frame
		return scene

	func busy() -> bool:
		return _transitioning

func tests() -> Array:
	return [
		"test_a_go_inside_the_physics_step_swaps_the_scene_in_a_later_frame",
		"test_every_swap_closes_the_cover_swaps_and_opens_it",
		"test_with_nothing_written_the_flow_fades",
		"test_the_flow_and_an_exit_choose_their_transition",
		"test_the_old_exits_still_read",
		"test_each_transition_of_the_lib_closes_and_opens_the_cover",
		"test_the_cover_holds_the_mouse_only_while_it_covers",
		"test_a_transition_with_a_script_runs_its_close_and_open",
		"test_an_image_transition_takes_the_grey_of_its_own_image",
		"test_a_wrong_transition_and_a_name_that_is_none_are_warned",
		"test_the_rally_enters_the_court_behind_the_curtain",
	]

func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree

# A flow of two steps over the rally's opening scene: `a` goes to `b` by `next`.
func _flow(exit: Variant, own: String = "") -> Dictionary:
	var flow: Dictionary = { "entry": "a", "steps": [
		{ "id": "a", "scene_file": "abertura", "transitions": { "next": exit } },
		{ "id": "b", "scene_file": "abertura", "transitions": { "back": "a" } },
	] }
	if own != "":
		flow["transition"] = own
	return flow

func _stage(flow: Dictionary) -> Stage:
	var stage := Stage.new()
	_tree().root.add_child(stage)
	stage.start(flow)
	await _settle(stage)
	return stage

func _settle(stage: Stage) -> void:
	for i: int in PATIENCE:
		await _tree().process_frame
		if not stage.busy() and stage.scene != null:
			return

func _done(stage: Stage) -> void:
	stage.queue_free()
	await _tree().process_frame

func test_a_go_inside_the_physics_step_swaps_the_scene_in_a_later_frame(h: TestHelper) -> void:
	var stage: Stage = await _stage(_flow("b", "cut"))
	var first: Node = stage.scene
	var asked_in_physics: Array[bool] = []
	var ask := func() -> void:
		asked_in_physics.append(Engine.is_in_physics_frame())
		first.go("next")
	_tree().physics_frame.connect(ask, CONNECT_ONE_SHOT)
	await _tree().physics_frame
	await _settle(stage)
	h.assert_eq(asked_in_physics, [true], "the go was asked inside the physics step, as a body_entered asks")
	h.assert_true(stage.scene != first and is_instance_valid(stage.scene), "and the scene swapped")
	h.assert_eq(stage.in_physics, [false, false], "every swap ran in a frame of the process, never of physics")
	await _done(stage)

func test_every_swap_closes_the_cover_swaps_and_opens_it(h: TestHelper) -> void:
	var stage: Stage = await _stage(_flow("b"))
	h.assert_eq(stage.shut_at_swap, [1.0], "the first scene comes in under the shut cover")
	h.assert_true(not stage.cover.visible, "and the cover opens on it")
	stage.scene.go("next")
	await _tree().process_frame
	await _tree().process_frame
	var closing: float = Transition.progress_of(stage.cover)
	h.assert_true(closing > 0.0 and closing < 1.0, "the cover is closing over the old scene: %.2f" % closing)
	await _settle(stage)
	h.assert_eq(stage.shut_at_swap, [1.0, 1.0], "the next scene swapped with the cover shut")
	h.assert_eq(Transition.progress_of(stage.cover), 0.0, "and the cover opened again")
	h.assert_true(not stage.cover.visible, "out of the way")
	await _done(stage)

func test_with_nothing_written_the_flow_fades(h: TestHelper) -> void:
	var stage: Stage = await _stage(_flow("b"))
	var own: Transition = stage.transition_of("")
	h.assert_eq(own.__name__ if own != null else "", "fade", "a flow that names no transition fades")
	h.assert_eq(float(own.attr("close", 0.0)) if own != null else 0.0, 0.25, "in a quarter of a second")
	h.assert_eq(stage.mask_at_swap, [0], "the whole cover at once, by its opacity")
	await _done(stage)

func test_the_flow_and_an_exit_choose_their_transition(h: TestHelper) -> void:
	var stage: Stage = await _stage(_flow({ "to": "b", "with": "iris" }, "cut"))
	h.assert_eq(stage.transition_of("").__name__, "cut", "the flow names its own")
	stage.scene.go("next")
	await _settle(stage)
	h.assert_eq(stage.mask_at_swap[1], Transition.MASKS.find("radial"), "the exit asks for the iris, and the iris covers")
	stage.scene.go("back")
	await _settle(stage)
	h.assert_eq(stage.mask_at_swap.size(), 3, "an exit that asks for none swaps too")
	h.assert_eq(stage.mask_at_swap[2], Transition.MASKS.find("none"), "with the flow's own, the cut")
	await _done(stage)

func test_the_old_exits_still_read(h: TestHelper) -> void:
	var stage: Stage = await _stage(_flow("b", "cut"))
	var first: Node = stage.scene
	first.go("next")
	await _settle(stage)
	h.assert_true(stage.scene != first, "`\"next\": \"b\"` still goes to b")
	h.assert_eq(stage.shut_at_swap.size(), 2, "behind the cover, as any exit")
	await _done(stage)

func _cover() -> TextureRect:
	var layer := CanvasLayer.new()
	var cover := TextureRect.new()
	layer.add_child(cover)
	_tree().root.add_child(layer)
	return cover

func test_each_transition_of_the_lib_closes_and_opens_the_cover(h: TestHelper) -> void:
	var cover: TextureRect = _cover()
	for name: String in LIB:
		var transition: Transition = God.things.create(name) as Transition
		h.assert_true(transition != null, "the lib brings %s" % name)
		if transition == null:
			continue
		await transition.close(cover)
		h.assert_eq([Transition.progress_of(cover), cover.visible], [1.0, true], "%s shuts the cover" % name)
		h.assert_eq(int((cover.material as ShaderMaterial).get_shader_parameter("mask")), Transition.MASKS.find(String(transition.attr("mask", ""))), "with its own mask")
		await transition.open(cover)
		h.assert_eq([Transition.progress_of(cover), cover.visible], [0.0, false], "%s opens it" % name)
	cover.get_parent().queue_free()

func test_the_cover_holds_the_mouse_only_while_it_covers(h: TestHelper) -> void:
	var cover: TextureRect = _cover()
	var fade: Transition = God.things.create("fade") as Transition
	fade.close(cover)
	await _tree().process_frame
	h.assert_eq(cover.mouse_filter, Control.MOUSE_FILTER_STOP, "while it closes, no click reaches the scene")
	await _tree().create_timer(0.4).timeout
	await fade.open(cover)
	h.assert_eq(cover.mouse_filter, Control.MOUSE_FILTER_IGNORE, "open, the clicks go through")
	cover.get_parent().queue_free()

func test_a_transition_with_a_script_runs_its_close_and_open(h: TestHelper) -> void:
	var stage: Stage = await _stage(_flow({ "to": "b", "with": "telao" }, "cut"))
	stage.scene.go("next")
	await _settle(stage)
	var telao: Transition = stage.transition_of("telao")
	h.assert_eq([int(telao.attr("closed", 0)), int(telao.attr("opened", 0))], [1, 1], "the module's script closed and opened it")
	h.assert_eq(stage.shut_at_swap[1], 1.0, "and the scene swapped behind it")
	await _done(stage)

func test_an_image_transition_takes_the_grey_of_its_own_image(h: TestHelper) -> void:
	var cover: TextureRect = _cover()
	var degrade: Transition = God.things.create("degrade") as Transition
	degrade.dress(cover)
	var material: ShaderMaterial = cover.material as ShaderMaterial
	h.assert_eq(int(material.get_shader_parameter("mask")), Transition.MASKS.find("image"), "the mask of an image")
	var grey: Texture2D = material.get_shader_parameter("grey") as Texture2D
	h.assert_eq(grey.get_size() if grey != null else Vector2.ZERO, Vector2(64, 36), "its grey is the image the module brings, degrade.png")
	cover.get_parent().queue_free()

func test_a_wrong_transition_and_a_name_that_is_none_are_warned(h: TestHelper) -> void:
	var validator := TransitionValidator.new()
	h.assert_eq(validator.validate(God.things), [] as Array[String], "the transitions and flows of the lib and the rally are right")
	var wrong: Array[String] = Transition.problems("Transition.torta", { "mask": "estrela", "curve": "mola", "close": "já" })
	h.assert_eq(wrong.size(), 3, "a mask, a curve and seconds that are none: %s" % [wrong])
	h.assert_true(validator._is_transition(God.things, "curtain"), "the curtain is a transition")
	h.assert_true(not validator._is_transition(God.things, "cortina"), "a typo is none")
	h.assert_eq(validator._named({ "transition": "eye", "steps": [{ "transitions": { "x": { "to": "y", "with": "iris" }, "z": "w" } }] }), ["eye", "iris"] as Array[String], "the flow's own and each exit's")

func test_the_rally_enters_the_court_behind_the_curtain(h: TestHelper) -> void:
	var flow: Dictionary = (God.things.def("Flow") as KindDef).get_thing("rally_flow")
	var exits: Dictionary = (flow["steps"] as Array)[0]["transitions"]
	h.assert_eq(flow["entry"], "abertura", "the rally opens on its name")
	h.assert_eq(exits["play"], { "to": "quadra", "with": "curtain" }, "and goes to the court behind the curtain")

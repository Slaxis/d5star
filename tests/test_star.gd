# Tests for the shelf of nodes (StarThings, D37, tcs:R4: "é papel da lib disponibilizar as nossas classes
# correspondentes aos nós godot que os jogos construidos em d5star precisem"). A Thing becomes a node by the parts it
# has, StarThings, and each part knows how to put itself on the node ("god nao pode saber como monta tudo. ele tem q
# delegar pra propria StarThing como se montar"): the body gives the node, a shape its CollisionShape2D, and a touch of
# physics reaches the Thing as an event.
#
# They run on the rally's `campo`: a wall, a crate, a net, a puppet and a line, the last a part the rally's module
# brings for itself.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const GAME_BODY := preload("res://addons/d5star/tests/star_body.gd")

func tests() -> Array:
	return [
		"test_a_thing_with_a_rigid_body_mounts_as_a_rigid_thing_2d",
		"test_a_thing_with_no_body_mounts_as_a_thing_2d",
		"test_each_body_answers_its_node",
		"test_each_shape_becomes_a_collision_shape_of_its_size",
		"test_a_part_written_in_the_host_overrides_the_base",
		"test_a_body_reads_its_number_and_else_the_field_of_its_host",
		"test_refresh_applies_a_field_the_game_changed",
		"test_a_game_class_mounts_itself",
		"test_a_touch_reaches_both_things_with_the_other_as_target",
		"test_an_area_hears_what_enters_and_leaves",
		"test_a_touch_of_a_node_with_no_thing_is_heard_with_no_target",
		"test_mount_off_the_main_thread_refuses",
		"test_a_star_thing_of_a_module_mounts_with_no_change_to_the_lib",
		"test_the_validator_says_what_each_star_thing_finds_wrong",
		"test_a_light_becomes_a_light_thing_2d_child_with_its_numbers",
		"test_a_thing_may_have_a_light_and_a_body",
	]

func _make(name: String) -> Thing:
	return God.things.create(name) as Thing

# The crate has a rigid body: it becomes a RigidThing2D, which holds it.
func test_a_thing_with_a_rigid_body_mounts_as_a_rigid_thing_2d(h: TestHelper) -> void:
	var crate: Thing = _make("caixote")
	var node: Node2D = Thing2D.mount(crate)
	h.assert_true(node is RigidThing2D, "the crate's node is a RigidThing2D")
	h.assert_eq(Thing2D.thing_of(node), crate, "and it holds the crate")
	h.assert_eq(String(node.name), String(crate.proper_name).validate_node_name(), "named by the crate's proper name")
	node.free()

# The ball has no body: it becomes a Thing2D, a Node2D that only stands somewhere.
func test_a_thing_with_no_body_mounts_as_a_thing_2d(h: TestHelper) -> void:
	var ball: Thing = _make("bola")
	var node: Node2D = Thing2D.mount(ball)
	h.assert_eq(node.get_class(), "Node2D", "the ball's node is a Node2D")
	h.assert_true(node is Thing2D, "a Thing2D")
	h.assert_eq((node as Thing2D).thing, ball, "which holds the ball")
	node.free()

# Each of the four bodies answers the node of its kind.
func test_each_body_answers_its_node(h: TestHelper) -> void:
	var kinds: Dictionary = { "parede": "StaticThing2D", "caixote": "RigidThing2D", "rede": "AreaThing2D", "boneco": "CharacterThing2D" }
	for name: String in kinds:
		var node: Node2D = Thing2D.mount(_make(name))
		h.assert_eq(node.get_script().get_global_name(), StringName(kinds[name]), "the %s becomes a %s" % [name, kinds[name]])
		node.free()

# A shape puts a CollisionShape2D of its size, at its offset.
func test_each_shape_becomes_a_collision_shape_of_its_size(h: TestHelper) -> void:
	var net: Node2D = Thing2D.mount(_make("rede"))
	var crate: Node2D = Thing2D.mount(_make("caixote"))
	var puppet: Node2D = Thing2D.mount(_make("boneco"))
	var rect: CollisionShape2D = _shape_of(net)
	h.assert_true(rect != null and rect.shape is RectangleShape2D, "the net has a rectangle")
	h.assert_eq((rect.shape as RectangleShape2D).size, Vector2(1, 40), "of 1 by 40")
	h.assert_eq(rect.position, Vector2(0, 20), "at its offset")
	h.assert_eq((_shape_of(crate).shape as CircleShape2D).radius, 3.0, "the crate a circle of 3")
	var capsule: CapsuleShape2D = _shape_of(puppet).shape as CapsuleShape2D
	h.assert_eq([capsule.radius, capsule.height], [2.0, 6.0], "the puppet a capsule of 2 and 6")
	for node: Node2D in [net, crate, puppet]:
		node.free()

# The wall writes its friction in the place it gives its body, over the base's nothing.
func test_a_part_written_in_the_host_overrides_the_base(h: TestHelper) -> void:
	var wall: Node2D = Thing2D.mount(_make("parede"))
	var material: PhysicsMaterial = (wall as StaticBody2D).physics_material_override
	h.assert_true(material != null, "the wall's body has a material")
	h.assert_eq(snappedf(material.friction, 0.001), 0.5, "of the friction the wall wrote in its has")
	wall.free()

# The crate's body writes its bounce; its mass and its friction are the crate's own fields.
func test_a_body_reads_its_number_and_else_the_field_of_its_host(h: TestHelper) -> void:
	var node: RigidBody2D = Thing2D.mount(_make("caixote")) as RigidBody2D
	h.assert_eq(snappedf(node.physics_material_override.bounce, 0.001), 0.4, "the bounce its body wrote")
	h.assert_eq(node.mass, 2.0, "the mass of the crate")
	h.assert_eq(snappedf(node.physics_material_override.friction, 0.001), 0.3, "the friction of the crate")
	h.assert_eq(node.gravity_scale, 1.0, "and the gravity nobody wrote, as Godot made it")
	node.free()

# The game changes a field of the Thing; refresh sets it on the node.
func test_refresh_applies_a_field_the_game_changed(h: TestHelper) -> void:
	var crate: Thing = _make("caixote")
	var node: RigidBody2D = Thing2D.mount(crate) as RigidBody2D
	crate.data["mass"] = 5
	h.assert_eq(node.mass, 2.0, "a field changed moves nothing by itself")
	Thing2D.refresh(node)
	h.assert_eq(node.mass, 5.0, "refresh sets it")
	node.free()

# A node of the game's own, that extends RigidThing2D, mounts the crate on itself.
func test_a_game_class_mounts_itself(h: TestHelper) -> void:
	var own: RigidThing2D = GAME_BODY.new()
	var node: Node2D = Thing2D.mount(_make("caixote"), own)
	h.assert_eq(node, own, "the node is the game's")
	h.assert_eq(String(node.get("own_mark")), "do jogo", "with what it does")
	h.assert_eq((node as RigidBody2D).mass, 2.0, "and the crate's numbers")
	h.assert_true(_shape_of(node) != null, "and its shape")
	node.free()

# The crate touches the wall: the crate hears it with the wall as target, and the wall, which Godot tells nothing,
# hears it with the crate as target. Nobody wired a signal.
func test_a_touch_reaches_both_things_with_the_other_as_target(h: TestHelper) -> void:
	var crate: Thing = _make("caixote")
	var wall: Thing = _make("parede")
	var crate_node: Node2D = Thing2D.mount(crate)
	var wall_node: Node2D = Thing2D.mount(wall)
	h.assert_true((crate_node as RigidBody2D).contact_monitor, "the crate's body reports its contacts")
	crate_node.emit_signal("body_entered", wall_node)
	h.assert_eq([crate.data["batidas"], crate.data["contra"]], [1, "parede"], "the crate heard the wall")
	h.assert_eq([wall.data["batidas"], wall.data["contra"]], [1, "caixote"], "the wall heard the crate")
	crate_node.free()
	wall_node.free()

# The net, an area, hears what enters it and what leaves it; what entered, a body, is told nothing by the net.
func test_an_area_hears_what_enters_and_leaves(h: TestHelper) -> void:
	var net: Thing = _make("rede")
	var crate: Thing = _make("caixote")
	var net_node: Node2D = Thing2D.mount(net)
	var crate_node: Node2D = Thing2D.mount(crate)
	net_node.emit_signal("body_entered", crate_node)
	net_node.emit_signal("body_exited", crate_node)
	h.assert_eq([net.data["apitos"], net.data["saidas"]], [1, 1], "the net heard the crate enter and leave")
	h.assert_eq(crate.data["batidas"], 0, "the crate, no static wall, was not told by the net")
	net_node.free()
	crate_node.free()

# A touch of a node that holds no Thing still reaches the Thing, with no target.
func test_a_touch_of_a_node_with_no_thing_is_heard_with_no_target(h: TestHelper) -> void:
	var crate: Thing = _make("caixote")
	var node: Node2D = Thing2D.mount(crate)
	var plain := StaticBody2D.new()
	node.emit_signal("body_entered", plain)
	h.assert_eq([crate.data["batidas"], crate.data["contra"]], [1, "?"], "heard, with no Thing on the other side")
	node.free()
	plain.free()

# A node of Godot lives on the main thread: mounting on another refuses.
func test_mount_off_the_main_thread_refuses(h: TestHelper) -> void:
	var crate: Thing = _make("caixote")
	var got: Array = []
	var task: int = WorkerThreadPool.add_task(func() -> void: got.append(Thing2D.mount(crate)))
	WorkerThreadPool.wait_for_task_completion(task)
	h.assert_eq(got, [null], "off the main thread, no node")

# The rally's module brings a segment, a part the library does not have; the line mounts it as any other.
func test_a_star_thing_of_a_module_mounts_with_no_change_to_the_lib(h: TestHelper) -> void:
	var node: Node2D = Thing2D.mount(_make("risco"))
	var piece: CollisionShape2D = _shape_of(node)
	h.assert_true(piece != null and piece.shape is SegmentShape2D, "the line has a segment")
	h.assert_eq((piece.shape as SegmentShape2D).b, Vector2(10, 0), "to the point it wrote")
	node.free()

# The validator asks each part what is wrong in it, and says two bodies; the content of the rally is right.
func test_the_validator_says_what_each_star_thing_finds_wrong(h: TestHelper) -> void:
	var check := StarValidator.new()
	h.assert_eq(check.validate(God.things), [] as Array[String], "the rally writes its parts right")
	var crate: Thing = _make("caixote")
	crate.add(_make("static_body"))
	crate.add(_make("rectangle_shape"))
	var said: Array[String] = check.issues_of("thing.caixote", crate)
	h.assert_eq(said.size(), 2, "two lines: %s" % [said])
	h.assert_true(said.any(func(l: String) -> bool: return l.contains("rectangle_shape has no width, height")), "the shape with no size")
	h.assert_true(said.any(func(l: String) -> bool: return l.contains("2 bodies, rigid_body, static_body")), "and the two bodies")

# The lamp has a light and no body: a Thing2D with a LightThing2D, of its colour, energy, size and offset, that holds
# the part.
func test_a_light_becomes_a_light_thing_2d_child_with_its_numbers(h: TestHelper) -> void:
	var lamp: Thing = _make("lampada")
	var node: Node2D = Thing2D.mount(lamp)
	h.assert_true(node is Thing2D, "the lamp, with no body, is a Thing2D")
	var light: LightThing2D = _child_of(node, "LightThing2D") as LightThing2D
	h.assert_true(light != null, "with a LightThing2D")
	h.assert_eq(light.color.to_html(false), "ffd080", "of its colour")
	h.assert_eq([light.energy, light.position], [1.5, Vector2(0, -4)], "its energy and its offset")
	h.assert_eq(light.texture.get_width(), 48, "as wide as its radius twice")
	h.assert_true(light.thing is StarThing and light.thing.thing_id == "point_light", "and it holds its part")
	lamp.has_("point_light")[0].data["energy"] = 3.0
	Thing2D.refresh(node)
	h.assert_eq(light.energy, 3.0, "refresh sets a number changed")
	node.free()

# The post has a body, a shape and a light: a StaticThing2D with both children; a light with no colour or energy
# written is white, of 1.
func test_a_thing_may_have_a_light_and_a_body(h: TestHelper) -> void:
	var node: Node2D = Thing2D.mount(_make("poste"))
	h.assert_true(node is StaticThing2D, "the post is a StaticThing2D")
	h.assert_true(_shape_of(node) != null, "with its shape")
	var light: LightThing2D = _child_of(node, "LightThing2D") as LightThing2D
	h.assert_eq([light.color, light.energy, light.texture.get_width()], [Color.WHITE, 1.0, 80], "and a white light of 40")
	node.free()

func _child_of(node: Node, kind: String) -> Node:
	for child: Node in node.get_children():
		if child.get_script() != null and child.get_script().get_global_name() == StringName(kind):
			return child
	return null

func _shape_of(node: Node) -> CollisionShape2D:
	for child: Node in node.get_children():
		if child is CollisionShape2D:
			return child as CollisionShape2D
	return null

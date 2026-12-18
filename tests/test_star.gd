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
		"test_a_skin_paints_its_asset_with_its_colors",
		"test_a_thing_with_a_skin_mounts_a_sprite_child",
		"test_repaint_changes_the_colors_of_the_sprite",
		"test_a_glyph_skin_mounts_no_sprite_and_gives_its_glyph_and_colors",
		"test_a_glyph_skin_takes_the_colors_of_a_palette",
		"test_the_rally_dresses_its_ball_and_rackets_by_their_skins",
		"test_a_glyph_skin_may_be_a_drawing_of_lines_with_a_legend_of_keys",
		"test_cells_give_each_drawn_cell_with_the_color_of_its_key",
		"test_a_glyph_of_one_character_is_one_cell_of_the_first_color",
		"test_the_validator_says_a_legend_that_does_not_fit_its_glyph",
		"test_a_thing_is_drawn_by_the_skins_of_what_it_has_by_layer",
		"test_a_role_is_the_color_the_nearest_thing_above_gives",
		"test_a_part_the_thing_does_not_have_is_not_drawn",
		"test_a_skin_hides_what_it_names_and_the_hidden_knows_nothing",
		"test_a_skin_may_draw_many_layers",
		"test_what_a_part_has_is_drawn_too_down_the_tree",
		"test_a_part_with_a_body_of_its_own_is_not_drawn_on_what_has_it",
		"test_a_thing_of_glyphs_is_drawn_by_the_glyphs_of_what_it_has_cell_by_cell",
		"test_two_things_that_look_the_same_share_one_picture",
		"test_a_thing_mounts_one_sprite_of_all_it_draws_and_refresh_draws_it_again",
		"test_a_star_thing_of_a_module_draws_its_own_way",
		"test_the_validator_says_a_skin_that_hides_no_thing_and_a_layer_of_nothing",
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
	var said: Array[String] = check.issues_of("Thing.caixote", crate)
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
	h.assert_true(light.thing is StarThing and light.thing.__name__ == "point_light", "and it holds its part")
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

# The clown's skin paints the rally's pixel, drawn white, the key of the chalk, in its red.
func test_a_skin_paints_its_asset_with_its_colors(h: TestHelper) -> void:
	var skin: StarThing = _make("palhaco").has_("skin")[0] as StarThing
	var image: Image = skin.call("texture").get_image()
	h.assert_eq(image.get_pixel(0, 0).to_html(false), "ff3030", "the white key painted red")
	h.assert_eq(God.media.chroma_of("pixel").__name__, "giz", "by the chroma its sprite names")

# The clown mounts as a RigidThing2D with its shape and a SpriteThing2D at its offset, which holds the skin.
func test_a_thing_with_a_skin_mounts_a_sprite_child(h: TestHelper) -> void:
	var node: Node2D = Thing2D.mount(_make("palhaco"))
	var sprite: SpriteThing2D = _child_of(node, "SpriteThing2D") as SpriteThing2D
	h.assert_true(node is RigidThing2D and _shape_of(node) != null, "the clown's body and shape")
	h.assert_true(sprite != null, "and his sprite")
	h.assert_eq(sprite.offset, Vector2(0, -1), "its centre at the skin's offset")
	h.assert_eq(sprite.thing.__name__, "skin", "which holds his skin")
	h.assert_eq(sprite.texture.get_image().get_pixel(1, 1).to_html(false), "ff3030", "painted red")
	node.free()

# The game changes the colours of a sprite: the clown in another costume.
func test_repaint_changes_the_colors_of_the_sprite(h: TestHelper) -> void:
	var node: Node2D = Thing2D.mount(_make("palhaco"))
	var sprite: SpriteThing2D = _child_of(node, "SpriteThing2D") as SpriteThing2D
	sprite.repaint({ "main": Color(0.0, 0.0, 1.0) })
	h.assert_eq(sprite.texture.get_image().get_pixel(0, 0).to_html(false), "0000ff", "blue, given as a Color")
	sprite.repaint({ "main": "#00ff00" })
	h.assert_eq(sprite.texture.get_image().get_pixel(0, 0).to_html(false), "00ff00", "green, given as text")
	node.free()

# A sign is a glyph: no sprite, and the game that draws in characters reads its character and its colours.
func test_a_glyph_skin_mounts_no_sprite_and_gives_its_glyph_and_colors(h: TestHelper) -> void:
	var sign: Thing = _make("letreiro")
	var node: Node2D = Thing2D.mount(sign)
	h.assert_eq(node.get_child_count(), 0, "a glyph puts no node")
	var drawn: Dictionary = (sign.has_("skin")[0] as StarThing).call("glyph")
	h.assert_eq(drawn["glyph"], "@", "its character")
	h.assert_eq((drawn["colors"]["main"] as Color).to_html(false), "ffd080", "and its colour, a Color")
	node.free()

# A glyph's colours may be a palette, by its id: the board takes the chalkboard's.
func test_a_glyph_skin_takes_the_colors_of_a_palette(h: TestHelper) -> void:
	var drawn: Dictionary = (_make("quadro").has_("skin")[0] as StarThing).call("glyph")
	h.assert_eq(drawn["glyph"], "#", "the board's character")
	h.assert_eq(drawn["colors"].keys(), ["main", "giz"], "the palette's colours, in order")

# The rally's ball and rackets have skins: mounted, each is a Thing2D with a sprite of the rally's colours.
func test_the_rally_dresses_its_ball_and_rackets_by_their_skins(h: TestHelper) -> void:
	for name: String in ["bola", "esquerda", "direita"]:
		var node: Node2D = Thing2D.mount(_make(name))
		var sprite: SpriteThing2D = _child_of(node, "SpriteThing2D") as SpriteThing2D
		h.assert_true(sprite != null and sprite.texture != null, "the %s is dressed" % name)
		node.free()

# The mascot is a drawing of three lines, and its legend says the key of each cell: the face, the arms, the body (D40).
func test_a_glyph_skin_may_be_a_drawing_of_lines_with_a_legend_of_keys(h: TestHelper) -> void:
	var mascot: Thing = _make("mascote")
	var node: Node2D = Thing2D.mount(mascot)
	h.assert_eq(node.get_child_count(), 0, "a drawing puts no node either")
	node.free()
	var drawn: Dictionary = (mascot.has_("skin")[0] as StarThing).call("glyph")
	h.assert_eq(drawn["lines"], [" o ", "/|\\", "/ \\"], "its lines, as written")
	h.assert_eq(drawn["legend"], [" c ", "bab", "b b"], "its legend, as written")
	h.assert_eq(drawn["glyph"], [" o ", "/|\\", "/ \\"], "the glyph as written")

# Cell by cell, left to right and top to bottom, with no empty one: the face in its colour, the arms in red.
func test_cells_give_each_drawn_cell_with_the_color_of_its_key(h: TestHelper) -> void:
	var cells: Array[Dictionary] = (_make("mascote").has_("skin")[0] as StarThing).call("cells")
	h.assert_eq(cells.size(), 6, "six cells drawn, the spaces left empty")
	h.assert_eq([cells[0]["x"], cells[0]["y"], cells[0]["glyph"], cells[0]["key"]], [1, 0, "o", "c"], "the face first")
	h.assert_eq((cells[0]["color"] as Color).to_html(false), "ffd080", "in the face's colour")
	h.assert_eq([cells[2]["glyph"], cells[2]["key"], (cells[2]["color"] as Color).to_html(false)], ["|", "a", "ff3030"], "the body's middle by its own key")
	h.assert_eq(cells.map(func(c: Dictionary) -> String: return c["key"]), ["c", "b", "a", "b", "b", "b"], "each cell's key, in order")

# A sign of one character, with no legend, is one cell in the first colour it writes.
func test_a_glyph_of_one_character_is_one_cell_of_the_first_color(h: TestHelper) -> void:
	var cells: Array[Dictionary] = (_make("letreiro").has_("skin")[0] as StarThing).call("cells")
	h.assert_eq(cells.size(), 1, "one cell")
	h.assert_eq([cells[0]["glyph"], cells[0]["key"], (cells[0]["color"] as Color).to_html(false)], ["@", "main", "ffd080"], "its character, key and colour")

# A legend of another shape than its glyph, or with a key that has no colour, is said at the boot.
func test_the_validator_says_a_legend_that_does_not_fit_its_glyph(h: TestHelper) -> void:
	var sign: Thing = _make("letreiro")
	var skin: StarThing = sign.has_("skin")[0] as StarThing
	skin.data["glyph"] = ["ab", "c"]
	skin.data["legend"] = ["xy", "zz"]
	skin.data["colors"] = { "x": "#ffffff" }
	var said: Array[String] = StarValidator.new().issues_of("Thing.letreiro", sign)
	h.assert_eq(said.size(), 2, "two lines: %s" % [said])
	h.assert_true(said.any(func(l: String) -> bool: return l.contains("legend of another shape")), "the shape")
	h.assert_true(said.any(func(l: String) -> bool: return l.contains("keys y, z")), "and the keys with no colour")

# --- D41: a Thing is drawn by what it has ---
#
# The acrobat has nothing of his own to draw: a body of 4 by 4 in the colour of his troupe, hair on its top row, and a
# cape of two layers, one of 6 by 4 behind the body and its hem in front. His picture is 6 by 4, the body from x = 1.

# The lowest layer first: the cape behind, the body over it, the hair over the body, the hem over all.
func test_a_thing_is_drawn_by_the_skins_of_what_it_has_by_layer(h: TestHelper) -> void:
	var picture: Image = StarThing.drawing_of(_make("acrobata")).picture()
	h.assert_eq(picture.get_size(), Vector2i(6, 4), "one picture the size of all its layers")
	h.assert_eq(_at(picture, 0, 1), "ff3030", "the cape behind shows beside the body")
	h.assert_eq(_at(picture, 1, 1), "30c030", "the body over the cape")
	h.assert_eq(_at(picture, 1, 0), "804000", "the hair over the body")
	h.assert_eq(_at(picture, 1, 3), "ff3030", "the hem of the cape over the body")

# The body writes `"main": "trupe"`: the acrobat says the colour, and with none of his own, the troupe he is in.
func test_a_role_is_the_color_the_nearest_thing_above_gives(h: TestHelper) -> void:
	var acrobat: Thing = _make("acrobata")
	h.assert_eq(_at(StarThing.drawing_of(acrobat).picture(), 1, 1), "30c030", "the green the acrobat gives")
	acrobat.data["colors"] = { "trupe": "#ff00ff" }
	h.assert_eq(_at(StarThing.drawing_of(acrobat).picture(), 1, 1), "ff00ff", "another when he gives another")
	acrobat.data.erase("colors")
	var troupe: Thing = _make("trupe")
	troupe.add(acrobat)
	h.assert_eq(_at(StarThing.drawing_of(acrobat).picture(), 1, 1), "3030ff", "the troupe's blue when he gives none")

# What left his `has` is not drawn: the hair gone, the body shows where it was.
func test_a_part_the_thing_does_not_have_is_not_drawn(h: TestHelper) -> void:
	var acrobat: Thing = _make("acrobata")
	acrobat.remove(acrobat.has_("cabelo")[0])
	h.assert_eq(_at(StarThing.drawing_of(acrobat).picture(), 1, 0), "30c030", "the body where the hair was")

# The hat writes `"hides": ["cabelo"]`: the hair is not drawn, and the hat is.
func test_a_skin_hides_what_it_names_and_the_hidden_knows_nothing(h: TestHelper) -> void:
	var acrobat: Thing = _make("acrobata")
	acrobat.add(_make("chapeu"))
	var picture: Image = StarThing.drawing_of(acrobat).picture()
	h.assert_eq(_at(picture, 2, 0), "ffff00", "the hat on his head")
	h.assert_eq(_at(picture, 1, 0), "30c030", "and the body, not the hair, beside it")
	h.assert_eq(acrobat.has_("cabelo").size(), 1, "the hair is still his")

# The cape is one skin of two layers, each with its image and its layer, and the colours of the skin.
func test_a_skin_may_draw_many_layers(h: TestHelper) -> void:
	var layers: Array[Dictionary] = StarThing.drawing_of(_make("capa")).layers()
	h.assert_eq(layers.map(func(l: Dictionary) -> int: return l["layer"]), [-1, 4], "two layers, the lowest first")
	h.assert_eq(layers.map(func(l: Dictionary) -> String: return l["asset"]), ["fig_capa_tras", "fig_capa_frente"], "each its image")
	h.assert_eq(layers[0]["by"], layers[1]["by"], "of the same skin")

# The hat is put on the body, not on the acrobat: it is drawn all the same, and hides the acrobat's hair from there.
func test_what_a_part_has_is_drawn_too_down_the_tree(h: TestHelper) -> void:
	var acrobat: Thing = _make("acrobata")
	(acrobat.has_("tronco")[0] as Thing).add(_make("chapeu"))
	var picture: Image = StarThing.drawing_of(acrobat).picture()
	h.assert_eq(_at(picture, 2, 0), "ffff00", "the hat the body has is drawn on the acrobat")
	h.assert_eq(_at(picture, 1, 0), "30c030", "and hides the hair from there")

# The clown has a body of his own, a node of his own: inside the acrobat he is not drawn on him.
func test_a_part_with_a_body_of_its_own_is_not_drawn_on_what_has_it(h: TestHelper) -> void:
	var acrobat: Thing = _make("acrobata")
	var before: int = StarThing.drawing_of(acrobat).layers().size()
	acrobat.add(_make("palhaco"))
	var drawing: Drawing = StarThing.drawing_of(acrobat)
	h.assert_eq(drawing.layers().size(), before, "no layer of the clown")
	h.assert_eq(_at(drawing.picture(), 2, 1), "30c030", "the body where the clown's red would be")

# The extra is drawn in characters: legs, chest and face, each a Thing with its glyph at its place, and a tambourine
# a layer above, over the arm.
func test_a_thing_of_glyphs_is_drawn_by_the_glyphs_of_what_it_has_cell_by_cell(h: TestHelper) -> void:
	var extra: Thing = _make("figurante")
	var cells: Array[Dictionary] = StarThing.drawing_of(extra).cells()
	var rows: Array[String] = ["   ", "   ", "   "]
	for cell: Dictionary in cells:
		rows[cell["y"]][cell["x"]] = cell["glyph"]
	h.assert_eq(rows, [" o ", "/|%", "/ \\"], "the face, the chest with the tambourine over its arm, the legs")
	h.assert_eq((cells[1]["color"] as Color).to_html(false), "30c030", "the chest in the colour of the troupe")
	h.assert_eq((extra.has_("skin")[0] as StarThing).call("cells"), cells, "and his skin gives the same")
	var node: Node2D = Thing2D.mount(extra)
	h.assert_eq(node.get_child_count(), 0, "a Thing of glyphs puts no node")
	node.free()

# Two acrobats look the same: one texture, put together once.
func test_two_things_that_look_the_same_share_one_picture(h: TestHelper) -> void:
	var one: Texture2D = StarThing.drawing_of(_make("acrobata")).texture()
	var other: Texture2D = StarThing.drawing_of(_make("acrobata")).texture()
	h.assert_true(one != null and one == other, "the same texture")
	var third: Thing = _make("acrobata")
	third.data["colors"] = { "trupe": "#ff00ff" }
	h.assert_true(StarThing.drawing_of(third).texture() != one, "and another for one of another colour")

# Mounted, the acrobat is one sprite with his whole picture, held by his skin; the hat put on, refresh draws it.
func test_a_thing_mounts_one_sprite_of_all_it_draws_and_refresh_draws_it_again(h: TestHelper) -> void:
	var acrobat: Thing = _make("acrobata")
	var node: Node2D = Thing2D.mount(acrobat)
	h.assert_eq(node.get_child_count(), 1, "one child")
	var sprite: SpriteThing2D = _child_of(node, "SpriteThing2D") as SpriteThing2D
	h.assert_eq(sprite.thing, acrobat.has_("skin")[0], "the sprite his skin put")
	h.assert_eq(sprite.texture.get_image().get_size(), Vector2i(6, 4), "with his whole picture")
	h.assert_eq(_at(sprite.texture.get_image(), 1, 0), "804000", "his hair on it")
	acrobat.add(_make("chapeu"))
	Thing2D.refresh(node)
	h.assert_eq(_at(sprite.texture.get_image(), 2, 0), "ffff00", "the hat after refresh")
	node.free()

# The rally's stamp is a part of its own that draws its own way: a black pixel over the skin, with no change to the lib.
func test_a_star_thing_of_a_module_draws_its_own_way(h: TestHelper) -> void:
	var drawing: Drawing = StarThing.drawing_of(_make("carimbado"))
	h.assert_eq(_at(drawing.picture(), 0, 0), "000000", "the stamp over the white pixel")
	h.assert_eq(_at(drawing.picture(), 1, 1), "ffffff", "and the skin under it")
	h.assert_true(drawing.texture() == StarThing.drawing_of(_make("carimbado")).texture(), "kept by the key the stamp said")

# A skin that hides a name no module has, or with a layer that is no image and no character, is said at the boot.
func test_the_validator_says_a_skin_that_hides_no_thing_and_a_layer_of_nothing(h: TestHelper) -> void:
	var cape: Thing = _make("capa")
	var skin: StarThing = cape.has_("skin")[0] as StarThing
	h.assert_eq(StarValidator.new().issues_of("Thing.capa", cape), [], "the cape as written has nothing wrong")
	skin.data["hides"] = ["cabeleira"]
	skin.data["layers"] = [{ "layer": 2 }]
	var said: Array[String] = StarValidator.new().issues_of("Thing.capa", cape)
	h.assert_eq(said.size(), 2, "two problems: %s" % [said])
	h.assert_true(said[0].contains("hides 'cabeleira'"), "the name no module has")
	h.assert_true(said[1].contains("no asset and no glyph"), "the layer of nothing")

func _at(image: Image, x: int, y: int) -> String:
	return image.get_pixel(x, y).to_html(false)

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

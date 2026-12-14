# StarThing — a Thing that knows how to become a node of Godot, or a piece of one (StarThings, D37, tcs:R4: "é papel
# da lib disponibilizar as nossas classes correspondentes aos nós godot que os jogos construidos em d5star precisem").
# It is the contract of the shelf: nobody above it knows how a body, a shape, a light or a skin is built; each part
# knows how to put itself on a node ("god nao pode saber como monta tudo. ele tem q delegar pra propria StarThing
# como se montar").
#
# A Thing is what it has (D9c), as a Part of Caves of Qud is: the parts of its node are StarThings in its `has`,
#
#   { "id": "Thing.clown.moco", "mass": 1.2,
#     "has": { "rigid_body": { "friction": 0.8 }, "capsule_shape": { "radius": 5, "height": 16 }, "skin.moco": {} } }
#
# and `Thing2D.mount(thing)` asks each of them, in the order written: the one that answers `node()`, a body, gives
# the node the Thing becomes (a Thing2D when none does), and then each `mount(on)` puts its piece on it. The node
# holds the Thing; the Thing is data and never a node (0.18), so it may live on any thread, and the node only on the
# main one.
#
# A part draws itself the same way (D41, sw1:R17; the author: "isso é analogo ao StarThing.mount. é o
# StarThing.draw. Todo host sabe se desenhar recursivamente buscando skins"): `StarThing.drawing_of(thing)` goes down
# the Thing and each part it finds puts its layers on the sheet (Drawing), so a Thing is drawn by what it has, and
# what it has by what that has.
#
# The library brings the parts of its own module (`StarThing.collider.rigid_body`, `.static_body`, `.area`,
# `.character_body`; `StarThing.collision_shape.rectangle_shape`, `.circle_shape`, `.capsule_shape`;
# `StarThing.point_light`, `StarThing.skin`), and a module brings its own the same way, its JSON and its `<id>.gd`
# that extends StarThing or one of them, with no change to the library: a `polygon_shape` that puts a
# CollisionPolygon2D is a part like the others.
#
# A script of a part overrides the hooks below, and only them (HookValidator); a helper starts with `_`.
extends Thing
class_name StarThing

## The hooks of a part, which its script may override.
const HOOKS: Array[String] = ["node", "mount", "refresh", "draw", "problems"]

# --- Hooks: override these, and only these ---

## The node the Thing it is in becomes: a body answers its class, new; every other part null.
func node() -> Node2D:
	return null

## Puts its piece on `on`, the node of the Thing it is in: a child, or what it sets on the node itself. Runs once,
## when the Thing mounts.
func mount(_on: Node2D) -> void:
	pass

## Sets its numbers on `on` again, after the game changed a field of it or of its Thing (`Thing2D.refresh`).
func refresh(_on: Node2D) -> void:
	pass

## Draws itself on `on`, the sheet of the Thing it is in or of one above that (Drawing): a skin puts its sprite
## painted, or its cells, on its layer. A part that shows nothing draws nothing.
func draw(_on: Drawing) -> void:
	pass

## What is written wrong in it, one line each, for the boot (StarValidator): a shape with no size.
func problems() -> Array[String]:
	return []

# --- Tools ---

## The StarThings `of` has, in the order it wrote them: the parts of its node.
static func parts_of(of: Thing) -> Array[StarThing]:
	var out: Array[StarThing] = []
	if of == null:
		return out
	for inside: Thing in of.has_():
		if inside is StarThing:
			out.append(inside as StarThing)
	return out

## The drawing of `of`: every part it has, and every part of what it has, down the tree, drew itself on it; a Thing
## with a body of its own is a node of its own, and is left out (Drawing). `colors` paints a part with other colours
## this time, `{ part: colours }`. A part given as `of` draws itself alone.
static func drawing_of(of: Thing, colors: Dictionary = {}) -> Drawing:
	var drawing := Drawing.new()
	drawing.of = of
	drawing._colors = colors
	if of is StarThing:
		(of as StarThing).draw(drawing)
	else:
		drawing.draw(of)
	return drawing

## The colour the Thing it is in, or the nearest above it, gives by the name `name` in its field `colors`
## (`"colors": { "tribo": "#aa2020" }` of the tribe a scrapper is in); null when none above it names it.
func role(name: String) -> Variant:
	var at: Thing = host
	while at != null:
		var given: Variant = at.attr("colors")
		if given is Dictionary and (given as Dictionary).has(name):
			return given[name]
		at = at.host
	return null

## Colours as `God.media.paint` takes them, as `colors_of`, with a role in the place of its colour: a value that is
## a name, with no `#`, is the colour a Thing above gives by that name (`role`), and a colour of Godot's when none
## does. The part says which key takes which role (`{ "main": "tribo" }`); the Thing above says the colour.
func colors_by_role(written: Variant) -> Variant:
	if not written is Dictionary:
		return StarThing.colors_of(written)
	var out: Dictionary = {}
	for key: Variant in written:
		var value: Variant = written[key]
		var given: Variant = null
		if (value is String or value is StringName) and not String(value).begins_with("#"):
			given = role(String(value))
		out[String(key)] = StarThing.color_of(given if given != null else value)
	return out

## Its field `key`, written in it or in the place its Thing gave it (`"has": { "rigid_body": { "mass": 2 } }`); null
## when neither wrote it.
func own(key: String) -> Variant:
	return attr(key)

## Its field `key`, or else the field of the same name of the Thing it is in, so an effect on that Thing moves the
## number (`"mass"` of the Mocó); null when neither has it, and the node keeps what Godot gave it.
func own_or_host(key: String) -> Variant:
	var mine: Variant = attr(key)
	if mine != null or host == null:
		return mine
	return host.attr(key)

## A colour written as `"#rrggbb"`, `"#rrggbbaa"` or a name Godot knows; `fallback` for anything else.
static func color_of(written: Variant, fallback: Color = Color.WHITE) -> Color:
	if written is Color:
		return written
	if written is String or written is StringName:
		var text: String = String(written)
		if Color.html_is_valid(text):
			return Color.html(text)
		return Color.from_string(text, fallback)
	return fallback

## Colours as `God.media.paint` takes them: a map of names, each written `"#rrggbb"` or a Color, with each a Color;
## the id of a palette as it is; an empty map for anything else.
static func colors_of(written: Variant) -> Variant:
	if written is Dictionary:
		var out: Dictionary = {}
		for key: Variant in written:
			out[String(key)] = color_of(written[key])
		return out
	if written is String or written is StringName:
		return String(written)
	return {}

## A point written as `[x, y]`; `fallback` for anything else.
static func point_of(written: Variant, fallback: Vector2 = Vector2.ZERO) -> Vector2:
	if written is Array and (written as Array).size() >= 2:
		return Vector2(float(written[0]), float(written[1]))
	if written is Vector2:
		return written
	return fallback

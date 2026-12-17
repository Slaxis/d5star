# StarThing.skin — how a Thing is dressed (StarThings, D39; the author: "é a logica dos chromas da lib recolorindo
# qualquer textura. então nesse release da D5star todos eles já tem q voltar a \"vestir\" os personagens da maneira
# certa"). A skin is one of two:
#
#   an image   `asset`, the id of a sprite, painted by its chroma with `colors` (a map of the chroma's keys, or the id
#              of a palette, as `God.media.paint` takes them), its centre at `offset`;
#   a glyph    `glyph`, a character or the lines of a drawing in characters (D40), with `colors` by the same keys: no
#              node, for a game that draws in characters, as the grid of Pocket Festival, which reads it by `glyph()`
#              or cell by cell by `cells()`. A drawing of many lines has a `legend`, lines of the same shape, whose
#              letter in each cell is the key of its colour ("c" the face, "b" the body...); a space is a cell left
#              empty. With no legend, every cell takes the first key of `colors`. Its `offset` is in cells. A
#              glyph that starts with the symbol of an operation of the content (`/`, `+`, `-`, `*`) is written as
#              lines, `["/|\\"]`: alone, the content reads it as the operation.
#
# A skin draws itself on the sheet of its Thing (`draw`, D41, sw1:R17), on its `layer`, and a Thing is drawn by every
# skin under it: its own, and those of the Things it has, down the tree (Drawing).
#
#   Zé  "colors": { "tribo": "#aa2020", "origem": "#c08050" }, "has": {
#     "skin": {},                                  nothing of his own to draw: his sprite shows what he has
#     "body.male":      its skin { "asset": "body_m", "layer": 0, "colors": { "skin": "origem" } }
#     "hair.dreads":    its skin { "asset": "dreads", "layer": 2 }
#     "outfit.jacket":  its skin { "asset": "jacket", "layer": 3, "colors": { "main": "tribo" } }
#     "outfit.helmet":  its skin { "asset": "helmet", "layer": 4, "hides": ["hair"] }
#     "outfit.cape":    its skin { "layers": [ { "asset": "cape_back", "layer": -1 }, { "asset": "cape", "layer": 5 } ] } }
#
#   colors   a value with no `#` is a role: the colour a Thing above gives by that name in its own `colors`, the
#            nearest first (`StarThing.role`). The part says which key takes which role; who has it says the colour.
#   layers   a skin of many layers: one map for each, with what it writes of `asset`, `glyph`, `legend`, `colors`,
#            `offset` and `layer`, and the skin's own for what it does not.
#   hides    the names of the Things whose drawing it hides, as `is_` takes them: the helmet knows it hides the hair,
#            and the hair knows nothing.
#
# The first skin a Thing has puts one SpriteThing2D on its node, with the picture of all of it; `sheet`
# (`[columns, rows]`) cuts it when the images are sheets of frames, all of one size. A Thing drawn only in glyphs
# puts no node. A game changes the colours of a sprite by `SpriteThing2D.repaint`, and sets it again, after a part
# came or left, by `Thing2D.refresh`.
extends StarThing

## The fields a layer may write, and takes from its skin when it does not.
const FIELDS: Array[String] = ["asset", "colors", "glyph", "legend", "offset", "layer"]

func mount(on: Node2D) -> void:
	if host != null and host.has_(&"skin")[0] != self:
		return
	var whole: Drawing = _whole()
	if whole.has_glyphs() and not whole.has_picture():
		return
	var sprite := SpriteThing2D.new()
	sprite.thing = self
	on.add_child(sprite)
	refresh(on)

func refresh(on: Node2D) -> void:
	var sprite: Sprite2D = Thing2D.piece_of(on, self) as Sprite2D
	if sprite == null:
		return
	var whole: Drawing = _whole()
	sprite.texture = whole.texture()
	sprite.offset = whole.center()
	var sheet: Vector2 = StarThing.point_of(own("sheet"), Vector2.ONE)
	sprite.hframes = maxi(1, int(sheet.x))
	sprite.vframes = maxi(1, int(sheet.y))

func draw(on: Drawing) -> void:
	var again: Variant = on.colors_for(self)
	for entry: Dictionary in _entries():
		var written: Variant = again if again != null else entry.get("colors")
		var layer: int = int(entry.get("layer", 0))
		var offset: Vector2 = StarThing.point_of(entry.get("offset"))
		var asset: String = String(entry.get("asset", ""))
		if asset != "":
			on.put_sprite(self, asset, colors_by_role(written), layer, offset)
		else:
			on.put_glyphs(self, _cells_of(entry, written, Vector2i(offset)), layer)
	var hides: Variant = own("hides")
	if hides is Array and not (hides as Array).is_empty():
		on.hide(self, hides)

func problems() -> Array[String]:
	var out: Array[String] = []
	var layers: Variant = own("layers")
	if layers != null and not layers is Array:
		out.append("%s has `layers` that are no list: one map for each layer" % __name__)
	var hides: Variant = own("hides")
	if hides != null and not hides is Array:
		out.append("%s has `hides` that is no list: the names of the Things it hides" % __name__)
	elif hides is Array:
		for name: Variant in hides:
			if God.things.resolve_type(String(name)) == null:
				out.append("%s hides '%s', and no module has a Thing of that name" % [__name__, name])
	for entry: Dictionary in _entries():
		out.append_array(_problems_of(entry))
	return out

## The picture of its Thing, all its parts drew, as a texture; null when it shows none, as a Thing of glyphs.
func texture() -> Texture2D:
	return _whole().texture()

## Its own character and its colours, each key with its Color (a palette's colours, when `colors` names one), for a
## game that draws in characters: `{ "glyph": "@", "lines": ["@"], "legend": [], "colors": { "main": Color(...) } }`;
## `glyph` is as written (a character, or the lines of a drawing); an empty glyph when it is an image.
func glyph() -> Dictionary:
	var written_glyph: Variant = own("glyph")
	return {
		"glyph": written_glyph if written_glyph is Array else (String(written_glyph) if written_glyph != null else ""),
		"lines": _lines(written_glyph), "legend": _lines(own("legend")), "colors": _colors_of(own("colors")),
	}

## Each cell its Thing draws, all its parts together, top to bottom and left to right, with no empty one:
## `{ "x", "y", "glyph", "key", "color" }`, the key the legend gives it (the first of `colors` with no legend) and
## that key's Color (white when it has none).
func cells() -> Array[Dictionary]:
	return _whole().cells()

# --- Internals ---

# The drawing of its Thing, or of itself alone when it is in none.
func _whole() -> Drawing:
	return StarThing.drawing_of(host if host != null else self)

# What it draws, one map for each layer: its own fields, or those of each entry of `layers`, which takes from the
# skin what it does not write. A skin that writes nothing draws nothing: its Thing is drawn by what it has.
func _entries() -> Array[Dictionary]:
	var mine: Dictionary = {}
	for field: String in FIELDS:
		var value: Variant = own(field)
		if value != null:
			mine[field] = value
	var out: Array[Dictionary] = []
	var written: Variant = own("layers")
	if written is Array and not (written as Array).is_empty():
		for entry: Variant in written:
			if entry is Dictionary:
				var one: Dictionary = mine.duplicate()
				one.merge(entry, true)
				out.append(one)
	elif String(mine.get("asset", "")) != "" or not _lines(mine.get("glyph")).is_empty():
		out.append(mine)
	return out

func _problems_of(entry: Dictionary) -> Array[String]:
	var asset: String = String(entry.get("asset", ""))
	var lines: Array[String] = _lines(entry.get("glyph"))
	if asset == "" and lines.is_empty():
		return ["%s has a layer with no asset and no glyph: a layer is an image or a character" % __name__]
	if asset != "" and Drive.texture(asset) == null:
		return ["%s names the asset '%s', and no module has its image" % [__name__, asset]]
	var legend: Array[String] = _lines(entry.get("legend"))
	if asset != "" or legend.is_empty():
		return []
	var out: Array[String] = []
	if legend.map(func(l: String) -> int: return l.length()) != lines.map(func(l: String) -> int: return l.length()):
		out.append("%s has a legend of another shape than its glyph: one letter for each cell" % __name__)
	var written: Variant = entry.get("colors")
	if written is Dictionary:
		var missing: Array[String] = []
		for line: String in legend:
			for key: String in line:
				if key != " " and not (written as Dictionary).has(key) and not missing.has(key):
					missing.append(key)
		if not missing.is_empty():
			out.append("%s has the keys %s in its legend, and no colour for them" % [__name__, ", ".join(missing)])
	return out

# The colours of a glyph, each key with its Color: a palette's when `written` names one, a role's when a value does.
func _colors_of(written: Variant) -> Dictionary:
	if written is String or written is StringName:
		var palette: Palette = God.media.palette(String(written))
		return palette.colors().duplicate() if palette != null else {}
	if written is Dictionary:
		return colors_by_role(written)
	return {}

# The cells of a layer of glyphs, moved by `offset`.
func _cells_of(entry: Dictionary, written: Variant, offset: Vector2i) -> Array[Dictionary]:
	var colors: Dictionary = _colors_of(written)
	var first: String = String(colors.keys()[0]) if not colors.is_empty() else ""
	var lines: Array[String] = _lines(entry.get("glyph"))
	var legend: Array[String] = _lines(entry.get("legend"))
	var out: Array[Dictionary] = []
	for y: int in lines.size():
		for x: int in lines[y].length():
			var letter: String = lines[y][x]
			var key: String = first
			if not legend.is_empty():
				key = legend[y][x] if y < legend.size() and x < legend[y].length() else " "
			if letter == " " or key == " ":
				continue
			out.append({ "x": x + offset.x, "y": y + offset.y, "glyph": letter, "key": key,
				"color": colors.get(key, Color.WHITE) })
	return out

# A glyph or a legend as lines: one character is one line, an array its lines, nothing none.
static func _lines(written: Variant) -> Array[String]:
	var out: Array[String] = []
	if written is Array:
		for line: Variant in written:
			out.append(String(line))
	elif written != null and String(written) != "":
		out.append(String(written))
	return out

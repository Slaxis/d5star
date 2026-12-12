# StarThing.skin — how a Thing is dressed (StarThings, D39; the author: "é a logica dos chromas da lib recolorindo
# qualquer textura. então nesse release da D5star todos eles já tem q voltar a \"vestir\" os personagens da maneira
# certa"). A skin is one of two:
#
#   an image   `asset`, the id of a sprite, painted by its chroma with `colors` (a map of the chroma's keys, or the id
#              of a palette, as `God.media.paint` takes them); it puts a SpriteThing2D on the node of its Thing, at
#              its `offset`, cut in `sheet` (`[columns, rows]`) when the image is a sheet of frames;
#   a glyph    `glyph`, a character or the lines of a drawing in characters (D40), with `colors` by the same keys: no
#              node, for a game that draws in characters, as the grid of Pocket Festival, which reads it by `glyph()`
#              or cell by cell by `cells()`. A drawing of many lines has a `legend`, lines of the same shape, whose
#              letter in each cell is the key of its colour ("c" the face, "b" the body...); a space is a cell left
#              empty. With no legend, every cell takes the first key of `colors`.
#
# Its fields are its own; a game changes the colours of a sprite by `SpriteThing2D.repaint`.
extends StarThing

func mount(on: Node2D) -> void:
	if String(own("asset") if own("asset") != null else "") == "":
		return
	var sprite := SpriteThing2D.new()
	sprite.thing = self
	on.add_child(sprite)
	refresh(on)

func refresh(on: Node2D) -> void:
	var sprite: Sprite2D = Thing2D.piece_of(on, self) as Sprite2D
	if sprite == null:
		return
	sprite.texture = texture()
	var sheet: Vector2 = StarThing.point_of(own("sheet"), Vector2.ONE)
	sprite.hframes = maxi(1, int(sheet.x))
	sprite.vframes = maxi(1, int(sheet.y))
	sprite.position = StarThing.point_of(own("offset"))

func problems() -> Array[String]:
	var asset: String = String(own("asset")) if own("asset") != null else ""
	var lines: Array[String] = _lines(own("glyph"))
	if asset == "" and lines.is_empty():
		return ["%s has no asset and no glyph: a skin is an image or a character" % thing_id]
	if asset != "" and Drive.texture(asset) == null:
		return ["%s names the asset '%s', and no module has its image" % [thing_id, asset]]
	var legend: Array[String] = _lines(own("legend"))
	if legend.is_empty():
		return []
	var out: Array[String] = []
	if legend.map(func(l: String) -> int: return l.length()) != lines.map(func(l: String) -> int: return l.length()):
		out.append("%s has a legend of another shape than its glyph: one letter for each cell" % thing_id)
	var written: Variant = own("colors")
	if written is Dictionary:
		var missing: Array[String] = []
		for line: String in legend:
			for key: String in line:
				if key != " " and not (written as Dictionary).has(key) and not missing.has(key):
					missing.append(key)
		if not missing.is_empty():
			out.append("%s has the keys %s in its legend, and no colour for them" % [thing_id, ", ".join(missing)])
	return out

## Its image painted with its colours; null when it is a glyph.
func texture() -> Texture2D:
	var asset: String = String(own("asset")) if own("asset") != null else ""
	if asset == "":
		return null
	return God.media.paint(asset, StarThing.colors_of(own("colors")))

## Its character and its colours, each key with its Color (a palette's colours, when `colors` names one), for a game
## that draws in characters: `{ "glyph": "@", "lines": ["@"], "legend": [], "colors": { "main": Color(...) } }`;
## `glyph` is as written (a character, or the lines of a drawing); an empty glyph when it is an image.
func glyph() -> Dictionary:
	var out: Dictionary = {}
	var written: Variant = own("colors")
	if written is String or written is StringName:
		var palette: Palette = God.media.palette(String(written))
		if palette != null:
			out = palette.colors().duplicate()
	elif written is Dictionary:
		out = StarThing.colors_of(written)
	var written_glyph: Variant = own("glyph")
	return {
		"glyph": written_glyph if written_glyph is Array else (String(written_glyph) if written_glyph != null else ""),
		"lines": _lines(written_glyph), "legend": _lines(own("legend")), "colors": out,
	}

## Each cell it draws, left to right and top to bottom, with no empty one: `{ "x", "y", "glyph", "key", "color" }`, the
## key the legend gives it (the first of `colors` with no legend) and that key's Color (white when it has none).
func cells() -> Array[Dictionary]:
	var drawn: Dictionary = glyph()
	var colors: Dictionary = drawn["colors"]
	var first: String = String(colors.keys()[0]) if not colors.is_empty() else ""
	var legend: Array[String] = drawn["legend"]
	var out: Array[Dictionary] = []
	var lines: Array[String] = drawn["lines"]
	for y: int in lines.size():
		for x: int in lines[y].length():
			var letter: String = lines[y][x]
			var key: String = first
			if not legend.is_empty():
				key = legend[y][x] if y < legend.size() and x < legend[y].length() else " "
			if letter == " " or key == " ":
				continue
			out.append({ "x": x, "y": y, "glyph": letter, "key": key, "color": colors.get(key, Color.WHITE) })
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

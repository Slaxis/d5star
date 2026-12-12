# StarThing.skin — how a Thing is dressed (StarThings, D39; the author: "é a logica dos chromas da lib recolorindo
# qualquer textura. então nesse release da D5star todos eles já tem q voltar a \"vestir\" os personagens da maneira
# certa"). A skin is one of two:
#
#   an image   `asset`, the id of a sprite, painted by its chroma with `colors` (a map of the chroma's keys, or the id
#              of a palette, as `God.media.paint` takes them); it puts a SpriteThing2D on the node of its Thing, at
#              its `offset`, cut in `sheet` (`[columns, rows]`) when the image is a sheet of frames;
#   a glyph    `glyph`, a character, with `colors` by the same keys: no node, for a game that draws in characters, as
#              the grid of Pocket Festival, which reads it by `glyph()`.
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
	var glyph: String = String(own("glyph")) if own("glyph") != null else ""
	if asset == "" and glyph == "":
		return ["%s has no asset and no glyph: a skin is an image or a character" % thing_id]
	if asset != "" and Drive.texture(asset) == null:
		return ["%s names the asset '%s', and no module has its image" % [thing_id, asset]]
	return []

## Its image painted with its colours; null when it is a glyph.
func texture() -> Texture2D:
	var asset: String = String(own("asset")) if own("asset") != null else ""
	if asset == "":
		return null
	return God.media.paint(asset, StarThing.colors_of(own("colors")))

## Its character and its colours, each key with its Color (a palette's colours, when `colors` names one), for a game
## that draws in characters: `{ "glyph": "@", "colors": { "main": Color(...) } }`; an empty glyph when it is an image.
func glyph() -> Dictionary:
	var out: Dictionary = {}
	var written: Variant = own("colors")
	if written is String or written is StringName:
		var palette: Palette = God.media.palette(String(written))
		if palette != null:
			out = palette.colors().duplicate()
	elif written is Dictionary:
		out = StarThing.colors_of(written)
	return { "glyph": String(own("glyph")) if own("glyph") != null else "", "colors": out }

# Drawing — the sheet where a Thing is drawn (StarThings, D41, sw1:R17: "a thing que desenha [...] tem q desenhar
# todas as things do host conjuntamente [...] essa lógica é D5Star"; the author: "isso é analogo ao StarThing.mount. é
# o StarThing.draw. Todo host sabe se desenhar recursivamente buscando skins").
#
#   var drawing: Drawing = StarThing.drawing_of(ze)   # every part of Zé, and of what Zé has, drew itself on it
#   drawing.texture()                                 # one image of all of it, kept
#   drawing.cells()                                   # or its cells, for a game that draws in characters
#
# Nobody mediates: the sheet goes down the Thing, and each StarThing it finds draws itself on it (`StarThing.draw`),
# as each mounts itself on a node. A Thing with no part of its own to draw, Zé, is drawn by what it has: his body,
# his hair, his jacket, each a Thing with its `skin`; and the hair has what it has drawn the same way, down the tree.
# A Thing that is not there is not drawn: the arm he lost is a Thing that left his `has`.
#
# What a part puts is a layer: a sprite painted, an image of the part's own making, or cells of characters, on a
# `layer`, the lowest drawn first and, on the same layer, the first put first. A part may put many (a cape, one
# behind the body and one in front), and may hide what others drew, by the name of the Things they are in (the helmet
# hides the hair: "eu conheço quem eu escondo e quem é escondido nao precisa esconder").
#
# One Thing is left out: one with a body of its own, a `collider` in its `has`. It is a node of its own and mounts by
# itself (the sword that falls, the person inside the tribe).
#
# A sheet is data, as the Thing: it is filled and read where the Thing is played. Who paints a sprite and keeps a
# picture is the `painter` God hands it at boot, the media hub, as it hands the catalog to the Things (D14a): the
# sheet never calls God, a layer above it. Its texture is made on the main thread, and kept by what it shows, so two
# Things that look the same share one image.
extends RefCounted
class_name Drawing

## Who paints a sprite (`painted(asset, colors) -> Image`) and keeps what a sheet made of its picture
## (`composed(key, make) -> Dictionary`): the media hub, handed by God at boot.
static var painter: Object = null

## The Thing drawn.
var of: Thing = null

var _layers: Array[Dictionary] = []   # what the parts put, in the order they put it
var _hides: Array[Dictionary] = []    # { "host": the Thing whose part hides, "names": what it hides }
var _under: Array[Thing] = []         # the Things from the one drawn, not counted, down to the one whose parts draw now
var _colors: Dictionary = {}          # a part -> the colours it is painted with this time (`SpriteThing2D.repaint`)
var _made: Dictionary = {}            # its picture, once put together

# --- Filling: the sheet goes down the Thing ---

## Draws `thing` on it: each StarThing it has draws itself, and each other Thing it has is drawn the same way; one
## with a body of its own is left out.
func draw(thing: Thing) -> void:
	if thing == null:
		return
	for inside: Thing in thing.has_():
		if inside is StarThing:
			(inside as StarThing).draw(self)
		elif inside.has_(&"collider").is_empty():
			_under.append(inside)
			draw(inside)
			_under.pop_back()

# --- What a part puts (`StarThing.draw`) ---

## The sprite `asset`, painted by its chroma with `colors` (`God.media.paint`), on `layer`, its centre at `offset`
## from the centre of the Thing drawn.
func put_sprite(by: StarThing, asset: String, colors: Variant = {}, layer: int = 0, offset: Vector2 = Vector2.ZERO) -> void:
	if asset == "":
		return
	_put(by, layer, { "asset": asset, "colors": colors, "offset": offset,
		"key": "%s|%s|%d|%s" % [asset, var_to_str(colors), layer, offset] })

## An image of the part's own making, on `layer`, its centre at `offset`. `key` says what it shows, for the picture
## to be kept; with none, the picture is put together again each time it is asked.
func put_image(by: StarThing, image: Image, layer: int = 0, offset: Vector2 = Vector2.ZERO, key: String = "") -> void:
	if image == null or image.is_empty():
		return
	_put(by, layer, { "image": image, "offset": offset,
		"key": "%s|%d|%s" % [key, layer, offset] if key != "" else "" })

## Cells of characters, each `{ "x", "y", "glyph", "key", "color" }`, on `layer`: a cell of a higher layer takes the
## place of the one under it.
func put_glyphs(by: StarThing, cells: Array, layer: int = 0) -> void:
	if cells.is_empty():
		return
	_put(by, layer, { "cells": cells })

## Hides what the Things named `names` drew, and what the Things they have drew: each a name as `is_` takes it. What
## hides is never hidden by itself, nor what is under the same Thing.
func hide(by: StarThing, names: Array) -> void:
	_hides.append({ "host": by.host if by != null else null, "names": names })

## The colours `by` is painted with this time, when the game gave them (`SpriteThing2D.repaint`); null to use its own.
func colors_for(by: StarThing) -> Variant:
	return _colors.get(by)

# --- What it shows ---

## The layers shown, the lowest first: those no part hid.
func layers() -> Array[Dictionary]:
	var shown: Array[Dictionary] = []
	for layer: Dictionary in _layers:
		if not _hidden(layer):
			shown.append(layer)
	shown.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["layer"] < b["layer"] or (a["layer"] == b["layer"] and a["order"] < b["order"]))
	return shown

## Whether it shows a sprite or an image.
func has_picture() -> bool:
	for layer: Dictionary in layers():
		if not layer.has("cells"):
			return true
	return false

## Whether it shows cells of characters.
func has_glyphs() -> bool:
	for layer: Dictionary in layers():
		if layer.has("cells"):
			return true
	return false

## Its picture, the sprites and the images of its layers put together, a new image; empty when it shows none.
func picture() -> Image:
	return _compose()["image"]

## Its picture as a texture, kept until the module changes by what it shows; null when it shows none.
func texture() -> Texture2D:
	return _kept().get("texture")

## Where the centre of its picture is, from the centre of the Thing drawn: the `offset` of the Sprite2D that shows it.
func center() -> Vector2:
	return _kept().get("center", Vector2.ZERO)

## Its cells, the highest layer over the others, top to bottom and left to right.
func cells() -> Array[Dictionary]:
	var at: Dictionary = {}
	for layer: Dictionary in layers():
		for cell: Dictionary in layer.get("cells", []):
			at[Vector2i(int(cell["x"]), int(cell["y"]))] = cell
	var places: Array = at.keys()
	places.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.y < b.y or (a.y == b.y and a.x < b.x))
	var out: Array[Dictionary] = []
	for place: Vector2i in places:
		out.append(at[place])
	return out

## What its picture shows, as text: the same for two Things that look the same; "" when a part put an image with no
## key, and the picture cannot be kept.
func key() -> String:
	var said: PackedStringArray = []
	for layer: Dictionary in layers():
		if layer.has("cells"):
			continue
		if String(layer["key"]) == "":
			return ""
		said.append(layer["key"])
	return "\n".join(said)

# --- Internals ---

func _put(by: StarThing, layer: int, what: Dictionary) -> void:
	what["by"] = by
	what["layer"] = layer
	what["order"] = _layers.size()
	what["under"] = _under.duplicate()
	_layers.append(what)
	_made.clear()

# Whether a part hid `layer`: one of the Things it is under is named by a part of another Thing.
func _hidden(layer: Dictionary) -> bool:
	var under: Array = layer["under"]
	for hide: Dictionary in _hides:
		if under.has(hide["host"]):
			continue
		for owner: Thing in under:
			for name: Variant in hide["names"]:
				if owner.is_(StringName(String(name))):
					return true
	return false

func _kept() -> Dictionary:
	if _made.is_empty():
		var said: String = key()
		_made = painter.call("composed", said, _make) if said != "" and painter != null else _make()
	return _made

func _make() -> Dictionary:
	var composed: Dictionary = _compose()
	var image: Image = composed["image"]
	return { "texture": ImageTexture.create_from_image(image) if not image.is_empty() else null,
		"center": composed["center"] }

func _painted(asset: String, colors: Variant) -> Image:
	return painter.call("painted", asset, colors) as Image if painter != null else null

# The picture and its centre: each layer painted, its centre at its offset, on an image the size of all of them.
func _compose() -> Dictionary:
	var painted: Array[Dictionary] = []
	var all := Rect2()
	for layer: Dictionary in layers():
		if layer.has("cells"):
			continue
		var image: Image = layer["image"] if layer.has("image") else _painted(layer["asset"], layer["colors"])
		if image == null or image.is_empty():
			continue
		var size := Vector2(image.get_size())
		var rect := Rect2(Vector2(layer["offset"]) - size / 2.0, size)
		all = rect if painted.is_empty() else all.merge(rect)
		if image.get_format() != Image.FORMAT_RGBA8:
			image = image.duplicate() as Image
			image.convert(Image.FORMAT_RGBA8)
		painted.append({ "image": image, "rect": rect })
	if painted.is_empty():
		return { "image": Image.new(), "center": Vector2.ZERO }
	var out: Image = Image.create_empty(ceili(all.size.x), ceili(all.size.y), false, Image.FORMAT_RGBA8)
	for one: Dictionary in painted:
		var image: Image = one["image"]
		out.blend_rect(image, Rect2i(Vector2i.ZERO, image.get_size()),
			Vector2i(((one["rect"] as Rect2).position - all.position).round()))
	return { "image": out, "center": all.get_center() }

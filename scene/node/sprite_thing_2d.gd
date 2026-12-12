# SpriteThing2D — the Sprite2D of the shelf (StarThings, D39): the skin of a Thing, painted by the chroma, put on its
# node by the part `skin`, which it holds.
extends Sprite2D
class_name SpriteThing2D

## The part this sprite is: its `skin`.
var thing: Thing = null

## Paints its image again with `colors`: a map of the chroma's keys, each a Color or `"#rrggbb"`, or the id of a
## palette: the clown's colours change with his costume, the ball turns orange when it rushes.
func repaint(colors: Variant) -> void:
	if thing == null:
		return
	var asset: String = String(thing.attr("asset", ""))
	if asset != "":
		texture = God.media.paint(asset, StarThing.colors_of(colors))

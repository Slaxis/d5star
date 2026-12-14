# SpriteThing2D — the Sprite2D of the shelf (StarThings, D39): the picture of a Thing, all its parts drew (D41), put on
# its node by its first `skin`, which it holds.
extends Sprite2D
class_name SpriteThing2D

## The part this sprite is: its `skin`.
var thing: Thing = null

## Paints it again with `colors` in the place of its skin's: a map of the chroma's keys, each a Color, `"#rrggbb"` or
## a role, or the id of a palette: the clown's colours change with his costume, the ball turns orange when it rushes.
## The rest of the Thing is drawn as it is (D41).
func repaint(colors: Variant) -> void:
	var skin: StarThing = thing as StarThing
	if skin == null:
		return
	var whole: Drawing = StarThing.drawing_of(skin.host if skin.host != null else skin, { skin: colors })
	texture = whole.texture()
	offset = whole.center()

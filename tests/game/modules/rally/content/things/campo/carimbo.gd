# StarThing.carimbo — a stamp, a part of the rally's own module that draws its own way (StarThings, D41): a module
# brings a part that draws as the library brings the skin, its JSON and its script, and the library changes nothing.
# It puts one black pixel on its layer, an image of its own making, and says what it shows for the picture to be kept.
extends StarThing

func draw(on: Drawing) -> void:
	var dot: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
	dot.set_pixel(0, 0, Color.BLACK)
	on.put_image(self, dot, int(own("layer")) if own("layer") != null else 0, Vector2(-0.5, -0.5), "carimbo")

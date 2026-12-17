# StarThing.point_light — the light a Thing has (StarThings, D38, tcs:R4): it puts a LightThing2D on the node of its
# Thing, round, fading from its centre to its `radius`, of its `color` (`"#rrggbb"`) and `energy`, at its `offset`
# (`[x, y]`). Its numbers are its own: a Thing's `color` is often something else. A Thing may have many lights.
extends StarThing

func mount(on: Node2D) -> void:
	var light := LightThing2D.new()
	light.thing = self
	on.add_child(light)
	refresh(on)

func refresh(on: Node2D) -> void:
	var light: PointLight2D = Thing2D.piece_of(on, self) as PointLight2D
	if light == null:
		return
	light.color = StarThing.color_of(own("color"), Color.WHITE)
	light.energy = float(own("energy")) if own("energy") != null else 1.0
	light.position = StarThing.point_of(own("offset"))
	var radius: float = maxf(1.0, float(own("radius"))) if own("radius") != null else 64.0
	light.texture = _round(radius)

func problems() -> Array[String]:
	if own("radius") != null and float(own("radius")) <= 0.0:
		return ["%s has a radius of %s, and a light needs one above 0" % [__name__, own("radius")]]
	return []

# A round texture of `radius`, white at its centre and clear at its edge.
func _round(radius: float) -> Texture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color.WHITE)
	fade.set_color(1, Color(1, 1, 1, 0))
	var made := GradientTexture2D.new()
	made.gradient = fade
	made.fill = GradientTexture2D.FILL_RADIAL
	made.fill_from = Vector2(0.5, 0.5)
	made.fill_to = Vector2(1.0, 0.5)
	made.width = int(ceil(radius * 2.0))
	made.height = made.width
	return made

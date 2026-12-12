# StarThing.collision_shape.rectangle_shape — a rectangle of `width` by `height` (StarThings, D37).
extends "collision_shape.gd"

func _shape() -> Shape2D:
	var made := RectangleShape2D.new()
	made.size = Vector2(_size("width"), _size("height"))
	return made

func _sizes() -> Array[String]:
	return ["width", "height"]

# StarThing.collision_shape.capsule_shape — a standing capsule of `radius` and `height`, its whole height with the round
# ends (StarThings, D37).
extends "collision_shape.gd"

func _shape() -> Shape2D:
	var made := CapsuleShape2D.new()
	made.radius = _size("radius")
	made.height = maxf(_size("height"), _size("radius") * 2.0)
	return made

func _sizes() -> Array[String]:
	return ["radius", "height"]

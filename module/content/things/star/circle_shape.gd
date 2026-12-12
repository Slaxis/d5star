# StarThing.collision_shape.circle_shape — a circle of `radius` (StarThings, D37).
extends "collision_shape.gd"

func _shape() -> Shape2D:
	var made := CircleShape2D.new()
	made.radius = _size("radius")
	return made

func _sizes() -> Array[String]:
	return ["radius"]

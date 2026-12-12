# StarThing.collision_shape.segment_shape — a segment from `a` to `b`, a part of the rally's own module (StarThings,
# D37): a module brings a part of a node the way the library brings its own, its JSON and its script, and the library
# changes nothing.
extends "res://addons/d5star/module/content/things/star/collision_shape.gd"

func _shape() -> Shape2D:
	var made := SegmentShape2D.new()
	made.a = StarThing.point_of(own("a"))
	made.b = StarThing.point_of(own("b"))
	return made

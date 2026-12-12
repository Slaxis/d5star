# StarThing.collision_shape — the shape a body collides with (StarThings, D37, tcs:R4): it puts a CollisionShape2D on
# the node of its Thing, at its `offset` (`[x, y]`, the centre when unsaid). Its heirs say the shape and its size, which
# is its own and never its Thing's (a Thing's `width` is often something else):
#
#   rectangle_shape   width, height
#   circle_shape      radius
#   capsule_shape     radius, height
#
# A Thing may have many shapes; a shape with no size is said at boot.
extends StarThing

## The shape of Godot it makes, new, sized; its heir answers it.
func _shape() -> Shape2D:
	return null

## The keys of its size; its heir answers them.
func _sizes() -> Array[String]:
	return []

func mount(on: Node2D) -> void:
	var piece := CollisionShape2D.new()
	on.add_child(piece)
	piece.set_meta(&"star_thing", self)
	refresh(on)

func refresh(on: Node2D) -> void:
	for child: Node in on.get_children():
		if child is CollisionShape2D and child.get_meta(&"star_thing", null) == self:
			(child as CollisionShape2D).shape = _shape()
			(child as CollisionShape2D).position = StarThing.point_of(own("offset"))

func problems() -> Array[String]:
	var missing: Array[String] = []
	for key: String in _sizes():
		var written: Variant = own(key)
		if written == null or float(written) <= 0.0:
			missing.append(key)
	if missing.is_empty():
		return []
	return ["%s has no %s" % [thing_id, ", ".join(missing)]]

func _size(key: String) -> float:
	return maxf(0.0, float(own(key))) if own(key) != null else 0.0

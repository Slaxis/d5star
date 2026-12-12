# StarThing.collider — a body of physics, the part that says what node its Thing becomes (StarThings, D37, tcs:R4).
# Its heirs answer the class: `rigid_body` a RigidThing2D, `static_body` a StaticThing2D, `area` an AreaThing2D,
# `character_body` a CharacterThing2D. Its numbers are its own, or else the field of the same name of its Thing, so an
# effect on the Thing moves them; a number nobody wrote leaves the node as Godot made it:
#
#   friction, bounce   the PhysicsMaterial of a rigid or a static body
#   mass, gravity      a rigid body's mass and gravity scale
#
# A Thing has one body: a second is said at boot, and the first written mounts.
extends StarThing

# The meta of a node whose touches are already said, so mounting again does not say them twice.
const _HEARD := &"star_thing_heard"

## The node of this body, new; its heir answers it.
func node() -> Node2D:
	return null

func mount(on: Node2D) -> void:
	refresh(on)
	_listen(on)

func refresh(on: Node2D) -> void:
	if on is RigidBody2D or on is StaticBody2D:
		var friction: Variant = own_or_host("friction")
		var bounce: Variant = own_or_host("bounce")
		if friction != null or bounce != null:
			var material: PhysicsMaterial = on.get("physics_material_override") as PhysicsMaterial
			if material == null:
				material = PhysicsMaterial.new()
				on.set("physics_material_override", material)
			if friction != null:
				material.friction = float(friction)
			if bounce != null:
				material.bounce = float(bounce)
	if on is RigidBody2D:
		var mass: Variant = own_or_host("mass")
		if mass != null:
			(on as RigidBody2D).mass = maxf(0.001, float(mass))
		var gravity: Variant = own_or_host("gravity")
		if gravity != null:
			(on as RigidBody2D).gravity_scale = float(gravity)

# Says each touch Godot tells the node to its Thing (Thing2D.touched): a rigid body reports its contacts, and an area
# what enters it.
func _listen(on: Node2D) -> void:
	if on is RigidBody2D:
		var body: RigidBody2D = on as RigidBody2D
		body.contact_monitor = true
		body.max_contacts_reported = maxi(body.max_contacts_reported, 8)
	if (on is RigidBody2D or on is Area2D) and not on.has_meta(_HEARD):
		on.set_meta(_HEARD, true)
		on.connect("body_entered", func(other: Node) -> void: Thing2D.touched(on, other, true))
		on.connect("body_exited", func(other: Node) -> void: Thing2D.touched(on, other, false))

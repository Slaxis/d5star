# StarThing.collider.rigid_body — the body that makes its Thing a RigidThing2D (StarThings, D37).
extends "collider.gd"

func node() -> Node2D:
	return RigidThing2D.new()

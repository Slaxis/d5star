# StarThing.collider.static_body — the body that makes its Thing a StaticThing2D (StarThings, D37).
extends "collider.gd"

func node() -> Node2D:
	return StaticThing2D.new()

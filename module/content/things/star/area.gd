# StarThing.collider.area — the body that makes its Thing a AreaThing2D (StarThings, D37).
extends "collider.gd"

func node() -> Node2D:
	return AreaThing2D.new()

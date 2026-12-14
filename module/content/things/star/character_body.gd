# StarThing.collider.character_body — the body that makes its Thing a CharacterThing2D (StarThings, D37).
extends "collider.gd"

func node() -> Node2D:
	return CharacterThing2D.new()

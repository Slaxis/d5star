# CharacterThing2D — the CharacterBody2D of the shelf (StarThings, D37): it holds a Thing, which its body part mounts
# on it (Thing2D.mount). Godot tells a character nothing of what it bumps into but what `move_and_slide` returns, so
# it moves by `slide()`, which says each touch that begins and ends to its Thing, as a RigidThing2D's do.
extends CharacterBody2D
class_name CharacterThing2D

## The Thing this node is.
var thing: Thing = null

# What it touched at its last slide, by instance id: the node.
var _touching: Dictionary = {}

## Moves as `move_and_slide` does, and says to its Thing each body it starts touching (`Event.body_entered`) and each
## it stops touching (`Event.body_exited`). Returns what `move_and_slide` returned.
func slide() -> bool:
	var moved: bool = move_and_slide()
	var now: Dictionary = {}
	for i: int in get_slide_collision_count():
		var other: Object = get_slide_collision(i).get_collider()
		if other is Node:
			now[other.get_instance_id()] = other
	for key: int in now:
		if not _touching.has(key):
			Thing2D.touched(self, now[key], true)
	for key: int in _touching:
		if not now.has(key) and is_instance_valid(_touching[key]):
			Thing2D.touched(self, _touching[key], false)
	_touching = now
	return moved

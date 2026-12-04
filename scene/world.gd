# World — a gameplay scene, a scene of a Universe (D11b, "o Universe é o
# agregado e o World é uma cena daquele Universe"). It is a Node, not a Node2D:
# what it shows is a child of its own, a Node2D for a board or a Node3D for a
# map ("E se eu quiser um mapa 3d?"). It reads the universe of the game,
# `universe`, and leaves the Flow with `go("transition_name")`.
@abstract
class_name World
extends Node

signal transition_requested(transition_name: String)

var scene_flow: SceneFlow = SceneFlow.new()

## The universe of the game, the one the module names (`The.universe`); null
## when it names none.
var universe: Universe:
	get:
		return The.universe

func go(transition_name: String) -> void:
	transition_requested.emit(transition_name)

func read(key: String) -> Record:
	return scene_flow.read(key)

func write(key: String, sel: Record) -> void:
	scene_flow.write(key, sel)

# Lifecycle hooks — Flow calls these around scene swaps. Default no-op.
func _on_enter(_session: Dictionary) -> void: pass
func _on_exit(_session: Dictionary) -> void: pass

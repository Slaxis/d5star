# The — the Blackboard. A shared, typed key/value store that flows between
# scenes: screens write Records to it, later screens and systems read them, and
# the Flow gates its own transitions on which keys are present.
#
# It keeps nothing of the module, so it has nothing to drop when the module
# changes: the rules are God's (`God.rules.current()`) and so are the scenes
# (`God.media.scene()`), cached by Drive's managers, which hear the change.
#
# Its session, the board and the Things, is its part of a saved match:
# The hands it in when `God.saves` asks, and takes it back on load. The
# saves never call The, which sits above them.
# Layer: The -> God -> Drive.
extends Node

# The key of The's part among the parts of a saved match.
const SAVE_KEY := "session"

var board: Dictionary = {}
## The universe of the game while it runs (D11b): the one the module names in
## its `game.json`, made and started by the Game at the boot; null when it names
## none. A World, the scene, reads it.
var universe: Universe = null

func _ready() -> void:
	God.saves.save_requested.connect(_hand_in)
	God.saves.load_completed.connect(_take_back)

# The save asks for every part: The's is its snapshot.
func _hand_in() -> void:
	God.saves.add_extras(SAVE_KEY, snapshot())

# The save is back: The takes its part, if the save has one.
func _take_back(extras: Dictionary) -> void:
	var part: Variant = extras.get(SAVE_KEY, {})
	if part is Dictionary:
		restore(part as Dictionary)

func next_scene(packed: PackedScene) -> void:
	if packed == null:
		Log.log(self, "error", "Next scene is null.")
		return
	var tree: SceneTree = get_tree()
	if tree == null:
		Log.log(self, "error", "SceneTree is not available.")
		return
	tree.call_deferred("change_scene_to_packed", packed)

# --- Memento: Save / Load ---

func _snapshot_data(node: Node) -> Dictionary:
	if node.has_method("get") and node.get("data") != null:
		var d: Variant = node.get("data")
		if d is Dictionary:
			return (d as Dictionary).duplicate(true)
	return {}

func snapshot() -> Dictionary:
	var save: Dictionary = {}
	save["board"] = board.duplicate(true)
	var entities: Array = []
	var tree: SceneTree = get_tree()
	if tree != null:
		for node: Node in tree.get_nodes_in_group("things"):
			if node == null:
				continue
			var entry: Dictionary = {}
			if node.has_method("get_data"):
				entry["id"]       = String(node.get("thing_id")) if node.get("thing_id") != null else ""
				entry["ancestor"] = String(node.get("ancestor"))  if node.get("ancestor")  != null else ""
				entry["data"]     = _snapshot_data(node)
			if not entry.is_empty():
				entities.append(entry)
	save["entities"] = entities
	return save

func restore(save: Dictionary) -> void:
	if save.is_empty():
		return
	var saved_board: Variant = save.get("board", null)
	if saved_board is Dictionary:
		board = (saved_board as Dictionary).duplicate(true)
	var entities: Variant = save.get("entities", null)
	if not entities is Array:
		return
	var specs: Array = []
	for entry: Variant in (entities as Array):
		if entry is Dictionary:
			specs.append(entry)
	if not specs.is_empty():
		God.things.load_types(specs)

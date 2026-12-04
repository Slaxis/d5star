# Game rules parsed from game.json.
extends Resource
class_name Codex

var id: String = ""
var name: String = ""
var version: String = ""
var flow: String = ""
## The universe of the game (D11b): the id of a Thing heir of `universe`, which
## the Game makes and starts at the boot; "" when the game names none.
var universe: String = ""

func is_empty() -> bool:
	return id == "" and name == "" and version == "" and flow == ""

func get_flow() -> String:
	return String(flow).strip_edges()

func get_universe() -> String:
	return String(universe).strip_edges().to_lower()

func is_valid() -> bool:
	return not is_empty() and get_flow() != ""

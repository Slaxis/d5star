# Driver.input — the keys of the player (D42): each action of its `actions` says how it is played and by which keys,
#   "actions": { "move": { "axis": ["A", "D"] }, "jump": { "press": ["Space"] }, "sprint": { "hold": ["Shift"] } }
# an axis from -1 (its first key) to 1 (its second), a button held, or a press that counts once, on the frame it goes
# down. The keys go to the project's input map the first time, under the action's name (an axis under `<action>:-` and
# `<action>:+`), unless the project already maps that name: the project's map wins.
extends Driver

const AXIS := "axis"
const HOLD := "hold"
const PRESS := "press"

var _was: Dictionary = {}

func fill(command: Dictionary, _host: Thing, _delta: float) -> void:
	var actions: Dictionary = attr("actions", {}) if attr("actions", {}) is Dictionary else {}
	for action: String in actions:
		var how: Dictionary = actions[action] if actions[action] is Dictionary else {}
		if how.has(AXIS):
			var keys: Array = how[AXIS] if how[AXIS] is Array else []
			command[action] = Input.get_axis(_mapped(action + ":-", keys.slice(0, 1)), _mapped(action + ":+", keys.slice(1, 2)))
		elif how.has(HOLD):
			command[action] = Input.is_action_pressed(_mapped(action, how[HOLD]))
		elif how.has(PRESS):
			var down: bool = Input.is_action_pressed(_mapped(action, how[PRESS]))
			command[action] = down and not bool(_was.get(action, false))
			_was[action] = down

# The action `name` of the input map, made from `keys` when the project does not map it yet.
static func _mapped(name: String, keys: Variant) -> StringName:
	var named := StringName(name)
	if InputMap.has_action(named):
		return named
	InputMap.add_action(named)
	for key_name: Variant in (keys if keys is Array else [keys]):
		var code: Key = OS.find_keycode_from_string(String(key_name))
		if code == KEY_NONE:
			push_error("Driver.input: no key '%s' for '%s'" % [key_name, name])
			continue
		var key := InputEventKey.new()
		key.physical_keycode = code
		InputMap.action_add_event(named, key)
	return named

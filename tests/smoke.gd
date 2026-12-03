# The smoke of the demo: each module of the demo's game boots as a game boots it, with no Thing left without a
# Def, valid rules, its flow and its scene. Exits 0 when all of it holds, 1 when not.
extends Node

const MODULES: Array[String] = ["rally", "rally_turbo"]

func _ready() -> void:
	var failed: Array[String] = []
	for module: String in MODULES:
		failed.append_array(_boots(module))
	for line: String in failed:
		print("FAIL ", line)
	print("smoke: %d module(s), %d failure(s)" % [MODULES.size(), failed.size()])
	get_tree().quit(1 if not failed.is_empty() else 0)

func _boots(module: String) -> Array[String]:
	var failed: Array[String] = []
	if not Drive.set_module(module):
		return ["%s: the module does not activate" % module]
	if not Drive.def_errors().is_empty():
		failed.append("%s: Things with no Def: %s" % [module, Drive.def_errors()])
	var rules: Codex = God.rules.current()
	if not rules.is_valid():
		failed.append("%s: the rules are not valid" % module)
		return failed
	var flows: KindDef = Drive.def("flow") as KindDef
	if flows == null or flows.get_thing(rules.get_flow()).is_empty():
		failed.append("%s: no flow '%s'" % [module, rules.get_flow()])
	if God.media.scene("quadra") == null:
		failed.append("%s: no scene 'quadra'" % module)
	return failed

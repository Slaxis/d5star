# RefsValidator: every id that a module's Things and Defs name points to a Thing
# of the def its field names, as the modules declare their fields in the Things
# of the def `ref` (see Refs). It reads the declarations and warns of what they
# name that does not exist, and of a declared field no Thing fills; then asks
# every Def what it finds wrong in itself, a KindDef in its Things, a Def of
# data, such as a game's rules, in its data: an id that points to nothing
# stops the boot (D12c, sw1:R1).
#
# Catches a typo like `"element": "scrapp"` in a mod, which the game would
# otherwise find by a crash, or never.
extends Validator
class_name RefsValidator

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var declared: Dictionary = _declared(hub, issues, [] as Array[String])
	for def_id: String in hub.defs():
		var def: Def = hub.def(def_id)
		if def != null:
			issues.append_array(def.unfilled(declared.get(def_id, {})))
	return issues

# An id that points to nothing stops the boot (D12c, sw1:R1): what each Def
# finds wrong in itself by the fields declared for it. So does a target written
# in snake case, saying how to write it (D71).
func stops(hub: ThingHub) -> Array[String]:
	var found: Array[String] = []
	var declared: Dictionary = _declared(hub, [] as Array[String], found)
	for def_id: String in hub.defs():
		var def: Def = hub.def(def_id)
		if def != null:
			found.append_array(def.issues(declared.get(def_id, {})))
	return found

# The fields each def declares that name a def of Things, def id -> fields;
# what is wrong in the declarations goes to `issues`, and a target in snake
# case, which stops the boot, to `wrong`.
func _declared(hub: ThingHub, issues: Array[String], wrong: Array[String]) -> Dictionary:
	var declared: Dictionary = {}
	var refs: KindDef = hub.def(Refs.DEF) as KindDef
	if refs == null:
		return declared
	for name: String in refs.ids():
		var fields: Variant = refs.get_thing(name).get("fields", {})
		if not fields is Dictionary:
			issues.append("ref '%s': its fields are no dictionary" % name)
			continue
		var def_id: String = Refs.def_of(name)
		if hub.def(def_id) == null:
			issues.append("ref '%s': no def has that id" % name)
			continue
		var good: Dictionary = {}
		for path: String in fields:
			var named: Dictionary = Refs.target(fields[path])
			var typed: String = "" if named.is_empty() else Refs.written_as(named["def"])
			if named.is_empty():
				issues.append("ref '%s': %s names no def" % [def_id, path])
			elif typed != "":
				wrong.append("ref '%s': %s writes '%s': write '%s' (D71)" % [def_id, path, named["def"], typed])
			elif named["def"] != Refs.CLASS and not hub.def(named["def"]) is KindDef:
				issues.append("ref '%s': %s names the def '%s', which holds no Things" % [
					def_id, path, named["def"]])
			else:
				good[path] = fields[path]
		declared[def_id] = good
	return declared

# DefDatabase: what is ready (D66). The Defs of the active modules, the provided ones and the KindDefs inferred for
# them, and each Thing by its qualname (D60) with its layers as they were written and the files that wrote them; the
# index of their names, `names` (D65); and what the reading and the placing refused, one line each, with its path.
# It neither reads nor places: the DefReader and the DefLayers fill it, once, and it only answers. A module made
# active makes a new one, so whoever holds this one reads it as it was.
#
# In Python it is `sys.modules`: what was imported, by its whole name, ready to be asked.
class_name DefDatabase
extends RefCounted

## The Defs by their id, the order they came in: the provided first, then the KindDefs inferred.
var defs: Dictionary = {}
## The ids of the KindDefs inferred for the active modules.
var inferred: Array[String] = []
## qualname -> the layers of the Thing of its last read, each as written, the lowest priority first (D60).
var things: Dictionary = {}
## qualname -> the files that wrote it, every layer, in the order read: a declaration of `Ref` too (D29).
var paths: Dictionary = {}
## The index of the names of the Things placed (D60, D65).
var names: Names = Names.new()

var _errors: Array[String] = []
var _error_paths: Array[String] = []

## Takes the lines one piece refused, after the ones before them.
func add_errors(lines: Array[String], paths_of_lines: Array[String]) -> void:
	_errors.append_array(lines)
	_error_paths.append_array(paths_of_lines)

## What the reading and the placing refused, one line each, with its path.
func errors() -> Array[String]:
	return _errors.duplicate()

## The file of each line of `errors()`, in the same order: where the Drive looks for the mod of the player that broke
## (D29).
func error_paths() -> Array[String]:
	return _error_paths.duplicate()

## The Def of an id; null when none. A table of a root type has its capital (D70): asked in snake case, it warns.
func get_def(def_id: String) -> Def:
	var id: String = def_id.strip_edges()
	var def: Def = defs.get(id, null)
	if def == null and defs.get(Id.type_of_file(id), null) is KindDef and id != Id.type_of_file(id):
		push_warning("[DefDatabase] no Def is '%s': the table of a root type has its capital, ask for '%s' (D70)" % [id, Id.type_of_file(id)])
	return def

func list_ids() -> Array[String]:
	var ids: Array[String] = []
	for k: String in defs.keys():
		ids.append(k)
	return ids

## The qualname of each Thing the active modules write, a template too, sorted: what the catalog compiles at the
## boot (D28, D60).
func thing_names() -> Array[String]:
	var out: Array[String] = []
	out.assign(things.keys())
	out.sort()
	return out

## The layers of a Thing, by its name or its whole id, each as it was written, the lowest priority first (Mesclar,
## J188): the catalog merges each over the one before, over what the Thing inherits. Copies; empty when no module
## has it, and for a declaration of `Ref`, which is no Thing of the catalog (D22).
func layers(thing_id: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var key: String = thing_id.strip_edges()
	if Refs.declares(key):
		return out
	var written: Variant = things.get(_found(key), null)
	if not written is Array:
		return out
	for layer: Dictionary in (written as Array):
		out.append(layer.duplicate(true))
	return out

## A Thing as its layers write it, each later layer's keys merged over the first's (Mesclar, J188), with the keys
## that place it. A copy; empty when no module has it.
func thing(thing_id: String) -> Dictionary:
	var written: Array[Dictionary] = layers(thing_id)
	if written.is_empty():
		return {}
	var out: Dictionary = written[0]
	for i: int in range(1, written.size()):
		out = Merge.merge(out, written[i]) as Dictionary
	return out

## The files that wrote a Thing, by its name or its id, every layer, in the order read: a declaration of `Ref` too.
## Empty when none did.
func paths_of(thing_id: String) -> Array[String]:
	var out: Array[String] = []
	out.assign(paths.get(_found(thing_id), []))
	return out

# The qualname a reference finds (D60), or the reference as it is kept when it finds none: a declaration of `Ref`,
# a native.
func _found(ref: String) -> String:
	var key: String = ref.strip_edges()
	if things.has(key):
		return key
	var q: String = names.resolve(ref)
	return q if q != "" else key

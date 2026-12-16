# HookValidator — a mechanic is a script that overrides the hooks of the
# library, and only them (J189). For the script of every Thing of the content,
# and each script of the game it extends on the way up to the library, it warns
# of:
#
#   - a method `_on_<name>` that is no hook of the library, in a script whose
#     library has hooks, as a Mechanic's: a typo such as `_on_thougth`, which
#     nobody would ever call;
#   - a method of the library it overrides that is no hook, such as `send`
#     or `attach`, which the library calls and counts on (`order` and
#     `priority`, its place among the Things of its host, any Thing may
#     write, D27);
#   - under a library script that names its hooks, a public method that is none
#     of them: a typo such as `scroe` for a card's `score`, which nobody would
#     ever call either. A helper of such a script starts with `_`;
#   - a mechanic that `listens` and has no `_on_received` of its own, in its
#     script or one up its chain (D10a): what it listens to reaches nobody. A
#     mechanic that listens to nothing, as an effect, needs none; nor does a
#     template, a Thing written `abstract`, which is never made (D23, sw1:R12):
#     each heir is asked for itself, with the `listens` it inherits.
#
# The library is D5Star and the script of every native a game registers in its
# `d5star.json`, as C4RD5's `card`: so a card that overrides `cost`, a tool of
# its native, is named too. A hook is a method of the library whose name starts
# with `_on_`, or one a library script names in its constant `HOOKS`, as the
# card names `can`, `resolve`, `score` and `targets`. The methods are read from
# the source of each script, the top-level `func` lines; a script with no
# source, as in an exported game, is read compiled, the methods it declares
# itself, and gets the same answers (D50, tcs:R8).
extends Validator
class_name HookValidator

const HOOK := "_on_"
const LIBRARY := "res://addons/d5star/"
# The constant in which a library script names the hooks that do not start
# with `_on_`.
const NAMED := "HOOKS"
# The constant in which a library script names hooks and leaves the rest open:
# its heirs override those and may still write methods of their own, as a
# game's pilot writes `fill` and the calls its game makes of it (D47, tcs:R6).
const NAMED_OPEN := "OPEN_HOOKS"
# The one hook of a mechanic (D10a).
const RECEIVED := "_on_received"
# The methods of the library any Thing may override, with no `_on_` (D27).
const OPEN: Array[String] = ["order", "priority"]

var _func: RegEx = RegEx.create_from_string("(?m)^(?:static\\s+)?func\\s+([A-Za-z_][A-Za-z0-9_]*)")
# The methods of each script read, by its path.
var _read: Dictionary = {}
# The paths of the scripts of the natives, which count as library.
var _natives: Dictionary = {}

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	_read_natives()
	var done: Dictionary = {}
	for raw: Dictionary in content():
		var written: String = String(raw.get("id", "")).strip_edges().to_lower()
		var id: String = Thing.name_of(written)
		if id == "" or Drive.is_native(id) or done.has(id):
			continue
		done[id] = true
		var script: Script = Drive.script_by_id(id)
		if script != null:
			issues.append_array(_check(written, script))
		var deaf: String = deaf_type(written, hub.resolve_type(id) if hub != null else null)
		if deaf != "":
			issues.append(deaf)
	return issues

## What it says of the Thing `written`, of the type `type`, as `deaf` says it,
## by the `listens` the type holds, its own or inherited. "" for a template
## (`abstract`): it is never made, so it hears nothing and needs no hook, and
## each of its heirs is asked for itself (D23).
func deaf_type(written: String, type: ThingType) -> String:
	if type == null or type.is_abstract or not type.data.has("listens"):
		return ""
	return deaf(written, Drive.script_by_id(type.script_id), type.data["listens"])

## What it says of the Thing `written`, born of `script`, that listens to
## `listens`: "" when the script, or one up its chain under the natives,
## writes `_on_received`, or when it listens to nothing.
func deaf(written: String, script: Script, listens: Variant) -> String:
	if not listens is Array or (listens as Array).is_empty():
		return ""
	if _natives.is_empty():
		_read_natives()
	var at: Script = script
	while at != null and not _natives.has(at.resource_path):
		if _methods(at).has(RECEIVED):
			return ""
		at = at.get_base_script()
	return "Thing '%s': listens to %s and writes no %s, so nobody hears them" % [
		written, ", ".join(listens as Array), RECEIVED]

# What is wrong with the methods of `script`, the script of the Thing `written`.
func _check(written: String, script: Script) -> Array[String]:
	var own: Array[String] = []
	var library: Dictionary = {}
	var named: Array[String] = []
	var open: Array[String] = []
	var base: String = ""
	var at: Script = script
	while at != null:
		var methods: Array[String] = _methods(at)
		if _is_library(at):
			if base == "":
				base = at.get_global_name()
			for method: String in methods:
				library[method] = true
			var given: Variant = at.get_script_constant_map().get(NAMED)
			if given is Array:
				for method: Variant in given:
					if not named.has(String(method)):
						named.append(String(method))
			var left: Variant = at.get_script_constant_map().get(NAMED_OPEN)
			if left is Array:
				for method: Variant in left:
					open.append(String(method))
		else:
			for method: String in methods:
				if not own.has(method):
					own.append(method)
		at = at.get_base_script()
	var issues: Array[String] = []
	if library.is_empty():
		return issues
	var hooked: bool = library.keys().any(func(method: String) -> bool: return method.begins_with(HOOK))
	for method: String in own:
		if method.begins_with(HOOK):
			if hooked and not library.has(method):
				issues.append("Thing '%s': %s is no hook of %s" % [written, method, base])
		elif named.has(method) or open.has(method) or OPEN.has(method):
			continue
		elif library.has(method):
			issues.append("Thing '%s': overrides %s of %s, which is no hook" % [written, method, base])
		elif not named.is_empty() and not method.begins_with("_"):
			issues.append("Thing '%s': %s is no hook of %s, whose hooks are %s; a helper starts with _"
				% [written, method, base, ", ".join(named)])
	return issues

# The paths of the scripts of the natives.
func _read_natives() -> void:
	_natives.clear()
	for native: String in Drive.natives():
		var born: Script = Drive.script_by_id(native)
		if born != null:
			_natives[born.resource_path] = true

# Whether `script` is the library's: D5Star's, or a native's that a game registers.
func _is_library(script: Script) -> bool:
	return script.resource_path.begins_with(LIBRARY) or _natives.has(script.resource_path)

# The names of the top-level methods of a script: from its source, its top-level `func` lines; with no source, as
# in an exported game, which compiles the scripts (D50, tcs:R8), from the compiled script.
func _methods(script: Script) -> Array[String]:
	var path: String = script.resource_path
	if _read.has(path):
		return _read[path]
	var out: Array[String] = []
	if script.has_source_code():
		for found: RegExMatch in _func.search_all(script.source_code):
			out.append(found.get_string(1))
	else:
		out = _compiled(script)
	_read[path] = out
	return out

# The methods `script` itself declares, read from the compiled script (D50). Godot lists first its own, in the order
# they are written, and then those of every script up its chain, an override once more: so its own are the first of
# the list, as many as it holds beyond its base's. A property's inline setter and getter are methods named
# `@<property>_setter` and `@<property>_getter`, which no `func` line declares: left out.
func _compiled(script: Script) -> Array[String]:
	var listed: Array[Dictionary] = script.get_script_method_list()
	var base: Script = script.get_base_script()
	var inherited: int = base.get_script_method_list().size() if base != null else 0
	var out: Array[String] = []
	for method: Dictionary in listed.slice(0, listed.size() - inherited):
		var called: String = method["name"]
		if not called.begins_with("@"):
			out.append(called)
	return out

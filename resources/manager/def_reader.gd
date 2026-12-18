# DefReader: what is written (D66). It reads the disk and checks the format, and builds nothing: the scripts of
# the game's provided Defs with the JSON beside each, the scripts and the JSON of a module's `system/` that override
# them, and the Things of the active modules, each as it was written, with its path, its rank and its module. What
# the format refuses is one line of `errors`, with its path; the Things the DefLayers place are only those it took.
#
# Every Thing under a module's `things/` writes its whole chain in its id (D9b), its first word the root type,
# written with its capital (D19, D70), then the Things it inherits from, then its name: `Thing.raquete.esquerda`;
# the folder it sits in does not count. One file holds one Thing (an object, its id the file name when it names
# none) or many (a list). A Thing that writes the keys of before (`GONE`), a word with a capital past the first,
# or a key written `__x__`, which is the engine's (D60), is refused here.
#
# In Python it is the finder and the loader of `importlib`: they find the source and read it, and run nothing.
class_name DefReader
extends RefCounted

const GD_EXT := "gd"
const JSON_EXT := "json"

# The keys of a Thing that place it, which no Def receives.
const KEY_ID := "id"
const KEY_DEF := "def"
const KEY_ANCESTOR := "ancestor"
const KEY_ABSTRACT := "abstract"
# The keys of before (D9b, D9c, D30): the id writes the chain, and what a Thing has is its `has`.
const GONE: Dictionary = {
	"def": "the id writes the whole chain, <def>.<...>.<name> (D9b)",
	"ancestor": "the id writes the whole chain, <def>.<...>.<name> (D9b)",
	"mechanics": "what a Thing has is its 'has' (D9c)",
	"parts": "what a Thing has is its 'has' (D9c)",
	"inside": "what a Thing has is its 'has' (D30): write 'has'",
	"kind": "a Thing is what its chain says, and a mechanic is a heir of 'Mechanic' (D9c)",
}

## The walk of a folder and the listing of one, the PathManager's `files` and `entries` (D43).
var files: Callable = Callable()
var entries: Callable = Callable()
## The folder of a module's content root that holds its Things, at any depth, and the one that holds its
## overrides of the provided Defs.
var things_subdir: String = "things"
var system_subdir: String = "system"
## What the format refused, one line each, and the file of each line, in the same order (D29).
var errors: Array[String] = []
var error_paths: Array[String] = []

func _init(walk: Callable = Callable(), listing: Callable = Callable(), things: String = "things", system: String = "system") -> void:
	files = walk
	entries = listing
	things_subdir = things
	system_subdir = system

# ─── The provided Defs ────────────────────────────────────────────

## The scripts of a folder of Defs that can be built, each `{ "file", "script", "json" }`, in the order listed: the
## name of its file, lowercase, its script, and the JSON of the same name beside it, empty when none. An abstract
## script is left out: it is there to be extended. Whether a script makes a Def is the DefLayers' to say.
func scripts(root: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if root == "":
		return out
	if not entries.is_valid():
		_error("", "no listing of a folder: the Drive hands the PathManager's at boot")
		return out
	for entry: String in entries.call(root)["files"]:
		if entry.get_extension().to_lower() != GD_EXT:
			continue
		var file: String = entry.get_basename().strip_edges().to_lower()
		if file == "":
			continue
		var script: GDScript = load(root + "/" + entry) as GDScript
		if script == null or script.is_abstract():
			continue
		out.append({ "file": file, "script": script, "json": json(root + "/" + file + "." + JSON_EXT) })
	return out

## The scripts that override the Def of a file, `system/<file>.gd`, one per content root that has one, the highest
## priority first.
func system_scripts(file: String, content_roots: Array[String]) -> Array[GDScript]:
	var out: Array[GDScript] = []
	for root: String in content_roots:
		var path: String = root + "/" + system_subdir + "/" + file + "." + GD_EXT
		if not ResourceLoader.exists(path):
			continue
		var script: GDScript = load(path) as GDScript
		if script != null:
			out.append(script)
	return out

## The JSON that override the data of the Def of a file, `system/<file>.json`, the lowest priority first: the order
## they merge in.
func system_json(file: String, content_roots: Array[String]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for root: String in content_roots:
		var raw: Dictionary = json(root + "/" + system_subdir + "/" + file + "." + JSON_EXT)
		if not raw.is_empty():
			out.append(raw)
	out.reverse()
	return out

## A file of JSON as an object; empty when there is none, or it is no object.
func json(path: String) -> Dictionary:
	if path == "":
		return {}
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	return parsed as Dictionary if parsed is Dictionary else {}

# ─── The Things ───────────────────────────────────────────────────

## Every Thing of the content roots, given highest priority first, read lowest priority first, so a Thing of the
## active module comes after its dependency's Thing of the same id. Inside a root the walk is the same on every
## machine: files before folders, both sorted, at any depth. Each Thing comes as `{ "thing", "path", "rank",
## "module" }`, and one written with a chain also with its `name`, its `parent`, its qualname `q` and its `chain`.
func things(content_roots: Array[String]) -> Array[Dictionary]:
	var found: Array[Dictionary] = []
	if not files.is_valid():
		_error("", "no walk of a folder: the Drive hands the PathManager's at boot")
		return found
	for i: int in range(content_roots.size() - 1, -1, -1):
		var from: int = found.size()
		for path: String in files.call(content_roots[i] + "/" + things_subdir, JSON_EXT):
			_read_file(path, found)
		for at: int in range(from, found.size()):
			found[at]["rank"] = i
			found[at]["module"] = content_roots[i].get_base_dir().get_file()
	return found

func _read_file(path: String, found: Array[Dictionary]) -> void:
	var file: FileAccess = FileAccess.open(path, FileAccess.READ)
	if file == null:
		_error(path, "could not be opened")
		return
	var parsed_json: JSON = JSON.new()
	if parsed_json.parse(file.get_as_text()) != OK:
		_error(path, "not JSON, line %d: %s" % [parsed_json.get_error_line(), parsed_json.get_error_message()])
		return
	var parsed: Variant = parsed_json.data
	if parsed is Dictionary:
		_take(parsed as Dictionary, path, path.get_file().get_basename(), found)
	elif parsed is Array:
		for entry: Variant in (parsed as Array):
			if entry is Dictionary:
				_take(entry as Dictionary, path, "", found)
			else:
				_error(path, "an entry of the list is not an object")
	else:
		_error(path, "not an object nor a list of objects")

func _take(raw: Dictionary, path: String, fallback_id: String, found: Array[Dictionary]) -> void:
	if String(raw.get(KEY_ID, "")).strip_edges() == "":
		if fallback_id == "":
			_error(path, "a Thing without an id")
			return
		raw[KEY_ID] = fallback_id
	var entry: Dictionary = { "thing": raw, "path": path }
	var written: String = String(raw[KEY_ID]).strip_edges()
	if written.contains(Id.DOT) and not Id.is_absolute(written):
		_error(path, "'%s' writes no type: the first word of an id is its type, in CamelCase: write '%s' (D19)" % [
			written, Id.with_capital(written)])
		return
	var capital: String = Id.capital_inside(written)
	if capital != "":
		_error(path, "'%s' writes '%s' with a capital: only the root type has one (D70): write '%s'" % [
			written, capital, written.substr(0, written.find(Id.DOT)) + written.substr(written.find(Id.DOT)).to_lower()])
		return
	for key: String in GONE:
		if raw.has(key):
			_error(path, "'%s' writes '%s': %s" % [written, key, GONE[key]])
			return
	for key: Variant in raw:
		if String(key).begins_with("__") and String(key).ends_with("__"):
			_error(path, "'%s' writes '%s': a name written __x__ is the engine's, which writes it; content never does (D60)" % [written, key])
			return
	if written.contains(Id.DOT) and not _split_id(entry, written):
		return
	found.append(entry)

# A Thing writes its chain in its id, `<Type>.<...>.<name>`: the entry takes its name, its parent's qualname, its own
# and the chain. False, after saying why, when the id is not so. A name is never a native's: `mechanic` and the root
# type `Mechanic` live apart by their capital (D70).
func _split_id(entry: Dictionary, written: String) -> bool:
	var chain: PackedStringArray = written.split(Id.DOT)
	if chain.has(""):
		_error(entry["path"], "'%s' is no id: an id is <Type>.<...>.<name>, with no empty word" % written)
		return false
	entry["name"] = chain[chain.size() - 1]
	entry["parent"] = Id.DOT.join(chain.slice(0, chain.size() - 1))
	entry["q"] = written
	entry["chain"] = chain
	return true

func _error(path: String, message: String) -> void:
	var line: String = "%s: %s" % [path, message]
	errors.append(line)
	error_paths.append(path)
	push_error("[DefReader] " + line)

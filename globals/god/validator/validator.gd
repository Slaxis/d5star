# Validator — base for pluggable cross-ref validators. Each concrete
# subclass walks the content graph and flags broken id references
# (typos, missing files, wrong kind, etc.).
#
# God's ThingHub builds one of each script of the folder engine.json names
# (`validators`, here in `validators/`) and runs them: a validator reads the
# hub, so it lives in God's layer, never in the Drive's below it (D14c).
# Adding a new check = drop a new subclass there.
#
# The validators of the library know `ancestor`, `parts`, `class` and the
# script of each Thing. The fields a game's Things use to name other Things,
# a biome, a stat, a class, the game declares in data, Things of the def
# `ref`, and RefsValidator checks them (see Refs).
#
# Runs at end of every module switch: what `validate` finds goes to Log as
# warnings, impossible to miss; what `stops` finds stops the boot (D12c, sw1:R1,
# "um id que não aponta para nada para o boot"), as a Thing with no Def does.
@abstract
class_name Validator
extends RefCounted

# Return an array of issue messages (one per broken ref). Empty means
# the check passed. The `hub` gives access to ThingCatalog queries;
# `content()` gives the Things as raw JSON.
@abstract func validate(hub: ThingHub) -> Array[String]

# What it finds so wrong that the game must not boot: an id that points to
# nothing. Empty by default. A line about a Thing starts `Thing '<id>'`: God
# finds by it the files that wrote the Thing, and a mod of the player among
# them is left out, not the game (D29, pf:R25).
func stops(_hub: ThingHub) -> Array[String]:
	return []

## The Thing a line of `stops` is about, by the form `Thing '<id>'...` it
## starts with; "" when it names none.
static func thing_of(line: String) -> String:
	var head: String = "Thing '"
	var end: int = line.find("'", head.length())
	if not line.begins_with(head) or end < 0:
		return ""
	return line.substr(head.length(), end - head.length())

# The Things of the content as raw JSON (`Drive.list_all_content`), without the
# declarations of `Ref`, which are no Things and never take a Thing's name
# (D22): RefsValidator reads them from their def.
static func content() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for raw: Dictionary in Drive.list_all_content():
		if not Refs.declares(str(raw.get("id", ""))):
			out.append(raw)
	return out

# The Things of the content by name, the last read of each, and by qualname: the id of a Thing
# of the format of before, or the name in an id of the format of J188,
# `<parent>.<name>`. A Thing that is only an id counts when its id says its
# parent, as DefManager reads it, and a patch only when no other Thing has its
# name: it changes a Thing, it does not say what the Thing is.
static func things_by_name(all_content: Array[Dictionary]) -> Dictionary:
	var out: Dictionary = {}
	for raw: Dictionary in all_content:
		var id: String = String(raw.get("id", "")).strip_edges().to_lower()
		if id == "" or (raw.size() < 2 and not id.contains(Thing.ID_DOT)) or Refs.declares(id):
			continue
		var own_name: String = Thing.name_of(id)
		if is_patch(raw) and out.has(own_name):
			continue
		out[own_name] = raw
		if id.contains(Thing.ID_DOT):
			out[Content.key(id)] = raw    # by its qualname too: two Things may share a name (D60)
	return out

# A patch: a Thing that writes no def, no ancestor nor parent, only its name and
# what it changes, a layer of the Thing of its name (Mesclar, J188).
static func is_patch(raw: Dictionary) -> bool:
	var id: String = String(raw.get("id", ""))
	return not id.contains(Thing.ID_DOT) and not raw.has("def") and not raw.has("ancestor")

# What a Thing of the content inherits from: the parent its id says, or its
# `ancestor`; "" when none.
static func parent_of(raw: Dictionary) -> String:
	var parent: String = Thing.parent_of(String(raw.get("id", "")))
	if parent != "":
		return parent
	return String(raw.get("ancestor", "")).strip_edges().to_lower()

# Whether `script` is `base` or extends it.
static func extends_script(script: Script, base: Script) -> bool:
	var current: Script = script
	while current != null:
		if current == base:
			return true
		var next: Script = current.get_base_script()
		if next == current:
			return false
		current = next
	return false

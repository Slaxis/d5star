# KindDef — a kind of thing, as one table, and the only Def that holds
# Things. D5Star infers one for every def a Thing names that no script
# provides, and a script extends it to give a kind more, as the provided Def
# of that id. Its Things come back as one table, id -> row, in the order they
# were read; a row is the Thing without its `id`. A module overrides a thing
# by shipping one with the same id, which keeps its place, and adds one with a
# new id, which goes at the end.
class_name KindDef
extends Def

var _things: Dictionary = {}     # key -> the Thing as read, in the order read
var _qualnames: Dictionary = {}  # key -> its qualname, as the library keeps it (D60)

# A KindDef holds Things only, so it keeps Def's `load_data`, which complains:
# a JSON beside a script that extends it is a mistake.

# One Thing that names this Def, with its `id`, its qualname, and without the
# keys that place it. The DefManager calls it once per Thing, in the order read.
# Its key in the table is its name (D60); when another Thing of the Def has the
# same name, each of them takes the shortest end of its qualname that tells it
# apart, `polka.light` and `baiao.light`, and keeps its place.
func add_thing(thing: Dictionary) -> void:
	var q: String = String(thing["id"]).strip_edges()
	var name: String = Content.name_of(q)
	var group: Array[String] = [q]
	for key: String in _qualnames:
		if Content.name_of(_qualnames[key]) == name and _qualnames[key] != q:
			group.append(_qualnames[key])
	if group.size() == 1:
		var alone: Dictionary = thing.duplicate()
		alone["id"] = name
		_things[name] = alone
		_qualnames[name] = q
		return
	var keys: Dictionary = _keys_of(group)
	var things: Dictionary = {}
	var qualnames: Dictionary = {}
	for key: String in _things:
		var at: String = _qualnames[key]
		var now: String = String(keys.get(at, key))
		things[now] = _things[key]
		things[now]["id"] = now
		qualnames[now] = at
	var own: Dictionary = thing.duplicate()
	own["id"] = String(keys[q])
	things[own["id"]] = own
	qualnames[own["id"]] = q
	_things = things
	_qualnames = qualnames

# The shortest end of each qualname of one name that no other of them ends with.
static func _keys_of(group: Array[String]) -> Dictionary:
	var out: Dictionary = {}
	for q: String in group:
		var words: PackedStringArray = q.split(Content.ID_DOT)
		var key: String = q
		for n: int in range(2, words.size() + 1):
			var end: String = Content.ID_DOT.join(words.slice(words.size() - n))
			var shared: bool = false
			for other: String in group:
				if other != q and (other == end or other.ends_with(Content.ID_DOT + end)):
					shared = true
					break
			if not shared:
				key = end
				break
		out[q] = key
	return out

## The qualname of a Thing of the table, by its key (D60); "" when none.
func qualname_of(id: String) -> String:
	return String(_qualnames.get(_key_of(id), ""))

## The qualnames of its Things, as the library keeps them, in the order of the list.
func qualnames() -> Array[String]:
	var out: Array[String] = []
	for key: String in _things:
		out.append(String(_qualnames[key]))
	return out

# The key a reference finds in the table: the key itself, or the one whose
# qualname the reference ends; "" when none, or two.
func _key_of(ref: String) -> String:
	var k: String = ref.strip_edges()
	if _things.has(k):
		return k
	var found: String = ""
	for key: String in _qualnames:
		var q: String = _qualnames[key]
		if q == k or q.ends_with(Content.ID_DOT + k):
			if found != "":
				return ""
			found = key
	return found

# The ids, in the order of the list.
func ids() -> Array[String]:
	var out: Array[String] = []
	for id: String in _things:
		out.append(id)
	return out

# One Thing as read, with its `id`, its key in the table; empty when there is
# none. Its key, its qualname or a path that only it ends with find it (D60).
func get_thing(id: String) -> Dictionary:
	return _things.get(_key_of(id), {})

# The ids its Things name that point to nothing, by the fields the modules
# declare for this def (see Refs), one line each with the Thing: they stop the
# boot (D12c).
func issues(fields: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if fields.is_empty():
		return out
	var known: Dictionary = {}
	for id: String in ids():
		for line: String in Refs.check(_things[id], fields, known, {}):
			out.append("Thing '%s' (%s): %s" % [id, def_id, line])
	return out

# A declared field that none of its Things has, more often a typo in the
# declaration than a field nobody fills: a warning.
func unfilled(fields: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if fields.is_empty():
		return out
	var known: Dictionary = {}
	var reached: Dictionary = {}
	for id: String in ids():
		Refs.check(_things[id], fields, known, reached)
	for path: String in fields:
		if reached.has(path) and int(reached[path]) == 0:
			out.append("ref '%s': no %s has %s" % [def_id, def_id, path])
	return out

# The table a game reads: id -> row, in order. `renamed` maps a field of the
# Things to the name the game reads it by, Thing field -> table field, for a
# game that spells a field differently from its Things.
func table(renamed: Dictionary = {}) -> Dictionary:
	var out: Dictionary = {}
	for id: String in ids():
		var thing: Dictionary = _things[id]
		var row: Dictionary = {}
		for key: String in thing:
			if key != "id":
				row[String(renamed.get(key, key))] = thing[key]
		out[id] = row.duplicate(true)
	return out

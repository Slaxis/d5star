# The names in the tree (D60, SPEC 25): a Thing is its whole chain, its
# `__qualname__`, `Groove.polka.light`; its name, `__name__`, the last word, is
# unique only among its siblings, so `Groove.baiao.light` lives beside it. A
# reference that opens with a capital is the whole id, and finds its Thing or
# none. Any other is a path, as a name is in Python: its first word is found by
# scope, the rest walks down the children, `polka.light`; a path that one Thing
# ends with finds it. When two do, the scope decides: from a Thing, `near`, its
# own children first, then its parent's, up its chain; then its module, then the
# modules it requires, in the order they load. Two at the same distance are no
# answer: the boot says both (`resolve`, `candidates`).
#
# An index is an object (D65, in the place of a global index and its flag `publishes`): each DefManager keeps its
# own, so one a test builds never touches the game's. The game's is the DefManager's of now (`DefManager.current().names`, D67), God hands it to the
# catalog at each module change, and a type registered at runtime joins it (`learn`). After the boot it is only
# read, on any thread: `learn` swaps its tables whole.
class_name Names
extends RefCounted

# Name -> the qualnames that end with it, sorted; qualname -> the rank of the module that wrote it, 0 the active one;
# qualname -> that module.
var _by_name: Dictionary = {}
var _rank: Dictionary = {}
var _module: Dictionary = {}

## An index of the names: each qualname, with the rank and the module of the content root that wrote it first.
func _init(ranks: Dictionary = {}, modules: Dictionary = {}) -> void:
	for q: Variant in ranks:
		var name: String = Id.name_of(String(q))
		if not _by_name.has(name):
			_by_name[name] = []
		(_by_name[name] as Array).append(String(q))
	for name: Variant in _by_name:
		(_by_name[name] as Array).sort()
	_rank = ranks.duplicate()
	_module = modules.duplicate()

## A qualname that joins the index after the boot, a type registered at runtime, ranked last; on the main thread, as
## `register_type` is. Its tables are swapped whole, so a reader on another thread sees the old or the new.
func learn(qualname: String) -> void:
	var q: String = qualname.strip_edges()
	if q == "" or _rank.has(q):
		return
	var name: String = Id.name_of(q)
	var known: Array = (_by_name.get(name, []) as Array).duplicate()
	known.append(q)
	known.sort()
	var by_name: Dictionary = _by_name.duplicate()
	by_name[name] = known
	_by_name = by_name
	var ranks: Dictionary = _rank.duplicate()
	ranks[q] = 1 << 20
	_rank = ranks

## Whether a qualname is in the index.
func knows(qualname: String) -> bool:
	return _rank.has(qualname)

## The module that wrote a qualname first; "" for one no module wrote.
func module_of(qualname: String) -> String:
	return String(_module.get(qualname, ""))

## Every qualname a reference names, sorted: the whole id when it opens with a capital, else every chain that ends
## with the path.
func candidates(ref: String) -> Array[String]:
	var out: Array[String] = []
	var k: String = ref.strip_edges()
	if k == "":
		return out
	for q: String in _by_name.get(Id.name_of(k), []):
		if Id.matches(q, k):
			out.append(q)
	return out

## The qualname a reference names, by scope from `near` (a qualname, or "" for
## the module of the highest priority); "" when no Thing has it, or when two at
## the same distance do.
func resolve(ref: String, near: String = "") -> String:
	var found: Array[String] = candidates(ref)
	if found.size() <= 1:
		return found[0] if found.size() == 1 else ""
	var k: String = ref.strip_edges()
	# Its own children, then its parent's, up its chain, as Python's scopes nest.
	var scope: String = near.strip_edges()
	while scope != "":
		if found.has(scope + Id.DOT + k):
			return scope + Id.DOT + k
		var at: int = scope.rfind(Id.DOT)
		scope = "" if at < 0 else scope.substr(0, at)
	# Then its module, then those it requires; a dependency never sees what the
	# modules above it write, unless nothing of its own has the name.
	var from: int = int(_rank.get(near.strip_edges(), 0))
	var best: Array[String] = _nearest(found, from)
	if best.is_empty():
		best = _nearest(found, 0)
	return best[0] if best.size() == 1 else ""

# The candidates of the closest rank at or after `from`.
func _nearest(found: Array[String], from: int) -> Array[String]:
	var best: Array[String] = []
	var rank: int = -1
	for q: String in found:
		var r: int = int(_rank.get(q, 0))
		if r < from:
			continue
		if rank < 0 or r < rank:
			rank = r
			best = [q]
		elif r == rank:
			best.append(q)
	return best

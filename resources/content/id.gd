# Id — how an id is written (D65, SPEC 26: the language layer, below the Things). It reads a text and keeps nothing:
# what `str` does with a qualified name in Python.
#
# The id writes the whole chain (D9b, sw1:R4): its root type, the Things it inherits from, and its name,
# `Thing.raquete.esquerda` is the Thing `esquerda`, a heir of `raquete`, a heir of the native `Thing`. An id with no
# dot is a name.
#
# The id has one form (D70, SPEC 26: "eu sou a favor agora de ficar só com uma forma"): the library keeps it, compares
# it and saves it as content writes it, `Interval.perfect_fourth`, `MapTemplate.ilha`; snake case is only for the
# names of files and folders, as Python keeps the class `MapTemplate` in `map_template.py`. A capital is syntax: a word
# with one is a root type, and only the first word of an id has one (D19). So a type and a Thing never share a name:
# `Ref.interval` is the Thing `interval`, of the type `Ref`, and `Musician.musician` a Thing named as its type. A
# capital anchors a path at the root: `Groove.polka.light` is that Thing, found with no search, and heard only as
# itself; `polka.light` and `light` are found by scope (`Names`), and heard in every chain that ends so.
class_name Id
extends RefCounted

## The dot of an id, between the links of its chain.
const DOT := "."

## The name of an id, its last link: `esquerda` for `Thing.raquete.esquerda`.
static func name_of(id: String) -> String:
	var text: String = id.strip_edges()
	var at: int = text.rfind(DOT)
	return text if at < 0 else text.substr(at + DOT.length())

## The name of the Thing an id inherits from, the link before its name: `raquete`
## for `Thing.raquete.esquerda`, the root type `MapTemplate` for `MapTemplate.ilha`;
## "" for a name.
static func parent_of(id: String) -> String:
	var text: String = id.strip_edges()
	var at: int = text.rfind(DOT)
	return "" if at < 0 else name_of(text.substr(0, at))

## Whether a qualname is one a reference names (D60, D70): with a capital, the
## qualname itself; else a chain that ends with the path, `polka.light`.
static func matches(qualname: String, path: String) -> bool:
	if is_absolute(path):
		return qualname == path
	return qualname == path or qualname.ends_with(DOT + path)

## Whether a reference opens with a capital, a root type (D70): the whole id,
## anchored at the root, never found by scope.
static func is_absolute(ref: String) -> bool:
	if ref == "":
		return false
	var c: int = ref.unicode_at(0)
	if c < 128:
		return c >= 65 and c <= 90    # A to Z, with no text made: it is asked on every event
	return ref[0] != ref[0].to_lower()

## The word an id writes with a capital past its first, or "" (D70): only a root
## type has one, so `Groove.Polka.light` is no id.
static func capital_inside(id: String) -> String:
	var words: PackedStringArray = id.strip_edges().split(DOT)
	for i: int in range(1, words.size()):
		if words[i] != words[i].to_lower():
			return words[i]
	return ""

## How a root type is named from its file (D70): `map_template` is `MapTemplate`,
## as Python keeps the class `MapTemplate` in `map_template.py`.
static func type_of_file(basename: String) -> String:
	return basename.strip_edges().to_pascal_case()

## An id as it would be written with its root type in a capital (D70), for the
## line that says how to write one in snake case: `thing.bola` is `Thing.bola`.
static func with_capital(id: String) -> String:
	var text: String = id.strip_edges()
	var at: int = text.find(DOT)
	return text if at < 0 else type_of_file(text.substr(0, at)) + text.substr(at)

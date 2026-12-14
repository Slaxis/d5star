# Tests for the guide of the migration (T20a): the table "O que não existe mais" of docs/archive/GUIA-0.18.md names
# what left the library in 0.18, and a game counts by it what it still writes (tools/old_names.py). The guide
# holds only while it is true: the library writes none of those names, in its code or in its content (the
# rally's too), and every key the boot refuses is in the table, so a game the boot stops finds it there.
#
# A name in backticks in the first column is a name of the code (`big_thing`, `.above`, `Table`) or, in quotes,
# a key of the content (`"def"`). The suites and the tools are left out: they name the old to say it is gone.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const LIBRARY: String = "res://addons/d5star/"
const GUIDE: String = "res://addons/d5star/docs/archive/GUIA-0.18.md"
const TABLE: String = "O que não existe mais"
const SKIP: Array[String] = ["tools/", "docs/", ".git", ".godot", ".claude", ".flow"]

var _tick: RegEx = RegEx.create_from_string("`([^`]+)`")
var _double: RegEx = RegEx.create_from_string("\"[^\"]*\"")
var _single: RegEx = RegEx.create_from_string("'[^']*'")

func tests() -> Array:
	return [
		"test_the_guide_names_what_left_the_library",
		"test_the_library_writes_no_name_the_guide_retires",
		"test_every_key_the_boot_refuses_is_in_the_guide",
	]

# The table is read: its first column, in backticks, in order; a word with no backticks is no name.
func test_the_guide_names_what_left_the_library(h: TestHelper) -> void:
	h.assert_eq(_names_in(["## 1. %s" % TABLE, "| Nome | Era |", "|---|---|", "| `Bus`, `\"def\"` | o `x` |", "| outro | |",
		"## 2. Outra", "| `Air` | |"]), ["Bus", "\"def\""] as Array[String],
		"the names of the first column of the table, and none of another section")
	var names: Array[String] = _names()
	for one: String in ["Bus", "Table", "big_thing", ".above", "manifest", "_on_event", "\"def\"", "\"hears\""]:
		h.assert_eq(names.has(one), false, "the guide names %s" % one)

# No script of the library writes a name of the table, and no content of it writes a key of it.
func test_the_library_writes_no_name_the_guide_retires(h: TestHelper) -> void:
	var finders: Dictionary = {}
	for name: String in _names():
		finders[name] = RegEx.create_from_string(_pattern(name))
	h.assert_eq(_found("var host_of: Thing = big_thing  # big_thing\nvar said := \"manifest\"\nvar mind := 1", finders, "gd"),
		["big_thing"] as Array[String], "a name of the code is found in the code, never in a comment, a text or a longer name")
	var left: Array[String] = []
	for rel: String in _files():
		for name: String in _found(FileAccess.get_file_as_string(LIBRARY + rel), finders, rel.get_extension()):
			left.append("%s: %s" % [rel, name])
	h.assert_eq(left, [] as Array[String], "the library writes none of what the guide says left it")

# The keys the boot refuses (DefManager.GONE) are all in the table, so the error of the boot leads to the guide.
func test_every_key_the_boot_refuses_is_in_the_guide(h: TestHelper) -> void:
	var names: Array[String] = _names()
	var missing: Array[String] = []
	for key: String in DefManager.GONE:
		if not names.has("\"%s\"" % key):
			missing.append(key)
	h.assert_eq(missing, [] as Array[String], "every key the boot refuses is in the guide")

# --- helpers ---

func _names() -> Array[String]:
	return _names_in(FileAccess.get_file_as_string(GUIDE).split("\n"))

# The names in backticks of the first column of the table, in order.
func _names_in(lines: Array) -> Array[String]:
	var out: Array[String] = []
	var inside: bool = false
	for line: String in lines:
		if line.begins_with("#"):
			inside = line.contains(TABLE)
		elif inside and line.begins_with("|") and not line.begins_with("|---"):
			for m: RegExMatch in _tick.search_all(line.get_slice("|", 1)):
				out.append(m.get_string(1))
	return out

# What finds a name: a key where a JSON writes it, a name of the code as a whole word.
static func _pattern(name: String) -> String:
	var escaped: String = name.replace(".", "\\.").replace("(", "\\(").replace(")", "\\)")
	if name.begins_with("\""):
		return escaped + "\\s*:"
	if name.begins_with("."):
		return escaped + "\\b"
	return "(?<![\\w])" + escaped + "\\b"

# The names of `finders` a source writes, once each: a script's code with its comments and texts left out, or a
# content's keys.
func _found(source: String, finders: Dictionary, extension: String) -> Array[String]:
	var out: Array[String] = []
	for line: String in source.split("\n"):
		var text: String = line
		if extension == "gd":
			text = _single.sub(_double.sub(line, "\"\"", true), "''", true).get_slice("#", 0)
		for name: String in finders:
			if name.begins_with("\"") != (extension == "json") or out.has(name):
				continue
			if (finders[name] as RegEx).search(text) != null:
				out.append(name)
	return out

# Every script and content of the library, the rally's and the test lib's too; the suites at the root of tests/
# are left out.
func _files() -> Array[String]:
	var out: Array[String] = []
	_walk("", out)
	out.sort()
	return out

func _walk(rel: String, out: Array[String]) -> void:
	for skip: String in SKIP:
		if rel.begins_with(skip):
			return
	var dir: DirAccess = DirAccess.open(LIBRARY + rel)
	if dir == null:
		return
	for file: String in dir.get_files():
		if rel == "tests/" or not file.get_extension() in ["gd", "json"]:
			continue
		out.append(rel + file)
	for sub: String in dir.get_directories():
		_walk(rel + sub + "/", out)

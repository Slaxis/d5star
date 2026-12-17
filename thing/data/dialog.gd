# A conversation (D54, tcs:R7). The author, 2026-12-15: "a gente ja faz minimamente uma thing dialogo. Vamos propor a
# thing dialogo aqui e depois eu subo pra d5star pq dialogo certamente é intra games"; the tcs's robot of the booth
# (J97) is its first case.
#
# A Dialog is the script of a talk and where the talk stands. Its `pages` each have the lines it `says` and, after
# the last, the `choices`. A choice turns the page (`goto`), or gives an act (`do`) that whoever holds the talk
# carries out, the library never knows what "shop" or "quest_start:iron" means; with `goto` and `do` together it does
# both and the talk goes on. Without `goto`, the act ends the talk, unless the choice `stay`s on its page.
#
#   first     the page the talk opens on: a name, or a list whose first entry that holds wins,
#             [ { "page": "thanks", "when": ["iron_given"] }, "start" ]
#   when      the facts that must all hold, unless, the facts that must all not hold: of a choice, or of an entry
#             of `first`. The facts are words the holder hands to `use(facts)`, built from its own state (its
#             Records, its quests); the talk reads nothing else
#   once      a choice that is offered until it is taken once; the talk keeps what was taken in its data, `used`,
#             which is saved as any Thing's data is
#   who       of a line written { "who": "smith", "text": {...} }: who says it; a plain line is said by the Dialog
#   greeting  what it says while the talk is closed; a list is a line drawn by the seed the holder gives
#
# The lines are as the game writes them, { "pt": ..., "en": ... } and its marks ("{name}"): the game translates them
# (`Lang.text`) and fills the marks, and draws the talk. The talk changes its own state, by its verbs only: `use`,
# `step`, `close`.
extends Thing
class_name Dialog

## The act of a talk that ends with nothing else to do.
const CLOSE := "close"
const START := "start"
const USED := "used"
const PAGE := "page"

## The page on screen, its line and the choice marked; whether the talk is open.
var page_name: String = ""
var line: int = 0
var choice: int = 0
var open: bool = false
var _facts: Array = []

## The key that talks: opens the talk on its first page; then the next line; on the last line, the marked choice.
## Gives the act the holder carries out ("close" when the talk ends with nothing else), or "" while it goes on.
## `facts`, the words that hold now, decide the first page and the choices offered.
func use(facts: Array = []) -> String:
	_facts = facts
	if not open:
		open = true
		_turn(first_page())
		return ""
	if line < lines().size() - 1:
		line += 1
		return ""
	var offered: Array = choices()
	if offered.is_empty():
		open = false
		return CLOSE
	var picked: Dictionary = offered[clampi(choice, 0, offered.size() - 1)]
	if bool(picked.get("once", false)):
		_take(picked)
	var act: String = String(picked.get("do", ""))
	if picked.has("goto"):
		_turn(String(picked["goto"]))
		return act
	if not bool(picked.get("stay", false)):
		open = false
		return act if act != "" else CLOSE
	return act

## Moves the marked choice by `by`, around the choices offered.
func step(by: int) -> void:
	if choosing():
		choice = wrapi(choice + by, 0, choices().size())

## Ends the talk at once (the player walked away).
func close() -> void:
	open = false

## The page the talk opens on, by the facts of the last `use`: the first entry of `first` whose facts hold.
func first_page() -> String:
	var first: Variant = attr("first", START)
	if not first is Array:
		return String(first)
	for entry: Variant in (first as Array):
		if entry is Dictionary:
			if holds(entry as Dictionary):
				return String((entry as Dictionary).get(PAGE, START))
		else:
			return String(entry)
	return START

## The page on screen, as written.
func page() -> Dictionary:
	return (attr("pages", {}) as Dictionary).get(page_name, {})

func lines() -> Array:
	return page().get("says", [])

## The choices offered on this page: those whose facts hold, and a `once` not yet taken.
func choices() -> Array:
	var out: Array = []
	for written: Variant in page().get("choices", []):
		if written is Dictionary and holds(written as Dictionary) and not _taken(written as Dictionary):
			out.append(written)
	return out

## The line said now, still in its languages; {} when the talk is closed.
func says() -> Variant:
	var said: Variant = _said()
	return (said as Dictionary).get("text", {}) if said is Dictionary and (said as Dictionary).has("who") else said

## Who says the line said now; "" when it is the Dialog's own.
func who() -> String:
	var said: Variant = _said()
	return String((said as Dictionary).get("who", "")) if said is Dictionary else ""

## True on the last line of a page with choices offered: the player picks one.
func choosing() -> bool:
	return open and line >= lines().size() - 1 and not choices().is_empty()

## What it says while the talk is closed; of a list, the line `seed` draws, the same one for the same seed.
func greeting(seed: int = 0) -> Variant:
	var written: Variant = attr("greeting", {})
	if not written is Array:
		return written
	var all: Array = written
	if all.is_empty():
		return {}
	return all[SeedRng.make_rng(SeedRng.derive(seed, __name__)).randi() % all.size()]

## True when every fact of `when` holds and none of `unless`, by the facts of the last `use`.
func holds(written: Dictionary) -> bool:
	for fact: Variant in written.get("when", []):
		if not _facts.has(fact):
			return false
	for fact: Variant in written.get("unless", []):
		if _facts.has(fact):
			return false
	return true

func _said() -> Variant:
	var all: Array = lines()
	return all[mini(line, all.size() - 1)] if open and not all.is_empty() else {}

func _turn(name: String) -> void:
	page_name = name
	line = 0
	choice = 0

# A `once` choice, known by its page and its place among the page's written choices.
func _key(written: Dictionary) -> String:
	return "%s/%d" % [page_name, (page().get("choices", []) as Array).find(written)]

func _taken(written: Dictionary) -> bool:
	return bool(written.get("once", false)) and (data.get(USED, []) as Array).has(_key(written))

func _take(written: Dictionary) -> void:
	var used: Array = (data.get(USED, []) as Array).duplicate()
	used.append(_key(written))
	data[USED] = used

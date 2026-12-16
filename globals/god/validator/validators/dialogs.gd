# DialogValidator — a talk goes where it says (D54, tcs:R7). For every Dialog of
# the content, as its chain merges it, it warns of a page of `first` or a `goto`
# that is no page, a page with no lines and no choices, a choice with neither a
# `goto` nor a `do`, and a `when` or `unless` that is no list of facts. A typo
# would otherwise open a talk on an empty page and say nothing.
extends Validator
class_name DialogValidator

const DEF := "dialog"

func validate(hub: ThingHub) -> Array[String]:
	var issues: Array[String] = []
	var done: Dictionary = {}
	for raw: Dictionary in content():
		var written: String = String(raw.get("id", "")).strip_edges().to_lower()
		var id: String = Thing.name_of(written)
		if id == "" or done.has(id) or not hub.lineage(id).has(StringName(DEF)):
			continue
		done[id] = true
		var type: ThingType = hub.resolve_type(id)
		if type != null and not type.is_abstract:
			issues.append_array(problems(written, type.data))
	return issues

## What is wrong in the data of the Dialog `label`, one line each.
static func problems(label: String, data: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var pages: Dictionary = data.get("pages", {}) if data.get("pages", {}) is Dictionary else {}
	var first: Variant = data.get("first", Dialog.START)
	for entry: Variant in (first as Array if first is Array else [first]):
		var name: String = String((entry as Dictionary).get(Dialog.PAGE, Dialog.START)) if entry is Dictionary else String(entry)
		if not pages.has(name):
			out.append("Thing '%s': it opens on '%s', which is no page" % [label, name])
		if entry is Dictionary:
			out.append_array(_facts(label, "first", entry as Dictionary))
	for page_name: Variant in pages:
		var page: Dictionary = pages[page_name] if pages[page_name] is Dictionary else {}
		var choices: Array = page.get("choices", []) if page.get("choices", []) is Array else []
		if (page.get("says", []) as Array).is_empty() and choices.is_empty():
			out.append("Thing '%s': page '%s' says nothing and offers nothing" % [label, page_name])
		for written: Variant in choices:
			var choice: Dictionary = written if written is Dictionary else {}
			if choice.has("goto") and not pages.has(String(choice["goto"])):
				out.append("Thing '%s': a choice of '%s' goes to '%s', which is no page" % [label, page_name, String(choice["goto"])])
			if not choice.has("goto") and not choice.has("do"):
				out.append("Thing '%s': a choice of '%s' has neither a goto nor a do" % [label, page_name])
			out.append_array(_facts(label, String(page_name), choice))
	return out

static func _facts(label: String, where: String, written: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for key: String in ["when", "unless"]:
		if written.has(key) and not written[key] is Array:
			out.append("Thing '%s': a `%s` of '%s' is no list of facts" % [label, key, where])
	return out

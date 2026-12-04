# Lang — the text of a value in the language of the game (D14b). A value is a
# raw text, or one text for each language, `{ "pt": "Bola", "en": "Ball" }`,
# read in the language of now, then in its base (`pt` for `pt-br`), then in the
# fallbacks, then `default`, then any.
#
# It sits at the bottom of the library, beside Drive and Log, so that a Thing, a
# ThingType, a Record or a module reads its texts without calling I18n, a layer
# above them (0.3). It keeps the language; I18n is who chooses it, announces the
# change, and keeps it in the settings and in a save.
class_name Lang
extends RefCounted

## The language of now, as I18n chose it.
static var current: String = "pt"
## The languages read when a text has none in the language of now, in order.
static var fallbacks: Array[String] = ["pt", "en"]

## A language as it is kept: no spaces, lower case.
static func normalize(value: String) -> String:
	return String(value).strip_edges().to_lower()

## `value` in the language of now: a text is itself, a map is read by the
## language, and null is `default_value`.
static func text(value: Variant, default_value: String = "") -> String:
	if value == null:
		return default_value
	if value is String:
		return String(value)
	if value is Dictionary:
		return _text_of(value as Dictionary, default_value)
	return String(value)

## `template` with each `{key}` of `vars` in its place.
static func format(template: String, vars: Dictionary) -> String:
	var result: String = template
	for key: Variant in vars.keys():
		result = result.replace("{" + str(key) + "}", str(vars[key]))
	return result

## The singular for one, the plural for any other count, each read as `text`.
static func plural(singular: Variant, plural_form: Variant, count: int, default_text: String = "") -> String:
	var source: Variant = singular if count == 1 else plural_form
	if source == null:
		return default_text
	var resolved: String = text(source, default_text)
	return resolved if resolved != "" else default_text

# The languages a text is read in, in order: the language, its base, the fallbacks.
static func _chain(value: String) -> Array[String]:
	var normalized: String = normalize(value)
	var chain: Array[String] = []
	if normalized != "":
		chain.append(normalized)
		var split_idx: int = max(normalized.find("-"), normalized.find("_"))
		if split_idx > 0:
			var base: String = normalized.substr(0, split_idx)
			if base != "" and not chain.has(base):
				chain.append(base)
	for fallback: String in fallbacks:
		var fallback_key: String = normalize(fallback)
		if fallback_key != "" and not chain.has(fallback_key):
			chain.append(fallback_key)
	return chain

static func _text_of(data: Dictionary, default_value: String) -> String:
	for key: String in _chain(current):
		if data.has(key):
			var entry: Variant = data.get(key, null)
			if entry == null:
				continue
			if entry is String:
				var text_value: String = String(entry)
				if text_value != "":
					return text_value
			else:
				return String(entry)
	if data.has("default"):
		var default_entry: Variant = data.get("default", default_value)
		if default_entry != null:
			return String(default_entry)
	if default_value != "":
		return default_value
	for entry: Variant in data.values():
		if entry == null:
			continue
		if entry is String:
			var text_value: String = String(entry)
			if text_value != "":
				return text_value
		else:
			return String(entry)
	return ""

# I18n — the language of the game (no Godot localization for now): who
# chooses it, announces the change (`lang_changed`), and keeps it, in the
# player's settings and in a saved match. Reading a text in the language is
# Lang's, at the bottom of the library, so that a Thing reads its texts without
# calling up here (D14b); I18n passes `text`, `format` and `plural` through.
#
# It sits at 0.3, above God: it takes the language of the settings God's saves
# applied, and hands its part in to a save, as The does. The saves never call
# it.
extends Node

signal lang_changed(new_lang: String)

# The key of the language among the settings and among the parts of a save.
const KEY := "lang"

## The language of now: Lang's.
var lang: String:
	get:
		return Lang.current
	set(value):
		Lang.current = Lang.normalize(value)

## The languages read when a text has none in the language of now: Lang's.
var fallbacks: Array[String]:
	get:
		return Lang.fallbacks
	set(value):
		Lang.fallbacks = value

func _ready() -> void:
	_take_settings(God.saves.settings)
	God.saves.settings_applied.connect(_take_settings)
	God.saves.save_requested.connect(_hand_in)
	God.saves.load_completed.connect(_take_back)

func set_lang(new_lang: String) -> void:
	var normalized: String = Lang.normalize(new_lang)
	if normalized == "" or normalized == Lang.current:
		return
	Lang.current = normalized
	lang_changed.emit(normalized)

func get_lang() -> String:
	return Lang.current

func text(value: Variant, default_value: String = "") -> String:
	return Lang.text(value, default_value)

func format(template: String, vars: Dictionary) -> String:
	return Lang.format(template, vars)

func plural(singular: Variant, plural_form: Variant, count: int, default_text: String = "") -> String:
	return Lang.plural(singular, plural_form, count, default_text)

# The settings were applied: the language is theirs.
func _take_settings(settings: Dictionary) -> void:
	var chosen: Variant = settings.get(KEY, "")
	if chosen is String and chosen != "":
		set_lang(chosen)

# The save asks for every part: the language is I18n's.
func _hand_in() -> void:
	God.saves.add_extras(KEY, Lang.current)

# The save is back: its language, when it has one.
func _take_back(extras: Dictionary) -> void:
	var saved: Variant = extras.get(KEY, "")
	if saved is String and saved != "":
		set_lang(saved)

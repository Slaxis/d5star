# Tests for the language and the save, as the layers place them (D14b): reading a text in the language of now is
# Lang's, at the bottom, so a Thing reads its texts without calling I18n, a layer above it; I18n chooses the
# language, announces it, takes it from the settings God's saves apply, and hands it in to a save as its own part.
# The saves never call I18n.
#
# The player's files are the Drive's to read and write (D14e): the saved match, the hall of fame and the settings.
# The's part of a save is the board; it looks for no node of the tree.
#
# A save is written in a folder of the test's own, never in the player's.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const FOLDER: String = "user://d5star_test_save"

func tests() -> Array:
	return [
		"test_a_thing_reads_its_text_in_the_language_i18n_chose",
		"test_the_language_follows_the_settings_the_saves_apply",
		"test_the_language_is_i18n_s_part_of_a_save",
		"test_the_hall_and_the_settings_are_kept_through_the_drive",
		"test_the_session_of_a_save_is_the_board",
	]

# A Thing reads a text of two languages in the one I18n chose, through Lang: one change, one announcement.
func test_a_thing_reads_its_text_in_the_language_i18n_chose(h: TestHelper) -> void:
	var ball := Thing.new()
	ball.data = { "nome": { "pt": "Bola", "en": "Ball" } }
	var heard: Array[String] = []
	var hear := func(lang: String) -> void: heard.append(lang)
	I18n.lang_changed.connect(hear)
	I18n.set_lang("en")
	h.assert_eq([ball.text("nome"), Lang.current], ["Ball", "en"], "in English, the Thing reads Ball, and Lang keeps en")
	I18n.set_lang("en")
	I18n.set_lang("pt")
	h.assert_eq(ball.text("nome"), "Bola", "and back in Portuguese, Bola")
	h.assert_eq(heard, ["en", "pt"] as Array[String], "each change is announced once; the same language again is none")
	I18n.lang_changed.disconnect(hear)

# The saves apply the settings and announce them; the language is the one of the settings, which I18n takes.
func test_the_language_follows_the_settings_the_saves_apply(h: TestHelper) -> void:
	God.saves.apply_settings({ "lang": "en" })
	h.assert_eq(I18n.lang, "en", "the settings say en, and I18n takes it")
	h.assert_eq(God.saves.settings["volume_music"], 0.8, "a key not given takes its default")
	God.saves.apply_settings({})
	h.assert_eq(I18n.lang, "pt", "the default settings say pt")

# The language of a match comes back with its save, as I18n's part, and the save writes no language of its own.
func test_the_language_is_i18n_s_part_of_a_save(h: TestHelper) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var kept: String = God.saves.folder
	God.saves.folder = FOLDER
	I18n.set_lang("en")
	h.assert_true(God.saves.save_game(), "the match is saved")
	I18n.set_lang("pt")
	var payload: Dictionary = God.saves.load_game()
	h.assert_eq([payload.has("lang"), (payload.get("extras", {}) as Dictionary).get("lang")], [false, "en"],
		"the language is among the parts, I18n's, and nowhere else")
	God.saves.apply_save(payload)
	h.assert_eq(I18n.lang, "en", "and it comes back with the save")
	I18n.set_lang("pt")
	God.saves.delete_save()
	God.saves.folder = kept
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER))

# The hall of fame and the settings are files of the player, which the saves keep through the Drive: a setting not
# written takes its default when read.
func test_the_hall_and_the_settings_are_kept_through_the_drive(h: TestHelper) -> void:
	DirAccess.make_dir_recursive_absolute(FOLDER)
	var kept: String = God.saves.folder
	God.saves.folder = FOLDER
	God.saves.save_settings({ "lang": "en", "volume_music": 0.5 })
	var read: Dictionary = God.saves.load_settings()
	h.assert_eq([read["lang"], read["volume_music"], read["volume_sfx"]], ["en", 0.5, 1.0],
		"the settings written come back, and one not written is its default")
	God.saves.add_hall_entry({ "nome": "esquerda", "pontos": 7 })
	God.saves.add_hall_entry({ "nome": "direita", "pontos": 5 })
	h.assert_eq(God.saves.load_hall_of_fame().size(), 2, "the hall of fame keeps each entry")
	h.assert_true(Drive.has_file(God.saves.settings_path()) and Drive.has_file(God.saves.hall_path()),
		"both are files of the player, as the Drive sees them")
	for path: String in [God.saves.settings_path(), God.saves.hall_path()]:
		Drive.remove_file(path)
	h.assert_eq(God.saves.load_hall_of_fame(), [], "and with no file, the hall is empty")
	God.saves.folder = kept
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FOLDER))

# The's part of a save is its board, and nothing else: an old save that brings Things of the tree leaves them.
func test_the_session_of_a_save_is_the_board(h: TestHelper) -> void:
	var kept: Dictionary = The.board.duplicate(true)
	The.board = { "placar": 3 }
	h.assert_eq(The.snapshot(), { "board": { "placar": 3 } }, "The hands in its board")
	The.restore({ "board": { "placar": 5 }, "entities": [{ "id": "bola", "data": {} }] })
	h.assert_eq(The.board, { "placar": 5 }, "and takes the board back, and nothing of the tree")
	The.board = kept

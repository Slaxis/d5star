# Tests for the talk (D54, tcs:R7): a Dialog walks its pages line by line, offers its choices on the last line, turns
# the page or gives the act its holder carries out, and opens and offers by the facts the holder hands it. The rally's
# umpire is a menu; its ball kid gives a quest.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

func tests() -> Array:
	return [
		"test_use_opens_on_the_first_page_and_goes_line_by_line",
		"test_on_the_last_line_the_player_picks_and_step_goes_around",
		"test_a_goto_turns_the_page",
		"test_a_do_gives_the_act_and_closes",
		"test_a_stay_gives_the_act_and_keeps_the_page",
		"test_a_goto_and_a_do_together_give_the_act_and_turn_the_page",
		"test_a_page_with_no_choices_ends_with_close",
		"test_the_first_page_is_the_first_whose_facts_hold",
		"test_a_choice_whose_facts_do_not_hold_is_not_offered",
		"test_a_once_choice_is_offered_once",
		"test_a_line_says_who_says_it",
		"test_a_greeting_of_a_list_is_drawn_by_the_seed",
		"test_two_dialogs_of_the_same_thing_do_not_share_their_state",
		"test_a_goto_to_no_page_and_a_choice_with_nothing_are_warned",
	]

func _talk(name: String) -> Dialog:
	return God.things.create(name) as Dialog

func _texts(talk: Dialog) -> Array:
	return talk.choices().map(func(c: Dictionary) -> String: return String((c["text"] as Dictionary)["pt"]))

func test_use_opens_on_the_first_page_and_goes_line_by_line(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	h.assert_true(juiz != null and not juiz.open, "the umpire is a Dialog, closed")
	h.assert_eq(juiz.use(), "", "use opens it")
	h.assert_eq([juiz.page_name, juiz.says()], ["start", { "pt": "Pois não?", "en": "Yes?" }], "on its first page, its first line")
	juiz.step(0)
	juiz.use()
	h.assert_eq(juiz.page_name, "regras", "the first choice, the rules")
	h.assert_eq(String((juiz.says() as Dictionary)["pt"]), "A bola quica uma vez.", "first line")
	h.assert_true(not juiz.choosing(), "no choice before the last line")
	juiz.use()
	h.assert_eq(String((juiz.says() as Dictionary)["pt"]), "Na linha é dentro.", "then the next")

func test_on_the_last_line_the_player_picks_and_step_goes_around(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	juiz.use()
	h.assert_true(juiz.choosing(), "one line: the choices at once")
	h.assert_eq(_texts(juiz), ["As regras", "O placar", "Quem é você?", "Tchau"], "the four choices")
	juiz.step(-1)
	h.assert_eq(juiz.choice, 3, "up from the first is the last")
	juiz.step(1)
	h.assert_eq(juiz.choice, 0, "and down from the last, the first")

func test_a_goto_turns_the_page(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	juiz.use()
	h.assert_eq(juiz.use(), "", "the rules: no act")
	h.assert_eq([juiz.page_name, juiz.line, juiz.open], ["regras", 0, true], "on the page of the rules, its first line")

func test_a_do_gives_the_act_and_closes(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	juiz.use()
	juiz.step(-1)
	h.assert_eq(juiz.use(), "close", "bye gives its act")
	h.assert_true(not juiz.open, "and the talk is over")
	h.assert_eq(juiz.says(), {}, "nothing is said")

func test_a_stay_gives_the_act_and_keeps_the_page(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	juiz.use()
	juiz.step(1)
	h.assert_eq(juiz.use(), "score", "the score: the holder shows it")
	h.assert_eq([juiz.open, juiz.page_name, juiz.choice], [true, "start", 1], "and the talk stays where it was")

func test_a_goto_and_a_do_together_give_the_act_and_turn_the_page(h: TestHelper) -> void:
	var gandula: Dialog = _talk("gandula")
	gandula.use([])
	h.assert_eq(gandula.use([]), "quest_start:bolas", "taking the quest gives its act")
	h.assert_eq([gandula.open, gandula.page_name], [true, "combinado"], "and the talk goes on, on the next page")

func test_a_page_with_no_choices_ends_with_close(h: TestHelper) -> void:
	var gandula: Dialog = _talk("gandula")
	gandula.use()
	gandula.use()
	h.assert_eq(gandula.use(), "close", "the last line of a page with no choices ends the talk")
	h.assert_true(not gandula.open, "closed")

func test_the_first_page_is_the_first_whose_facts_hold(h: TestHelper) -> void:
	var gandula: Dialog = _talk("gandula")
	gandula.use([])
	h.assert_eq(gandula.page_name, "start", "nothing holds: it asks")
	gandula.close()
	gandula.use(["bolas_pedidas"])
	h.assert_eq(gandula.page_name, "lembrete", "asked: it reminds")
	gandula.close()
	gandula.use(["bolas_pedidas", "bolas_entregues"])
	h.assert_eq(gandula.page_name, "obrigado", "given: it thanks, the first entry that holds")

func test_a_choice_whose_facts_do_not_hold_is_not_offered(h: TestHelper) -> void:
	var gandula: Dialog = _talk("gandula")
	gandula.use(["bolas_pedidas"])
	h.assert_eq(_texts(gandula), ["Ainda não"], "without the balls: only not yet")
	gandula.close()
	gandula.use(["bolas_pedidas", "tem_bolas_3"])
	h.assert_eq(_texts(gandula), ["Tá aqui"], "with them: here, and not yet is gone (unless)")
	h.assert_eq(gandula.use(["bolas_pedidas", "tem_bolas_3"]), "quest_finish:bolas", "giving them closes the quest")
	h.assert_eq(gandula.page_name, "obrigado", "and it thanks")

func test_a_once_choice_is_offered_once(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	juiz.use()
	juiz.step(2)
	juiz.use()
	h.assert_eq(juiz.page_name, "quem", "who are you, once")
	h.assert_eq(_texts(juiz), ["Voltar"], "its page offers the way back")
	juiz.use()
	h.assert_eq(_texts(juiz), ["As regras", "O placar", "Tchau"], "back on the start, it is not offered again")
	h.assert_eq(juiz.data["used"], ["start/2"], "the talk keeps what was taken in its data, which is saved")

func test_a_line_says_who_says_it(h: TestHelper) -> void:
	var gandula: Dialog = _talk("gandula")
	gandula.use()
	h.assert_eq([gandula.who(), String((gandula.says() as Dictionary)["pt"])], ["gandula", "Perdi as bolas no mato."], "the ball kid says it")
	gandula.use()
	gandula.use()
	h.assert_eq(gandula.who(), "", "a plain line is the Dialog's own")

func test_a_greeting_of_a_list_is_drawn_by_the_seed(h: TestHelper) -> void:
	var juiz: Dialog = _talk("juiz")
	var drawn: Dictionary = {}
	for seed: int in 30:
		drawn[String((juiz.greeting(seed) as Dictionary)["pt"])] = true
	h.assert_eq(drawn.size(), 3, "thirty seeds draw the three lines")
	h.assert_eq(juiz.greeting(7), _talk("juiz").greeting(7), "the same seed, the same line")

func test_two_dialogs_of_the_same_thing_do_not_share_their_state(h: TestHelper) -> void:
	var one: Dialog = _talk("juiz")
	var two: Dialog = _talk("juiz")
	one.use()
	one.step(2)
	one.use()
	h.assert_true(not two.open, "the other is still closed")
	two.use()
	h.assert_eq(_texts(two), ["As regras", "O placar", "Quem é você?", "Tchau"], "and offers what the first took once")

func test_a_goto_to_no_page_and_a_choice_with_nothing_are_warned(h: TestHelper) -> void:
	h.assert_eq(DialogValidator.new().validate(God.things), [] as Array[String], "the umpire and the ball kid are right")
	var wrong: Array[String] = DialogValidator.problems("dialog.torto", { "first": [{ "page": "fim", "when": "x" }], "pages": {
		"start": { "says": [], "choices": [{ "text": {}, "goto": "nada" }, { "text": {} }] }, "vazia": {} } })
	h.assert_eq(wrong.size(), 5, "no page fim, a when that is no list, goto nada, a choice with nothing, an empty page: %s" % [wrong])

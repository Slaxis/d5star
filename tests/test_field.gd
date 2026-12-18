# Tests for the Field (D12a, sw1:R1, "Specie é o nosso Variant, é um campo que iterage com outras instancias da
# 'especie' dele [...] e pode escrever comportamentos especiais na combinação"): every field of a Thing is of a
# Field; a Thing declares the Field of each field in `fields`, and its heirs inherit it; a Field combines two
# values of it, a heir's over its ancestor's and an effect's over the raw one, and settles what a field reads. A
# Field is a Thing of the content, one file of JSON, or a word of `Field.TYPES`.
#
# The marks of an event are declared as the fields of any Thing (D12b, "evento é basicamente uma thing de campos"):
# the boot warns of a `{mark}` of its text, or an `effect.on`, it does not declare, and a mark sent that it does not
# declare, or of another Field, warns the first time.
#
# A field of a `ref` names a Thing whose chain reaches the `of` of its Field, and one that points to nothing stops
# the boot (D12c, sw1:R1, "um id que não aponta para nada para o boot"), as do the ids of the fields a module declares
# in the Things of the def `ref`.
#
# They run on the rally's Things, which declare their fields: the ball's speed is a `rapidez`, an int from 0 to 12;
# and the rally's events declare their marks.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

func tests() -> Array:
	return [
		"test_a_declared_field_settles_by_its_field",
		"test_an_heir_inherits_the_declaration",
		"test_an_effect_over_a_field_goes_through_its_field",
		"test_a_field_combines_a_heirs_value_its_own_way",
		"test_a_new_field_is_one_file",
		"test_a_field_of_no_field_or_of_another_type_is_a_warning",
		"test_a_mark_the_event_does_not_declare_warns_once",
		"test_a_text_that_fills_an_undeclared_mark_warns_at_boot",
		"test_a_ref_to_no_thing_stops_the_boot",
		"test_a_ref_to_a_thing_of_another_kind_stops_the_boot",
		"test_an_id_of_a_declared_ref_field_that_points_to_nothing_stops_the_boot",
		"test_a_ref_target_is_written_as_its_type_is_named",
		"test_a_ref_target_in_snake_case_stops_the_boot_and_says_how",
		"test_a_declaration_is_named_as_the_file_of_its_type",
		"test_a_field_that_is_no_text_stops_the_boot_and_crashes_nothing",
	]

# What a declared field reads is settled by its Field: a JSON number is an int for an `int`, and the rapidez
# stays between its min and its max.
func test_a_declared_field_settles_by_its_field(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(typeof(ball.data["x"]), TYPE_FLOAT, "the JSON gives a float")
	h.assert_eq(typeof(ball.attr("x")), TYPE_INT, "and the field of an int reads an int")
	h.assert_eq(ball.field_of("speed").__name__, "rapidez", "the speed is a rapidez")
	ball.data["speed"] = 20
	h.assert_eq(ball.attr("speed"), 12, "above its max, it reads the max")
	ball.data["speed"] = -1
	h.assert_eq(ball.attr("speed"), 0, "below its min, the min")
	h.assert_true(ball.field_of("cor") == null, "a field it does not declare is of the native Field")

# A heir inherits the declarations of its chain, and adds its own over them.
func test_an_heir_inherits_the_declaration(h: TestHelper) -> void:
	var left: Thing = God.things.create("esquerda") as Thing
	h.assert_eq(left.field_of("skill").__name__, "stat", "the left racket's skill is a stat, as the racket declares")
	h.assert_eq(left.field_of("side").__name__, "text", "and its side a text")
	var heir: Dictionary = Field.merge_fields({ "fields": { "a": "int" }, "a": 1.0 }, { "fields": { "b": "text" } })
	h.assert_eq(heir["fields"], { "a": "int", "b": "text" }, "a heir's declarations go over its ancestor's")

# An effect over a field goes through its Field: the rush can not take the ball past the max; and a Field that
# combines its own way takes each change through its `combine`.
func test_an_effect_over_a_field_goes_through_its_field(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var rush := Effect.new()
	rush.data = { "mods": { "speed": "+20" } }
	ball.add(rush)
	h.assert_eq(ball.attr("speed"), 12, "2 and 20 more, settled by the rapidez, is 12")
	Field.keep("rapidez", _stubborn())
	h.assert_eq(ball.attr("speed"), 2, "a rapidez that keeps what it had takes no change of an effect")
	Field.forget()
	h.assert_eq(ball.attr("speed"), 12, "and the rapidez of the content is back")

# A Field decides how a heir's value meets its ancestor's: the greater stays, for one that keeps the greater.
func test_a_field_combines_a_heirs_value_its_own_way(h: TestHelper) -> void:
	h.assert_eq(Field.merge_fields({ "a": 5.0, "fields": { "a": "int" } }, { "a": "+1" })["a"], 6.0,
		"the native combination works the operator on the inherited value")
	Field.keep("maior", _greater())
	h.assert_eq(Field.merge_fields({ "a": 5.0, "fields": { "a": "maior" } }, { "a": 3.0 })["a"], 5.0,
		"a Field that keeps the greater keeps 5 over a heir's 3")
	h.assert_eq(Field.merge_fields({ "a": 5.0, "fields": { "a": "maior" } }, { "a": 8.0 })["a"], 8.0,
		"and takes the heir's 8")
	Field.forget()

# A new Field is one Thing of JSON: its type, its min and its max.
func test_a_new_field_is_one_file(h: TestHelper) -> void:
	God.things.register_type({ "id": "Field.percent", "type": "float", "min": 0, "max": 100 })
	var percent: Field = Field.find("percent")
	h.assert_true(percent != null, "a Thing heir of Field is a Field")
	h.assert_eq(percent.settle(150), 100.0, "150 percent reads 100")
	h.assert_eq(typeof(percent.settle(5)), TYPE_FLOAT, "and an int reads a float")
	h.assert_true(percent.fits(50.0) and not percent.fits("cinquenta"), "a number fits it, a text does not")

# The boot warns of a field declared of a name that is no Field, of a value of another type, and of a Field of
# no type it knows.
func test_a_field_of_no_field_or_of_another_type_is_a_warning(h: TestHelper) -> void:
	var validator := FieldValidator.new()
	h.assert_eq(validator.validate(God.things), [] as Array[String], "the rally declares every field right")
	var box: Dictionary = { "fields": { "peso": "int", "cor": "nenhuma", "lado": "text" }, "peso": "dez", "lado": "esquerda" }
	h.assert_eq(validator.issues_of("Thing.caixa", box, God.things), [
		"Thing 'Thing.caixa': the field 'peso' is \"dez\", which is no int",
		"Thing 'Thing.caixa': the field 'cor' is of 'nenhuma', which is no Field",
	] as Array[String], "a text for an int, and a Field no Thing is, are said; the side is right")
	God.things.register_type({ "id": "Field.enorme", "type": "huge" })
	h.assert_eq(validator.issues_of("Field.enorme", { "type": "huge" }, God.things), [
		"Field 'Field.enorme': its type 'huge' is none of any, int, float, text, bool, list, map, thing, ref",
	] as Array[String], "a Field of a type no word names is said")

# A mark sent that the event does not declare, or of another Field, is said; once for each mark of each event.
# The event is made by hand: `Event.make` would warn, and a warning makes the run red.
func test_a_mark_the_event_does_not_declare_warns_once(h: TestHelper) -> void:
	var arrived := Event.new()
	arrived.__qualname__ = "Event.chegada"
	arrived.data = { "ldo": "esquerda", "y": "dez", "bola": God.things.create("bola") }
	h.assert_eq(Event.marks_wrong(arrived, arrived.data), [
		"Event 'chegada': the mark 'ldo' is not declared in its fields",
		"Event 'chegada': the mark 'y' is \"dez\", which is no int",
	] as Array[String], "a mark typed wrong and a text for an int are said; the ball is a thing")
	h.assert_eq(Event.warn_marks("teste.chegada", arrived).size(), 2, "the first time it is sent, it warns")
	h.assert_eq(Event.warn_marks("teste.chegada", arrived), [] as Array[String], "and never again")
	var serve := Event.new()
	serve.__qualname__ = "saque.reto"
	h.assert_eq(Event.marks_wrong(serve, { "qualquer": 1 }), [] as Array[String], "an event that declares no mark says nothing")

# An event that declares its marks is checked at the boot: what its text fills and where its effect lands.
func test_a_text_that_fills_an_undeclared_mark_warns_at_boot(h: TestHelper) -> void:
	var validator := FieldValidator.new()
	var goal: Dictionary = { "fields": { "lado": "text" }, "effect": { "on": "alvo", "turns": 1 },
		"text": { "pt": "{quem} marcou pela {lado}.", "en": "{quem} scored for {lado}." } }
	h.assert_eq(validator.issues_of("Event.gol", goal, God.things), [
		"Event 'Event.gol': its text fills '{quem}', a mark it does not declare",
		"Event 'Event.gol': its effect lands on 'alvo', a mark it does not declare",
	] as Array[String], "a mark the text fills and the effect's mark, undeclared, are said once each")
	goal["fields"] = { "lado": "text", "quem": "thing", "alvo": "thing" }
	h.assert_eq(validator.issues_of("Event.gol", goal, God.things), [] as Array[String], "declared, nothing is said")

# The court's die is a `dado`, a ref of dice: a name no Thing has stops the boot.
func test_a_ref_to_no_thing_stops_the_boot(h: TestHelper) -> void:
	var validator := FieldValidator.new()
	h.assert_eq(validator.stops(God.things), [] as Array[String], "the rally's court names a die that exists")
	h.assert_eq(God.boot_errors(), [] as Array[String], "and the rally boots")
	var court: Dictionary = God.things.type_of("quadra").data.duplicate(true)
	court["dice"] = "dice.rali"
	h.assert_eq(validator.broken_of("Universe.match.quadra", court, God.things), [
		"Thing 'Universe.match.quadra': the field 'dice' names 'dice.rali', which is no Thing",
	] as Array[String], "a die typed wrong stops the boot")
	court["dice"] = ""
	h.assert_eq(validator.broken_of("Universe.match.quadra", court, God.things), [] as Array[String], "an empty field names nothing")

# A ref names a Thing whose chain reaches its `of`: a ball is no die.
func test_a_ref_to_a_thing_of_another_kind_stops_the_boot(h: TestHelper) -> void:
	var court: Dictionary = God.things.type_of("quadra").data.duplicate(true)
	court["dice"] = "bola"
	h.assert_eq(FieldValidator.new().broken_of("Universe.match.quadra", court, God.things), [
		"Thing 'Universe.match.quadra': the field 'dice' names 'bola', which is no dice",
	] as Array[String], "a Thing of another kind stops the boot too")

# The ids of the fields a module declares in the Things of the def `ref` stop the boot as well: the line a KindDef
# finds wrong in its Things is a reason not to boot; a declared field no Thing fills only warns.
func test_an_id_of_a_declared_ref_field_that_points_to_nothing_stops_the_boot(h: TestHelper) -> void:
	h.assert_eq(RefsValidator.new().stops(God.things), [] as Array[String], "the rally's ids point to Things")
	var mutants := KindDef.new()
	mutants.def_id = "mutant"
	mutants.add_thing({ "id": "metallic", "element": "scrapp" })
	mutants.add_thing({ "id": "glassy", "element": "" })
	var fields: Dictionary = { "element": "Mechanic", "habitat[]": "Mechanic" }
	h.assert_eq(mutants.issues(fields), [
		"Thing 'metallic' (mutant): element 'scrapp' is no Mechanic",
	] as Array[String], "an id that points to nothing is a line that stops the boot")
	h.assert_eq(mutants.unfilled(fields), [
		"ref 'mutant': no mutant has habitat[]",
	] as Array[String], "and a declared field no Thing fills only warns")

# A target is written as the Def it names is (D71): the rally's `Ref.lado` names `Lado`, and the field is checked by
# it, so an `oposto` that is no Lado stops the boot.
func test_a_ref_target_is_written_as_its_type_is_named(h: TestHelper) -> void:
	h.assert_eq((God.things.def("Ref") as KindDef).get_thing("lado").get("fields"), { "oposto": "Lado" }, "the rally writes its target as the type")
	var west: Dictionary = (God.things.def("Lado") as KindDef).get_thing("oeste")
	west["oposto"] = "lest"
	var found: Array[String] = RefsValidator.new().stops(God.things)
	west["oposto"] = "leste"
	h.assert_eq(found, ["Thing 'oeste' (Lado): oposto 'lest' is no Lado"] as Array[String], "a typo in the field stops the boot")
	h.assert_eq(RefsValidator.new().stops(God.things), [] as Array[String], "and the right id passes")

# Nothing converts a target (D71): `"lado"` stops the boot and says to write `Lado`, where it used to name the table
# in silence, and it never becomes the warning of a def that holds no Things, which would drop the field's check.
func test_a_ref_target_in_snake_case_stops_the_boot_and_says_how(h: TestHelper) -> void:
	var declared: Dictionary = (God.things.def("Ref") as KindDef).get_thing("lado")
	declared["fields"] = { "oposto": "lado" }
	var stops: Array[String] = RefsValidator.new().stops(God.things)
	var warns: Array[String] = RefsValidator.new().validate(God.things)
	declared["fields"] = { "oposto": "Lado" }
	h.assert_eq(stops, ["ref 'Lado': oposto writes 'lado': write 'Lado' (D71)"] as Array[String], "it stops the boot, saying how")
	h.assert_eq(warns.filter(func(line: String) -> bool: return line.contains("oposto")), [], "and no warning says it twice")
	h.assert_eq([Refs.written_as("lado"), Refs.written_as("Lado"), Refs.written_as("class"), Refs.written_as("nada")],
		["Lado", "", "", ""], "the snake case of a table is told; the right one, class and a word of no table are not")
	h.assert_eq(RefsValidator.new().stops(God.things), [] as Array[String], "and the rally boots again")

# The name of a declaration is the file of its type (D70): `Ref.map_template` speaks of `MapTemplate`, since a capital
# past the first word stops the boot.
func test_a_declaration_is_named_as_the_file_of_its_type(h: TestHelper) -> void:
	h.assert_eq([Refs.def_of("map_template"), Refs.def_of("lado"), Refs.def_of("class")], ["MapTemplate", "Lado", "class"],
		"a name in snake case is the root type of its file")
	h.assert_true(Refs.declares("Ref.map_template") and Id.capital_inside("Ref.map_template") == "",
		"Ref.map_template is a declaration the boot reads")
	h.assert_true(Id.capital_inside("Ref.MapTemplate") != "", "and Ref.MapTemplate has a capital past the first word")

# `Field` is reserved (D20, pf:R18): a field of the game written as in 0.17, `"fields": { "elf": 6 }`, a map of
# weights, declares no Field. It stops the boot, saying what to do, and nothing crashes on the number: neither the
# validator, nor the merge of a heir, nor the Thing that reads its fields.
func test_a_field_that_is_no_text_stops_the_boot_and_crashes_nothing(h: TestHelper) -> void:
	var validator := FieldValidator.new()
	var elves: Dictionary = { "fields": { "elf": 6, "reindeer": 4, "peso": "int" }, "peso": 2 }
	h.assert_eq(validator.broken_of("Thing.trenó", elves, God.things), [
		"Thing 'Thing.trenó': 'fields' declares the Field of each field, and 'elf' is 6, no Field: the key is reserved (0.18), rename the field",
		"Thing 'Thing.trenó': 'fields' declares the Field of each field, and 'reindeer' is 4, no Field: the key is reserved (0.18), rename the field",
	] as Array[String], "each number stops the boot, by its field")
	h.assert_eq(validator.issues_of("Thing.trenó", elves, God.things), [] as Array[String],
		"the warnings say nothing of it again, and the field of a Field still reads right")
	var heir: Dictionary = Field.merge_fields(elves, { "elf": 7, "peso": 3 })
	h.assert_eq([heir["elf"], heir["peso"]], [7, 3], "a heir merges over it as over any field")
	var sled := Thing.new()
	sled.__qualname__ = "trenó"
	sled.data = elves.duplicate(true)
	h.assert_eq([sled.field_of("elf"), sled.field_of("peso") != null, sled.attribute("peso")], [null, true, 2],
		"a Thing reads its fields: a number declares no Field")
	God.things.register_type({ "id": "Field.doze", "type": 12 })
	h.assert_eq(validator.issues_of("Field.doze", { "type": 12 }, God.things), [
		"Field 'Field.doze': its type '12' is none of any, int, float, text, bool, list, map, thing, ref",
	] as Array[String], "a Field whose type is a number is said, no crash either")

# A rapidez that keeps what it had: an effect changes nothing.
func _stubborn() -> Field:
	return _a_field("func combine(base: Variant, _written: Variant) -> Variant:\n\treturn base\n", "rapidez")

# A Field that keeps the greater of two numbers.
func _greater() -> Field:
	return _a_field("func combine(base: Variant, written: Variant) -> Variant:\n\treturn maxf(float(base), float(written))\n", "maior")

func _a_field(body: String, name: String) -> Field:
	var script := GDScript.new()
	script.source_code = "extends Field\n\n" + body
	script.reload()
	var made: Field = script.new()
	made.__qualname__ = name
	made.data = { "type": "float" }
	return made

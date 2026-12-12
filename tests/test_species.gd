# Tests for the Species (D12a, sw1:R1, "Specie é o nosso Variant, é um campo que iterage com outras instancias da
# 'especie' dele [...] e pode escrever comportamentos especiais na combinação"): every field of a Thing is of a
# species; a Thing declares the species of its fields in `species`, and its heirs inherit it; a species combines two
# values of it, a heir's over its ancestor's and an effect's over the raw one, and settles what a field reads. A
# species is a Thing of the content, one file of JSON, or a word of `Species.TYPES`.
#
# The marks of an event are declared as the fields of any Thing (D12b, "evento é basicamente uma thing de campos"):
# the boot warns of a `{mark}` of its text, or an `effect.on`, it does not declare, and a mark sent that it does not
# declare, or of another species, warns the first time.
#
# A field of a `ref` names a Thing whose chain reaches the `of` of its species, and one that points to nothing stops
# the boot (D12c, sw1:R1, "um id que não aponta para nada para o boot"), as do the ids of the fields a module declares
# in the Things of the def `ref`.
#
# They run on the rally's Things, which declare their fields: the ball's speed is a `rapidez`, an int from 0 to 12;
# and the rally's events declare their marks.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")

func tests() -> Array:
	return [
		"test_a_declared_field_settles_by_its_species",
		"test_an_heir_inherits_the_declaration",
		"test_an_effect_over_a_field_goes_through_its_species",
		"test_a_species_combines_a_heirs_value_its_own_way",
		"test_a_new_species_is_one_file",
		"test_a_field_of_no_species_or_of_another_type_is_a_warning",
		"test_a_mark_the_event_does_not_declare_warns_once",
		"test_a_text_that_fills_an_undeclared_mark_warns_at_boot",
		"test_a_ref_to_no_thing_stops_the_boot",
		"test_a_ref_to_a_thing_of_another_kind_stops_the_boot",
		"test_an_id_of_a_declared_ref_field_that_points_to_nothing_stops_the_boot",
		"test_a_species_that_is_no_text_stops_the_boot_and_crashes_nothing",
	]

# What a declared field reads is settled by its species: a JSON number is an int for an `int`, and the rapidez
# stays between its min and its max.
func test_a_declared_field_settles_by_its_species(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	h.assert_eq(typeof(ball.data["x"]), TYPE_FLOAT, "the JSON gives a float")
	h.assert_eq(typeof(ball.attr("x")), TYPE_INT, "and the field of an int reads an int")
	h.assert_eq(ball.species_of("speed").thing_id, "rapidez", "the speed is a rapidez")
	ball.data["speed"] = 20
	h.assert_eq(ball.attr("speed"), 12, "above its max, it reads the max")
	ball.data["speed"] = -1
	h.assert_eq(ball.attr("speed"), 0, "below its min, the min")
	h.assert_true(ball.species_of("cor") == null, "a field it does not declare is of the native species")

# A heir inherits the declarations of its chain, and adds its own over them.
func test_an_heir_inherits_the_declaration(h: TestHelper) -> void:
	var left: Thing = God.things.create("esquerda") as Thing
	h.assert_eq(left.species_of("skill").thing_id, "stat", "the left racket's skill is a stat, as the racket declares")
	h.assert_eq(left.species_of("side").thing_id, "text", "and its side a text")
	var heir: Dictionary = Species.merge_fields({ "species": { "a": "int" }, "a": 1.0 }, { "species": { "b": "text" } })
	h.assert_eq(heir["species"], { "a": "int", "b": "text" }, "a heir's declarations go over its ancestor's")

# An effect over a field goes through its species: the rush can not take the ball past the max; and a species that
# combines its own way takes each change through its `combine`.
func test_an_effect_over_a_field_goes_through_its_species(h: TestHelper) -> void:
	var ball: Thing = God.things.create("bola") as Thing
	var rush := Effect.new()
	rush.data = { "mods": { "speed": "+20" } }
	ball.add(rush)
	h.assert_eq(ball.attr("speed"), 12, "2 and 20 more, settled by the rapidez, is 12")
	Species.keep("rapidez", _stubborn())
	h.assert_eq(ball.attr("speed"), 2, "a rapidez that keeps what it had takes no change of an effect")
	Species.forget()
	h.assert_eq(ball.attr("speed"), 12, "and the rapidez of the content is back")

# A species decides how a heir's value meets its ancestor's: the greater stays, for one that keeps the greater.
func test_a_species_combines_a_heirs_value_its_own_way(h: TestHelper) -> void:
	h.assert_eq(Species.merge_fields({ "a": 5.0, "species": { "a": "int" } }, { "a": "+1" })["a"], 6.0,
		"the native combination works the operator on the inherited value")
	Species.keep("maior", _greater())
	h.assert_eq(Species.merge_fields({ "a": 5.0, "species": { "a": "maior" } }, { "a": 3.0 })["a"], 5.0,
		"a species that keeps the greater keeps 5 over a heir's 3")
	h.assert_eq(Species.merge_fields({ "a": 5.0, "species": { "a": "maior" } }, { "a": 8.0 })["a"], 8.0,
		"and takes the heir's 8")
	Species.forget()

# A new species is one Thing of JSON: its type, its min and its max.
func test_a_new_species_is_one_file(h: TestHelper) -> void:
	God.things.register_type({ "id": "Species.percent", "type": "float", "min": 0, "max": 100 })
	var percent: Species = Species.find("percent")
	h.assert_true(percent != null, "a Thing heir of species is a species")
	h.assert_eq(percent.settle(150), 100.0, "150 percent reads 100")
	h.assert_eq(typeof(percent.settle(5)), TYPE_FLOAT, "and an int reads a float")
	h.assert_true(percent.fits(50.0) and not percent.fits("cinquenta"), "a number fits it, a text does not")

# The boot warns of a field declared of a name that is no species, of a value of another type, and of a species of
# no type it knows.
func test_a_field_of_no_species_or_of_another_type_is_a_warning(h: TestHelper) -> void:
	var validator := SpeciesValidator.new()
	h.assert_eq(validator.validate(God.things), [] as Array[String], "the rally declares every field right")
	var box: Dictionary = { "species": { "peso": "int", "cor": "nenhuma", "lado": "text" }, "peso": "dez", "lado": "esquerda" }
	h.assert_eq(validator.issues_of("thing.caixa", box, God.things), [
		"Thing 'thing.caixa': the field 'peso' is \"dez\", which is no int",
		"Thing 'thing.caixa': the field 'cor' is of 'nenhuma', which is no species",
	] as Array[String], "a text for an int, and a species no Thing is, are said; the side is right")
	God.things.register_type({ "id": "Species.enorme", "type": "huge" })
	h.assert_eq(validator.issues_of("species.enorme", { "type": "huge" }, God.things), [
		"Species 'species.enorme': its type 'huge' is none of any, int, float, text, bool, list, map, thing, ref",
	] as Array[String], "a species of a type no word names is said")

# A mark sent that the event does not declare, or of another species, is said; once for each mark of each event.
# The event is made by hand: `Event.make` would warn, and a warning makes the run red.
func test_a_mark_the_event_does_not_declare_warns_once(h: TestHelper) -> void:
	var arrived := Event.new()
	arrived.thing_id = "chegada"
	arrived.ancestor = "event"
	arrived.data = { "ldo": "esquerda", "y": "dez", "bola": God.things.create("bola") }
	h.assert_eq(Event.marks_wrong(arrived, arrived.data), [
		"Event 'chegada': the mark 'ldo' is not declared in its species",
		"Event 'chegada': the mark 'y' is \"dez\", which is no int",
	] as Array[String], "a mark typed wrong and a text for an int are said; the ball is a thing")
	h.assert_eq(Event.warn_marks("teste.chegada", arrived).size(), 2, "the first time it is sent, it warns")
	h.assert_eq(Event.warn_marks("teste.chegada", arrived), [] as Array[String], "and never again")
	var serve := Event.new()
	serve.thing_id = "reto"
	serve.ancestor = "saque"
	h.assert_eq(Event.marks_wrong(serve, { "qualquer": 1 }), [] as Array[String], "an event that declares no mark says nothing")

# An event that declares its marks is checked at the boot: what its text fills and where its effect lands.
func test_a_text_that_fills_an_undeclared_mark_warns_at_boot(h: TestHelper) -> void:
	var validator := SpeciesValidator.new()
	var goal: Dictionary = { "species": { "lado": "text" }, "effect": { "on": "alvo", "turns": 1 },
		"text": { "pt": "{quem} marcou pela {lado}.", "en": "{quem} scored for {lado}." } }
	h.assert_eq(validator.issues_of("event.gol", goal, God.things), [
		"Event 'event.gol': its text fills '{quem}', a mark it does not declare",
		"Event 'event.gol': its effect lands on 'alvo', a mark it does not declare",
	] as Array[String], "a mark the text fills and the effect's mark, undeclared, are said once each")
	goal["species"] = { "lado": "text", "quem": "thing", "alvo": "thing" }
	h.assert_eq(validator.issues_of("event.gol", goal, God.things), [] as Array[String], "declared, nothing is said")

# The court's die is a `dado`, a ref of dice: a name no Thing has stops the boot.
func test_a_ref_to_no_thing_stops_the_boot(h: TestHelper) -> void:
	var validator := SpeciesValidator.new()
	h.assert_eq(validator.stops(God.things), [] as Array[String], "the rally's court names a die that exists")
	h.assert_eq(God.boot_errors(), [] as Array[String], "and the rally boots")
	var court: Dictionary = God.things.type_of("quadra").data.duplicate(true)
	court["dice"] = "dice.rali"
	h.assert_eq(validator.broken_of("universe.match.quadra", court, God.things), [
		"Thing 'universe.match.quadra': the field 'dice' names 'dice.rali', which is no Thing",
	] as Array[String], "a die typed wrong stops the boot")
	court["dice"] = ""
	h.assert_eq(validator.broken_of("universe.match.quadra", court, God.things), [] as Array[String], "an empty field names nothing")

# A ref names a Thing whose chain reaches its `of`: a ball is no die.
func test_a_ref_to_a_thing_of_another_kind_stops_the_boot(h: TestHelper) -> void:
	var court: Dictionary = God.things.type_of("quadra").data.duplicate(true)
	court["dice"] = "bola"
	h.assert_eq(SpeciesValidator.new().broken_of("universe.match.quadra", court, God.things), [
		"Thing 'universe.match.quadra': the field 'dice' names 'bola', which is no dice",
	] as Array[String], "a Thing of another kind stops the boot too")

# The ids of the fields a module declares in the Things of the def `ref` stop the boot as well: the line a KindDef
# finds wrong in its Things is a reason not to boot; a declared field no Thing fills only warns.
func test_an_id_of_a_declared_ref_field_that_points_to_nothing_stops_the_boot(h: TestHelper) -> void:
	h.assert_eq(RefsValidator.new().stops(God.things), [] as Array[String], "the rally's ids point to Things")
	var mutants := KindDef.new()
	mutants.def_id = "mutant"
	mutants.add_thing({ "id": "metallic", "element": "scrapp" })
	mutants.add_thing({ "id": "glassy", "element": "" })
	var fields: Dictionary = { "element": "mechanic", "habitat[]": "mechanic" }
	h.assert_eq(mutants.issues(fields), [
		"Thing 'metallic' (mutant): element 'scrapp' is no mechanic",
	] as Array[String], "an id that points to nothing is a line that stops the boot")
	h.assert_eq(mutants.unfilled(fields), [
		"ref 'mutant': no mutant has habitat[]",
	] as Array[String], "and a declared field no Thing fills only warns")

# `species` is reserved (D20, pf:R18): a field of the game written as in 0.17, `"species": { "elf": 6 }`, a map of
# weights, declares no species. It stops the boot, saying what to do, and nothing crashes on the number: neither the
# validator, nor the merge of a heir, nor the Thing that reads its fields.
func test_a_species_that_is_no_text_stops_the_boot_and_crashes_nothing(h: TestHelper) -> void:
	var validator := SpeciesValidator.new()
	var elves: Dictionary = { "species": { "elf": 6, "reindeer": 4, "peso": "int" }, "peso": 2 }
	h.assert_eq(validator.broken_of("thing.trenó", elves, God.things), [
		"Thing 'thing.trenó': 'species' declares the species of its fields, and 'elf' is 6, no species: the key is reserved (0.18), rename the field",
		"Thing 'thing.trenó': 'species' declares the species of its fields, and 'reindeer' is 4, no species: the key is reserved (0.18), rename the field",
	] as Array[String], "each number stops the boot, by its field")
	h.assert_eq(validator.issues_of("thing.trenó", elves, God.things), [] as Array[String],
		"the warnings say nothing of it again, and the field of a species still reads right")
	var heir: Dictionary = Species.merge_fields(elves, { "elf": 7, "peso": 3 })
	h.assert_eq([heir["elf"], heir["peso"]], [7, 3], "a heir merges over it as over any field")
	var sled := Thing.new()
	sled.thing_id = "trenó"
	sled.data = elves.duplicate(true)
	h.assert_eq([sled.species_of("elf"), sled.species_of("peso") != null, sled.attribute("peso")], [null, true, 2],
		"a Thing reads its fields: a number declares no species")
	God.things.register_type({ "id": "Species.doze", "type": 12 })
	h.assert_eq(validator.issues_of("species.doze", { "type": 12 }, God.things), [
		"Species 'species.doze': its type '12' is none of any, int, float, text, bool, list, map, thing, ref",
	] as Array[String], "a species whose type is a number is said, no crash either")

# A rapidez that keeps what it had: an effect changes nothing.
func _stubborn() -> Species:
	return _species("func combine(base: Variant, _written: Variant) -> Variant:\n\treturn base\n", "rapidez")

# A species that keeps the greater of two numbers.
func _greater() -> Species:
	return _species("func combine(base: Variant, written: Variant) -> Variant:\n\treturn maxf(float(base), float(written))\n", "maior")

func _species(body: String, name: String) -> Species:
	var script := GDScript.new()
	script.source_code = "extends Species\n\n" + body
	script.reload()
	var made: Species = script.new()
	made.thing_id = name
	made.data = { "type": "float" }
	return made

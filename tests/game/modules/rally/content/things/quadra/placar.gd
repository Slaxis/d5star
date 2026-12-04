# The score, on the table: a point missed by one side is the other's; and it counts each rush (`effect.embalo`)
# that ran out, so a match says it went through the effect too.
extends Mechanic

func _on_attach() -> void:
	big_thing.data["placar"] = { "esquerda": 0, "direita": 0 }
	big_thing.data["embalos"] = 0

func _on_event(e: Event) -> void:
	var court: Thing = big_thing
	if e.is_a("event.ponto"):
		var score: Dictionary = court.data["placar"]
		var scorer: String = "direita" if String(e.data.get("lado", "")) == "esquerda" else "esquerda"
		score[scorer] = int(score[scorer]) + 1
	elif String(e.data.get("effect", "")) == "embalo":
		court.data["embalos"] = int(court.data["embalos"]) + 1

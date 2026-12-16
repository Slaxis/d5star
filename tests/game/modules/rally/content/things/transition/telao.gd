# Transition.telao — the big screen of the court comes down: a transition the module brings with a script (D53). It
# overrides `close` and `open` and counts each move it makes, its own state; the cover moves as its data says.
extends Transition

func close(cover: TextureRect) -> void:
	data["closed"] = int(data.get("closed", 0)) + 1
	dress(cover)
	await move(cover, 1.0, float(attr("close", 0.1)))

func open(cover: TextureRect) -> void:
	data["opened"] = int(data.get("opened", 0)) + 1
	await move(cover, 0.0, float(attr("open", 0.1)))

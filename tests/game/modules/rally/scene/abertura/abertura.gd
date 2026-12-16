# The opening of the rally: its name on the screen for a moment, then the court. The court comes in behind the
# curtain the flow asks for on the exit `play` (D53): the rally is the first game of the Flow's transitions.
extends Menu

## Seconds the name stays before the court comes in.
const SECONDS: float = 1.2

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var label := Label.new()
	label.text = "rally"
	label.set_anchors_preset(Control.PRESET_FULL_RECT)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	var timer := Timer.new()
	timer.one_shot = true
	timer.wait_time = SECONDS
	timer.timeout.connect(go.bind("play"))
	add_child(timer)
	timer.start()

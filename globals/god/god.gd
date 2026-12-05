# God — game-facing service locator. Autoload entry composed of
# four Hubs, each a D5Hub:
#
#   God.things  — ThingHub: Thing system (catalog, lifecycle, content)
#   God.rules   — RuleHub:  active Codex resource + future rule queries
#   God.media   — MediaHub: typed media (texture/shader/sound/scene/script/json)
#                 and the painted sprites (paint/chroma/palette)
#   God.saves   — SaveHub:  the player's files (saved match, hall of fame, settings)
#
# Game code calls God.<hub>.<method>; God itself holds no domain
# logic: it builds the Hubs and connects each to Drive's module
# change, without knowing which of them keeps something of the module,
# and has the saves apply the player's settings, once.
#
# Layer rule: game code → God; engine plumbing → Drive. The Hubs
# call Drive for resolution, never The above them; only Loaders touch
# Godot's resource APIs.
extends Node

var things: ThingHub
var rules: RuleHub
var media: MediaHub
var saves: SaveHub

func _ready() -> void:
	things = ThingHub.new()
	rules = RuleHub.new()
	media = MediaHub.new()
	saves = SaveHub.new()
	# A species is a Thing of the content: God's hub makes it when a declaration
	# names it, so the Thing never calls up for it (D12a); a module change
	# forgets the ones made.
	Species.maker = things.create
	# The catalog, the same way: a Thing finds what it inherits, and makes what it
	# lends, without calling God (D14a).
	Thing.catalog = things.catalog()
	Drive.active_module_changed.connect(func(_module_id: String) -> void: Species.forget())
	for hub: D5Hub in hubs():
		Drive.active_module_changed.connect(hub.on_module_changed)
	saves.apply_settings(saves.load_settings())

# The game ends (D24, sw1:R13): every channel closes here, after the scene and the autoloads of the game left the
# tree, and before Godot takes the classes down. What an ear held dies now, with `Channel` still there to close its
# own channel; left for later, each such Thing ended in a script error and the process in a crash.
func _exit_tree() -> void:
	Channel.close_all()

# Every reason the game must not boot: a Thing with no Def to hold it, the
# Drive's, and an id that points to nothing, which the validators of the
# content find (D12c, sw1:R1; D14c).
func boot_errors() -> Array[String]:
	var all: Array[String] = Drive.def_errors()
	all.append_array(things.broken())
	return all

# Every Hub of God, in the order they hear the module change.
func hubs() -> Array[D5Hub]:
	var all: Array[D5Hub] = [things, rules, media, saves]
	return all

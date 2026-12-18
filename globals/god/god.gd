# God — game-facing service locator. Autoload entry composed of
# five Hubs, each a D5Hub:
#
#   God.things  — ThingHub: Thing system (catalog, lifecycle, content)
#   God.rules   — RuleHub:  active Codex resource + future rule queries
#   God.media   — MediaHub: typed media (texture/shader/sound/scene/script/json)
#                 and the painted sprites (paint/chroma/palette)
#   God.saves   — SaveHub:  the player's files (saved match, hall of fame, settings)
#   God.modules — ModuleHub: the modules, which is active and which the player has (D67)
#
# God starts the language as it rises (D67): the definitions of the game are
# the language layer's (`DefManager.start()`), above the Drive, which is the
# disk and knows nothing of them.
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
var modules: ModuleHub

func _ready() -> void:
	# The language first (D67): the definitions join the Drive's managers before any module is made active.
	DefManager.start()
	modules = ModuleHub.new()
	things = ThingHub.new()
	rules = RuleHub.new()
	media = MediaHub.new()
	saves = SaveHub.new()
	# A Field is a Thing of the content: God's hub makes it when a declaration
	# names it, so the Thing never calls up for it (D12a); a module change
	# forgets the ones made, the hub's (`ThingHub.on_module_changed`).
	Field.maker = things.create
	# The catalog, the same way: a Thing finds what it inherits, and makes what it
	# lends, without calling God (D14a).
	Thing.catalog = things.catalog()
	# And the painter of a Drawing: the sheet of a Thing is data, and never calls God (D41).
	Drawing.painter = media
	for hub: D5Hub in hubs():
		Drive.active_module_changed.connect(hub.on_module_changed)
	Drive.active_module_changed.connect(_leave_out_broken_mods)
	saves.apply_settings(saves.load_settings())

# What the threads apart sent to who hears a channel, a screen, a log, is delivered here, on the main thread, each
# frame (D34).
func _process(_delta: float) -> void:
	Channel.flush()

# The game ends (D24, sw1:R13): every channel closes here, after the scene and the autoloads of the game left the
# tree, and before Godot takes the classes down. What an ear held dies now, with `Channel` still there to close its
# own channel; left for later, each such Thing ended in a script error and the process in a crash.
func _exit_tree() -> void:
	Channel.close_all()

# Every reason the game must not boot: a Thing with no Def to hold it, the
# Drive's, and an id that points to nothing, which the validators of the
# content find (D12c, sw1:R1; D14c).
func boot_errors() -> Array[String]:
	var all: Array[String] = things.errors()
	all.append_array(things.broken())
	return all

# The hubs heard the module, and the validators found what stops the boot: a
# line about a Thing that a mod of the player wrote, any layer of it, leaves
# that mod out, and the Drive activates the module again without it, so God
# hears it once more (D29, pf:R25). A Thing that only the game and the libraries
# wrote leaves nothing out: its line stops the boot. A listener of the module
# that comes after God hears the change again after a mod is left out.
func _leave_out_broken_mods(_module_id: String) -> void:
	var broke: Dictionary = {}    # the mod -> its lines
	for line: String in things.broken():
		var thing_id: String = Validator.thing_of(line)
		if thing_id == "":
			continue
		for path: String in things.paths_of(thing_id):
			var mod: String = Drive.player_mod_of(path)
			if mod == "":
				continue
			if not broke.has(mod):
				broke[mod] = []
			if not (broke[mod] as Array).has(line):
				(broke[mod] as Array).append(line)
	Drive.leave_out(broke)

# Every Hub of God, in the order they hear the module change.
func hubs() -> Array[D5Hub]:
	var all: Array[D5Hub] = [things, rules, media, saves, modules]
	return all

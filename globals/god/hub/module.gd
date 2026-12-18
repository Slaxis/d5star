# ModuleHub: God.modules, the door of the modules for a game and its screens (D67). Which module is active, which
# ones the player has, and which of the player's mods were left out: the questions a game asked the Drive, asked
# here. The modules are the Drive's, the disk's: this Hub keeps nothing and passes each call down.
extends D5Hub
class_name ModuleHub

## Makes a module active, by its id: its content takes the last one's place, and every Hub hears it. False when no
## module has that id.
func activate(id: String) -> bool:
	return Drive.set_module(id)

## The id of the active module; "" before any.
func active() -> String:
	return Drive.active_module()

## Every module the game and the player have.
func list() -> Array[ModuleInfo]:
	return Drive.list_modules()

## The player's mods the active module left out (D29), each { "path", "reasons" }, for the game to show the
## player; empty when every mod loaded.
func skipped() -> Array[Dictionary]:
	return Drive.skipped_mods()

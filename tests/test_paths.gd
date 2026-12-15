# Tests for the one walk of a folder (D43): the PathManager walks every folder of the module, in the same order on
# every system, and the Drive hands its walk to the managers that read folders, which know no manager.
extends RefCounted

const TestHelper := preload("res://addons/d5star/tests/helper.gd")
const ROOT := "user://test_paths"

func tests() -> Array:
	return [
		"test_the_path_manager_gives_files_by_name_files_before_folders",
		"test_the_path_manager_skips_names_with_a_dot_and_what_is_left_out",
		"test_the_path_manager_gives_each_file_by_the_name_an_exported_game_reads",
		"test_every_manager_walks_folders_through_the_path_manager",
	]

# `a/` comes before `b.json` by name, but a folder's files come first: the order is the same on every system.
func test_the_path_manager_gives_files_by_name_files_before_folders(h: TestHelper) -> void:
	_wipe(ROOT)
	for rel: String in ["c.json", "a/z.json", "a/b/y.json", "b.json", "a/x.json"]:
		_write(ROOT + "/" + rel)
	h.assert_eq(_rel(PathManager.new().files(ROOT, "json")), ["b.json", "c.json", "a/x.json", "a/z.json", "a/b/y.json"] as Array[String],
		"the files of each folder by name, then its folders, by name")
	var listed: Dictionary = PathManager.new().entries(ROOT)
	h.assert_eq(listed["files"], ["b.json", "c.json"] as Array[String], "one folder: its files by name")
	h.assert_eq(listed["folders"], ["a"] as Array[String], "and its folders by name")

func test_the_path_manager_skips_names_with_a_dot_and_what_is_left_out(h: TestHelper) -> void:
	_wipe(ROOT)
	for rel: String in ["a.json", ".hidden.json", ".git/b.json", "mod/c.json", "keep/d.json"]:
		_write(ROOT + "/" + rel)
	var paths: PathManager = PathManager.new()
	paths.left_out = func(path: String) -> bool: return path.ends_with("/mod")
	h.assert_eq(_rel(paths.files(ROOT, "json")), ["a.json", "keep/d.json"] as Array[String],
		"no name with a dot, and nothing under what the game left out")

# An exported game lists `x.png.import` beside `x.png`, or only `x.gd.remap`: the walk gives `x.png` and `x.gd`, once.
func test_the_path_manager_gives_each_file_by_the_name_an_exported_game_reads(h: TestHelper) -> void:
	_wipe(ROOT)
	for rel: String in ["pic.png", "pic.png.import", "only.png.import", "code.gd.remap", "scene.tscn.remap"]:
		_write(ROOT + "/" + rel)
	h.assert_eq(_rel(PathManager.new().files(ROOT)), ["code.gd", "only.png", "pic.png", "scene.tscn"] as Array[String],
		"each file once, by the name the game opens")
	h.assert_eq(_rel(PathManager.new().files(ROOT, "gd")), ["code.gd"] as Array[String], "and by that name's extension")

# The Drive hands the managers the walk of its PathManager: a DefManager handed another walk reads what it gives.
func test_every_manager_walks_folders_through_the_path_manager(h: TestHelper) -> void:
	var pm: PathManager = Drive._m(PathManager.ID) as PathManager
	var dm: DefManager = Drive._m(DefManager.ID) as DefManager
	var am: AssetManager = Drive._m(AssetManager.ID) as AssetManager
	var mm: ModuleManager = Drive._m(ModuleManager.ID) as ModuleManager
	h.assert_eq(dm.files, Callable(pm, "files"), "the DefManager walks by the PathManager")
	h.assert_eq(dm.entries, Callable(pm, "entries"), "and lists by it")
	h.assert_eq(am.files, Callable(pm, "files"), "the AssetManager walks by it")
	h.assert_eq(mm.entries, Callable(pm, "entries"), "the ModuleManager lists by it")
	_wipe(ROOT)
	_write(ROOT + "/things/k.json", '[{ "id": "K.only" }]')
	var defs: DefManager = DefManager.new()
	defs.defs_root = ROOT + "/no_defs"
	var given: Array[String] = []
	defs.entries = pm.entries
	defs.files = func(root: String, _ext: String) -> Array[String]:
		given.append(root)
		return [] as Array[String]
	defs.scan()
	defs.apply_module_overrides([ROOT] as Array[String])
	h.assert_eq(given, [ROOT + "/things"] as Array[String], "a DefManager reads the folders through the walk it was handed")
	h.assert_eq(defs.thing_names(), [] as Array[String], "and only what that walk gave")

func _rel(paths: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for path: String in paths:
		out.append(path.trim_prefix(ROOT + "/").trim_prefix(ProjectSettings.globalize_path(ROOT) + "/"))
	return out

func _write(path: String, text: String = "{}") -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()

func _wipe(path: String) -> void:
	var dir: DirAccess = DirAccess.open(path)
	if dir == null:
		return
	dir.include_hidden = true
	for sub: String in dir.get_directories():
		_wipe(path + "/" + sub)
	for file: String in dir.get_files():
		DirAccess.remove_absolute(path + "/" + file)
	DirAccess.remove_absolute(path)

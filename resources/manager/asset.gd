# Asset manager: the .gd and .tscn assets of a folder, by id, as the PathManager walks it (D43).
extends D5Manager
class_name AssetManager

const ID := "assets"

func manager_id() -> String: return ID

var assets: Dictionary = {}

## The walk of a folder, the PathManager's `files` the Drive hands at boot (D43).
var files: Callable = Callable()

func _scan_assets(asset_path: String, assets_by_id: Dictionary) -> void:
	if not files.is_valid():
		push_error("AssetManager: no walk of a folder; the Drive hands the PathManager's at boot")
		return
	for entry_path: String in files.call(asset_path):
		var entry: String = entry_path.get_file()
		var ext: String = entry.get_extension().to_lower()
		if ext != "tscn" and ext != "gd":
			continue
		var asset_id: String = entry.get_basename().to_lower()
		var asset: Asset = Asset.new()
		asset.id = asset_id
		asset.kind = ext
		asset.path = entry_path
		if ext == "tscn":
			assets_by_id[asset_id] = asset
		elif not assets_by_id.has(asset_id) or assets_by_id[asset_id].kind != "tscn":
			assets_by_id[asset_id] = asset

func list(asset_path: String) -> Array[Asset]:
	var assets_by_id: Dictionary = {}
	_scan_assets(asset_path, assets_by_id)
	assets.clear()
	var results: Array[Asset] = []
	for asset in assets_by_id.values():
		results.append(asset)
		assets[asset.id] = asset
	return results

func lookup(asset_id: String) -> Asset:
	var key: String = _key(asset_id)
	if key == "":
		return null
	return assets.get(key, null)

extends Loader
class_name TextureLoader

func extensions() -> Array[String]:
	return ["png", "jpg", "jpeg", "webp"]

func load_resource(path: String) -> Variant:
	if path == "":
		return null
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	# An image Godot did not import is read from its bytes: a mod's image, in the user's folder, where Godot imports
	# nothing; and one of a folder Godot ignores (`.gdignore`), as the demo's game under `tests/`. A game's own images
	# are imported, and in an exported game no image sits there unimported, so this reads nothing of theirs.
	if not FileAccess.file_exists(path):
		return null
	var bytes: PackedByteArray = FileAccess.get_file_as_bytes(path)
	var image := Image.new()
	var read: int = ERR_FILE_UNRECOGNIZED
	match path.get_extension().to_lower():
		"png":
			read = image.load_png_from_buffer(bytes)
		"jpg", "jpeg":
			read = image.load_jpg_from_buffer(bytes)
		"webp":
			read = image.load_webp_from_buffer(bytes)
	if read != OK or image.is_empty():
		return null
	return ImageTexture.create_from_image(image)

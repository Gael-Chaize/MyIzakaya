class_name ArtImport
extends RefCounted

## Load an imported image and its optional same-name JSON.
## Returns {texture, metadata} on success or {error} on failure.
static func load_art(image_path: String) -> Dictionary:
	var texture := ResourceLoader.load(image_path, "Texture2D") as Texture2D if ResourceLoader.exists(image_path, "Texture2D") else null
	if texture == null:
		return {"error": "Texture introuvable ou invalide : %s" % image_path}

	var metadata: Dictionary = {}
	var json_path := image_path.get_basename() + ".json"
	if FileAccess.file_exists(json_path):
		var file := FileAccess.open(json_path, FileAccess.READ)
		if file == null:
			return {"error": "JSON illisible : %s" % json_path}
		var parser := JSON.new()
		if parser.parse(file.get_as_text()) != OK:
			return {"error": "%s, ligne %d : %s" % [json_path, parser.get_error_line(), parser.get_error_message()]}
		if not parser.data is Dictionary:
			return {"error": "Le JSON doit contenir un objet : %s" % json_path}
		metadata = parser.data
	return {"texture": texture, "metadata": metadata}

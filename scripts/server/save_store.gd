class_name SaveStore
extends RefCounted
## The game server's saves: one JSON file per document in a folder (on Fly.io
## a volume mounted at /data), written to a temporary file and renamed so a
## crash never leaves half a file. The folder is a `user://` or absolute path.
## Behind this small interface so a database can replace it when the server
## runs in several regions (docs/design/server.md).

var dir: String


func _init(folder: String) -> void:
	dir = folder
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(dir) if dir.begins_with("user://") else dir)


## The document `name`, or an empty dictionary when there is none.
func read(name: String) -> Dictionary:
	var path := "%s/%s.json" % [dir, name]
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {}


## Deletes the document `name` (nothing happens when there is none).
func remove(name: String) -> void:
	var path := "%s/%s.json" % [dir, name]
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path) if path.begins_with("user://") else path)


## Saves the document `name`. Returns false when it could not be written.
func write(name: String, data: Dictionary) -> bool:
	var path := "%s/%s.json" % [dir, name]
	var temp := path + ".tmp"
	var file := FileAccess.open(temp, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(data))
	file.close()
	return DirAccess.rename_absolute(
			ProjectSettings.globalize_path(temp) if temp.begins_with("user://") else temp,
			ProjectSettings.globalize_path(path) if path.begins_with("user://") else path) == OK

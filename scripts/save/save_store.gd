class_name SaveStore
extends RefCounted
## The only place that touches the file system for saves. A small seam so tests can point it at a
## temp directory or subclass it to inject write, short-write and rename failures. GDScript has no
## fsync, so write_text can only flush and close.

var dir: String


func _init(directory: String = "user://saves") -> void:
	dir = directory


func path(name: String) -> String:
	return dir.path_join(name)


func ensure_dir() -> Error:
	var err: Error = DirAccess.make_dir_recursive_absolute(dir)
	return OK if err == ERR_ALREADY_EXISTS else err


func exists(name: String) -> bool:
	return FileAccess.file_exists(path(name))


## "" when the file is missing or unreadable (both mean "nothing usable here").
func read_text(name: String) -> String:
	var f: FileAccess = FileAccess.open(path(name), FileAccess.READ)
	if f == null:
		return ""
	var text: String = f.get_as_text()
	f.close()
	return text


func write_text(name: String, text: String) -> Error:
	var f: FileAccess = FileAccess.open(path(name), FileAccess.WRITE)
	if f == null:
		return FileAccess.get_open_error()
	var stored: bool = f.store_string(text)
	f.flush()
	var err: Error = f.get_error()
	var length: int = f.get_length()
	f.close()
	if err != OK:
		return err
	if not stored or length != text.to_utf8_buffer().size():
		return ERR_FILE_CANT_WRITE
	return OK


## Renames over an existing target (POSIX semantics, verified on Linux and what Android uses).
func rename(from_name: String, to_name: String) -> Error:
	return DirAccess.rename_absolute(path(from_name), path(to_name))


func remove(name: String) -> Error:
	return DirAccess.remove_absolute(path(name))

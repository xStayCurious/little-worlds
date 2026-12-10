class_name SaveFaultStore
extends SaveStore
## A SaveStore that fails on demand. write_mode: "" (off), "fail" (error, nothing written),
## "disk_full" (half the text is written, then an error), "short" (half the text is written and OK is
## reported, as a lying disk would). write_on picks the nth write (1-based); 0 means every write.
## fail_renames holds "from>to" keys whose rename returns an error without doing anything.

var write_mode: String = ""
var write_on: int = 0
var fail_renames: Dictionary = {}
var writes: int = 0
var renames: Array[String] = []


func write_text(name: String, text: String) -> Error:
	writes += 1
	if write_mode == "" or (write_on > 0 and writes != write_on):
		return super.write_text(name, text)
	match write_mode:
		"fail":
			return ERR_FILE_CANT_WRITE
		"disk_full":
			super.write_text(name, text.substr(0, text.length() / 2))
			return ERR_FILE_CANT_WRITE
		"short":
			return super.write_text(name, text.substr(0, text.length() / 2))
	return ERR_BUG


func rename(from_name: String, to_name: String) -> Error:
	var key: String = "%s>%s" % [from_name, to_name]
	renames.append(key)
	if fail_renames.has(key):
		return ERR_FILE_CANT_WRITE
	return super.rename(from_name, to_name)

class_name LicenseRules
extends RefCounted
## CONTRACTS C8: ASSET_LICENSES.md registry table against the files under assets/.

const LICENSES_FILE := "ASSET_LICENSES.md"
const ALLOWED: Array[String] = ["Original-Project", "CC0-1.0", "CC-BY-4.0", "OFL-1.1", "MIT"]
const HEADER: Array[String] = ["path", "license", "author", "source", "notes"]


static func check(root: String) -> Array[String]:
	var parsed: Dictionary = parse(root)
	var findings: Array[String] = []
	findings.append_array(parsed["errors"])
	var seen: Dictionary = {}
	for row: Dictionary in parsed["rows"]:
		var path: String = row["path"]
		var where: String = "%s (row '%s')" % [LICENSES_FILE, path]
		if seen.has(path):
			findings.append("%s: duplicate row, a file needs exactly one" % where)
		seen[path] = true
		if path.contains("*") or path.contains("?") or path.contains("["):
			findings.append("%s: path must not be a glob" % where)
		elif not path.begins_with("assets/") or path.contains("..") or path.contains("\\") or path.contains("//"):
			findings.append("%s: path must be repo-relative under assets/" % where)
		elif not FileAccess.file_exists(root.path_join(path)):
			findings.append("%s: row has no file" % where)
		if not row["license"] in ALLOWED:
			findings.append("%s: license '%s' is not one of %s" % [where, row["license"], ", ".join(ALLOWED)])
		for field: String in ["author", "source"]:
			if String(row[field]) == "":
				findings.append("%s: %s is empty" % [where, field])
	for file: String in ValidatorFiles.list_files(root.path_join("assets")):
		var name: String = file.get_file()
		if ValidatorFiles.is_sidecar(file) or name == ".gdignore":
			continue
		var relative: String = ValidatorFiles.rel(root, file)
		if not seen.has(relative):
			findings.append("%s: no row in %s" % [relative, LICENSES_FILE])
	return findings


## {"rows": Array[Dictionary{path, license, author, source, notes}], "errors": Array[String]}
static func parse(root: String) -> Dictionary:
	var rows: Array[Dictionary] = []
	var errors: Array[String] = []
	var file: String = root.path_join(LICENSES_FILE)
	if not FileAccess.file_exists(file):
		errors.append("%s: missing" % LICENSES_FILE)
		return {"rows": rows, "errors": errors}
	var in_registry: bool = false
	var found_registry: bool = false
	var blocks: int = 0
	var in_block: bool = false
	for raw: String in FileAccess.get_file_as_string(file).split("\n"):
		var line: String = raw.strip_edges()
		if line.begins_with("## "):
			in_registry = line == "## Registry"
			found_registry = found_registry or in_registry
			in_block = false
			continue
		if not in_registry:
			continue
		if not line.begins_with("|"):
			in_block = false
			continue
		var block_start: bool = false
		if not in_block:
			in_block = true
			block_start = true
			blocks += 1
			if blocks > 1:
				errors.append("%s: the Registry section must contain exactly one table" % LICENSES_FILE)
		var cells: Array[String] = _cells(line)
		if block_start:
			block_start = false
			if cells != HEADER:
				errors.append("%s: table header must be '| path | license | author | source | notes |'" % LICENSES_FILE)
			continue
		if _is_separator(cells):
			continue
		if cells.size() != HEADER.size():
			errors.append("%s: malformed row '%s' (expected %d cells)" % [LICENSES_FILE, line, HEADER.size()])
			continue
		rows.append({"path": cells[0], "license": cells[1], "author": cells[2], "source": cells[3], "notes": cells[4]})
	if not found_registry:
		errors.append("%s: no '## Registry' section" % LICENSES_FILE)
	elif blocks == 0:
		errors.append("%s: the Registry section has no table" % LICENSES_FILE)
	return {"rows": rows, "errors": errors}


static func _cells(line: String) -> Array[String]:
	var out: Array[String] = []
	var inner: String = line.trim_prefix("|").trim_suffix("|")
	for cell: String in inner.split("|"):
		out.append(cell.strip_edges())
	return out


static func _is_separator(cells: Array[String]) -> bool:
	for cell: String in cells:
		if cell.replace("-", "").replace(":", "") != "" or cell == "":
			return false
	return true

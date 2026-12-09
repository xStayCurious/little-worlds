class_name NamingRules
extends RefCounted
## Lowercase snake_case names for every file and folder under assets/ and content/ (AGENTS.md).

const ROOTS: Array[String] = ["assets", "content"]
const DIR_PATTERN := "^[a-z0-9_]+\\z"
const FILE_PATTERN := "^[a-z0-9_]+(\\.[a-z0-9_]+)*\\z"
const ALLOWED_DOTFILES: Array[String] = [".gdignore"]


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	var dir_regex: RegEx = RegEx.create_from_string(DIR_PATTERN)
	var file_regex: RegEx = RegEx.create_from_string(FILE_PATTERN)
	for top: String in ROOTS:
		for dir: String in ValidatorFiles.list_dirs(root.path_join(top)):
			if dir_regex.search(dir.get_file()) == null:
				findings.append("%s: folder name must be lowercase snake_case" % ValidatorFiles.rel(root, dir))
		for file: String in ValidatorFiles.list_files(root.path_join(top)):
			var name: String = file.get_file()
			if name in ALLOWED_DOTFILES:
				continue
			if file_regex.search(name) == null:
				findings.append("%s: file name must be lowercase snake_case" % ValidatorFiles.rel(root, file))
	return findings

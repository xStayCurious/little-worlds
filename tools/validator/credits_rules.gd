class_name CreditsRules
extends RefCounted
## The parent-gate credits data must name every asset that needs attribution (ARCHITECTURE 6, T14 owns the file).
## Minimal contract until T14 defines the format: for every registry row whose license is not Original-Project,
## the credits file text contains the row's path and its author. Absent file = rule skipped.

const CREDITS_FILE := "content/core/credits.tres"


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	var file: String = root.path_join(CREDITS_FILE)
	if not FileAccess.file_exists(file):
		return findings
	var text: String = ValidatorFiles.read_text(file)
	var parsed: Dictionary = LicenseRules.parse(root)
	for row: Dictionary in parsed["rows"]:
		if row["license"] == "Original-Project":
			continue
		if not text.contains(row["path"]):
			findings.append("%s: out of date, missing credit for '%s'" % [CREDITS_FILE, row["path"]])
		elif row["author"] != "" and not text.contains(row["author"]):
			findings.append("%s: credit for '%s' lacks its author '%s'" % [CREDITS_FILE, row["path"], row["author"]])
	return findings

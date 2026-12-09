class_name AssetValidator
extends RefCounted
## Runs every ARCHITECTURE 4.10 rule against a project root and returns `path: message` findings.
## Each stage takes only the root, so fixtures under tests/fixtures/validator/ are validated in isolation.

const STAGES: Array[StringName] = [&"content", &"licenses", &"naming", &"svg", &"animations", &"credits", &"export"]


static func run(root: String, only: Array[StringName] = []) -> Array[String]:
	var findings: Array[String] = []
	for stage: StringName in STAGES:
		if only.is_empty() or stage in only:
			for finding: String in run_stage(stage, root):
				if not finding in findings:
					findings.append(finding)
	return findings


static func run_stage(stage: StringName, root: String) -> Array[String]:
	match stage:
		&"content":
			return ContentRules.check(root)
		&"licenses":
			return LicenseRules.check(root)
		&"naming":
			return NamingRules.check(root)
		&"svg":
			return SvgRules.check(root)
		&"animations":
			return AnimationRules.check(root)
		&"credits":
			return CreditsRules.check(root)
		&"export":
			return ExportRules.check(root)
	return ["validator: unknown stage '%s'" % stage]


## `--root <dir>` after `--` (default res://); relative paths are taken from the project folder.
static func root_from_args(args: PackedStringArray) -> String:
	var idx: int = args.find("--root")
	if idx < 0 or idx + 1 >= args.size():
		return "res://"
	var value: String = args[idx + 1]
	if value.begins_with("res://"):
		return value.trim_suffix("/") if value != "res://" else value
	if value.is_absolute_path():
		return ProjectSettings.localize_path(value).trim_suffix("/")
	return "res://".path_join(value).trim_suffix("/")

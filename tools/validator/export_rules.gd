class_name ExportRules
extends RefCounted
## D-010 / D-016 / D-018: the Android presets must stay offline, backup-free and credential-free.

const FILE := "export_presets.cfg"
const REQUIRED_PRESETS: Dictionary[String, String] = {
	"Android Release": "com.xstaycurious.littleworlds",
	"Android Dev": "com.xstaycurious.littleworlds.dev",
}
## Permission options that may be on (haptics); every other `permissions/*` switch must be off.
const ALLOWED_PERMISSIONS: Array[String] = ["permissions/vibrate"]
const REQUIRED_EXCLUDES: Array[String] = ["tests/*", "tools/*"]


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	var config := ConfigFile.new()
	var err: Error = config.load(root.path_join(FILE))
	if err != OK:
		findings.append("%s: cannot be read (%s)" % [FILE, error_string(err)])
		return findings
	var by_name: Dictionary[String, String] = {}
	for section: String in config.get_sections():
		if section.begins_with("preset.") and not section.ends_with(".options"):
			var preset_name: String = String(config.get_value(section, "name", ""))
			by_name[preset_name] = section
			findings.append_array(_check_preset(preset_name, section, config))
	for required: String in REQUIRED_PRESETS:
		if not by_name.has(required):
			findings.append("%s: required preset '%s' is missing" % [FILE, required])
			continue
		var options: String = by_name[required] + ".options"
		var package: String = String(config.get_value(options, "package/unique_name", ""))
		if package != REQUIRED_PRESETS[required]:
			findings.append("%s: preset '%s' package is '%s', must be '%s'" % [FILE, required, package, REQUIRED_PRESETS[required]])
	return findings


static func _check_preset(preset_name: String, section: String, config: ConfigFile) -> Array[String]:
	var findings: Array[String] = []
	var who: String = "%s: preset '%s'" % [FILE, preset_name]
	var filters: Array[String] = []
	for part: String in String(config.get_value(section, "exclude_filter", "")).split(","):
		filters.append(part.strip_edges())
	for required: String in REQUIRED_EXCLUDES:
		if not required in filters:
			findings.append("%s: exclude_filter must contain '%s'" % [who, required])
	var options: String = section + ".options"
	if not config.has_section(options):
		findings.append("%s: has no options section" % who)
		return findings
	for key: String in ["permissions/internet", "user_data_backup/allow"]:
		if not config.has_section_key(options, key) or config.get_value(options, key) != false:
			findings.append("%s: %s must be explicitly false" % [who, key])
	for key: String in config.get_section_keys(options):
		var value: Variant = config.get_value(options, key)
		if key.begins_with("permissions/") and key != "permissions/custom_permissions" and not (typeof(value) == TYPE_BOOL and value == false) and not key in ALLOWED_PERMISSIONS:
			findings.append("%s: forbidden permission %s is enabled" % [who, key])
		if key == "permissions/custom_permissions":
			for custom: String in _strings(value):
				if custom.strip_edges() != "" and custom.to_upper() != "VIBRATE" and custom.to_upper() != "ANDROID.PERMISSION.VIBRATE":
					findings.append("%s: custom permission '%s' is not allowed" % [who, custom])
		var lowered: String = key.to_lower()
		if (lowered.begins_with("keystore/") or lowered.contains("password")) and String(value) != "":
			findings.append("%s: option %s holds a credential or keystore path (use environment variables)" % [who, key])
	return findings


static func _strings(value: Variant) -> Array[String]:
	var out: Array[String] = []
	if value is PackedStringArray or value is Array:
		for entry: Variant in value:
			out.append(String(entry))
	elif value is String:
		for part: String in String(value).split(","):
			out.append(part)
	return out

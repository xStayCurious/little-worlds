class_name SvgRules
extends RefCounted
## SVG hygiene: no editor export metadata, scripts or machine paths in attribute values (public repository).
## `<metadata>` blocks and free text are allowed; only paths inside link-like attributes count as leaks.

const ROOTS: Array[String] = ["assets", "art-src"]
const FORBIDDEN: Array[String] = ["inkscape:export-filename", "sodipodi:docname", "<script"]
const PATH_ATTRIBUTES_PATTERN := "(?:xlink:href|href|sodipodi:absref|inkscape:export-filename)\\s*=\\s*(?:\"([^\"]*)\"|'([^']*)')"
const MACHINE_PATHS: Array[String] = ["/home/", "/Users/", "C:\\", "file://"]


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	var attributes: RegEx = RegEx.create_from_string(PATH_ATTRIBUTES_PATTERN)
	for top: String in ROOTS:
		for file: String in ValidatorFiles.list_files(root.path_join(top)):
			if file.get_extension().to_lower() != "svg":
				continue
			var relative: String = ValidatorFiles.rel(root, file)
			var text: String = ValidatorFiles.read_text(file)
			for needle: String in FORBIDDEN:
				if text.contains(needle):
					findings.append("%s: SVG contains '%s'" % [relative, needle])
			for match: RegExMatch in attributes.search_all(text):
				var value: String = match.get_string(1) + match.get_string(2)
				for machine: String in MACHINE_PATHS:
					if value.contains(machine):
						findings.append("%s: SVG attribute holds a machine path ('%s')" % [relative, machine])
	return findings

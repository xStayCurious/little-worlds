class_name SvgRules
extends RefCounted
## SVG hygiene: no editor metadata, machine paths or scripts in anything committed (public repository).

const ROOTS: Array[String] = ["assets", "art-src"]
const FORBIDDEN: Array[String] = [
	"inkscape:export-filename", "sodipodi:docname", "/home/", "/Users/", "C:\\", "<metadata", "<script",
]


static func check(root: String) -> Array[String]:
	var findings: Array[String] = []
	for top: String in ROOTS:
		for file: String in ValidatorFiles.list_files(root.path_join(top)):
			if file.get_extension().to_lower() != "svg":
				continue
			var text: String = ValidatorFiles.read_text(file)
			for needle: String in FORBIDDEN:
				if text.contains(needle):
					findings.append("%s: SVG contains '%s'" % [ValidatorFiles.rel(root, file), needle])
	return findings

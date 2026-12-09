extends SceneTree
## Asset and content validator (ARCHITECTURE 4.10, CONTRACTS C8/C9).
##   godot --headless --path . --script res://tools/validate_assets.gd [-- --root <dir>]
## Prints `path: message` per finding and the count; exit code is min(findings, 1).


func _initialize() -> void:
	var root: String = AssetValidator.root_from_args(OS.get_cmdline_user_args())
	var started: int = Time.get_ticks_msec()
	var findings: Array[String] = AssetValidator.run(root)
	for finding: String in findings:
		print(finding)
	print("%d finding(s) in %s (%d ms)" % [findings.size(), root, Time.get_ticks_msec() - started])
	quit(mini(findings.size(), 1))

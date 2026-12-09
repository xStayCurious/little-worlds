extends TestCase

const FIXTURES := "res://tests/fixtures/validator/"
const VALIDATOR_SCRIPT := "res://tools/validate_assets.gd"


func _run(case_name: String, stages: Array[StringName] = []) -> Array[String]:
	return AssetValidator.run(FIXTURES + case_name, stages)


func _expect(findings: Array[String], fragment: String) -> void:
	for finding: String in findings:
		if finding.contains(fragment):
			return
	failures.append("expected a finding containing '%s', got %s" % [fragment, findings])


func _expect_only(findings: Array[String], fragments: Array[String]) -> void:
	for fragment: String in fragments:
		_expect(findings, fragment)
	assert_eq(findings.size(), fragments.size(), "unexpected extra findings: %s" % [findings])


func test_clean_fixture_has_no_findings() -> void:
	assert_eq(_run("clean"), [] as Array[String], "clean fixture")


func test_clean_fixture_each_stage_is_clean() -> void:
	for stage: StringName in AssetValidator.STAGES:
		assert_eq(AssetValidator.run_stage(stage, FIXTURES + "clean"), [] as Array[String], str(stage))


func test_rule1_registry_errors_are_reported() -> void:
	_expect_only(_run("registry_error", [&"content"]), [
		"registry: room 'core:room' seed 'box' references unknown def 'core:ghost'",
	])


func test_rule1_engine_error_during_load_fails_end_to_end() -> void:
	# Provoking the engine error here would fail this test (runner rule 4), so a child Godot process does it.
	var output: Array = []
	var args: PackedStringArray = ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--script", VALIDATOR_SCRIPT, "--", "--root", FIXTURES + "bad_element"]
	var code: int = OS.execute(OS.get_executable_path(), args, output, true)
	var text: String = "\n".join(PackedStringArray(output))
	assert_eq(code, 1, "exit code of the validator on a broken set")
	assert_true(text.contains("content/core/sets/main.tres: Unable to convert array index 0"), "engine error reported as a finding: " + text)
	assert_true(text.contains("section 'resource' property 'items': text has 1 elements, loaded 0"), "count mismatch reported: " + text)


func test_rule1_count_mismatch_is_a_finding() -> void:
	var set := DefSet.new()
	var errors: Array[String] = LoadLogger.check_text("[resource]\nitems = Array[Resource]([null, null])\n", set, "res://x.tres")
	assert_eq(errors.size(), 1, "check_text sees 2 elements in the text and 0 loaded")


func test_rule2_unlisted_set_is_an_error() -> void:
	_expect_only(_run("unlisted_set", [&"content"]), ["content/core/sets/extra.tres: DefSet is not listed by content/core/pack.tres"])


func test_rule2_listed_set_must_exist() -> void:
	_expect_only(_run("missing_set", [&"content"]), ["content/core/pack.tres: references missing file 'content/core/sets/gone.tres'"])


func test_rule3_referenced_texture_must_exist() -> void:
	_expect(_run("missing_ref", [&"content"]), "content/core/sets/main.tres: references missing file 'assets/core/box.tres'")


func test_rule4_license_table_rules() -> void:
	var findings: Array[String] = _run("licenses_bad", [&"licenses"])
	_expect(findings, "assets/core/unlisted.png: no row in ASSET_LICENSES.md")
	_expect(findings, "row 'assets/core/proprietary.png'): license 'All-Rights-Reserved' is not one of")
	_expect(findings, "row 'assets/core/noauthor.png'): author is empty")
	_expect(findings, "row 'assets/core/dup.png'): duplicate row")
	_expect(findings, "row 'assets/core/gone.png'): row has no file")
	_expect(findings, "row 'assets/core/*.png'): path must not be a glob")
	_expect(findings, "row '/abs/assets/x.png'): path must be repo-relative under assets/")
	_expect(findings, "malformed row '| assets/core/short.png | CC0-1.0 | A |'")
	for finding: String in findings:
		assert_false(finding.contains("good.png"), "sidecars and the valid row are exempt: " + finding)


func test_rule4_table_header_is_checked() -> void:
	_expect(_run("licenses_header", [&"licenses"]), "table header must be")


func test_rule4_missing_table_file() -> void:
	_expect(_run("naming", [&"licenses"]), "ASSET_LICENSES.md: missing")


func test_rule5_texture_side_limit() -> void:
	_expect_only(_run("texture_size", [&"content"]), ["assets/core/box.tres: texture is 3000x100, no side may exceed 2048 px"])


func test_rule5_names_are_snake_case() -> void:
	_expect_only(_run("naming", [&"naming"]), [
		"assets/Bad_Dir: folder name must be lowercase snake_case",
		"assets/core/Bad-File.txt: file name must be lowercase snake_case",
	])


func test_rule5_pack_folder_matches_pack_id() -> void:
	_expect_only(_run("pack_folder", [&"content"]), ["content/wrong/pack.tres: pack id 'core' must match its folder name 'wrong'"])


func test_rule6_duplicate_ids_are_reported() -> void:
	_expect_only(_run("duplicate_id", [&"content"]), ["registry: pack 'core' sets[1]: duplicate id 'core:box'"])


func test_rule7_svg_hygiene() -> void:
	# Built at run time: committed SVGs with editor metadata would trip tools/audit_public.sh.
	var root: String = "user://validator_svg_case"
	var windows_path: String = "C:" + "\\" + "Users"
	_write(root + "/assets/core/dirty.svg", '<svg xmlns:inkscape="i" xmlns:sodipodi="s" inkscape:export-filename="/home/<user>/x.png" sodipodi:docname="x.svg"><metadata>m</metadata><script>1</script></svg>')
	_write(root + "/art-src/dirty.svg", "<svg><!-- /Users/<user>/y.svg %s --></svg>" % windows_path)
	_write(root + "/art-src/clean.svg", "<svg><rect/></svg>")
	var findings: Array[String] = AssetValidator.run_stage(&"svg", root)
	for needle: String in ["inkscape:export-filename", "sodipodi:docname", "/home/", "<metadata", "<script"]:
		_expect(findings, "assets/core/dirty.svg: SVG contains '%s'" % needle)
	_expect(findings, "art-src/dirty.svg: SVG contains '/Users/'")
	_expect(findings, "art-src/dirty.svg: SVG contains 'C:\\'")
	for finding: String in findings:
		assert_false(finding.contains("clean.svg"), "clean SVG: " + finding)
	assert_eq(_run("clean", [&"svg"]).size(), 0, "clean fixture SVG")
	for path: String in ["/assets/core/dirty.svg", "/art-src/dirty.svg", "/art-src/clean.svg"]:
		DirAccess.remove_absolute(root + path)


func _write(path: String, text: String) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var file: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func test_rule8_position_tracks_only_on_hip() -> void:
	_expect_only(_run("animation_bad", [&"animations"]), [
		"assets/core/animations/walk.tres: position track 2 on 'Rig/hip/torso:position'",
		"assets/core/animations/walk.tres: position track 3 on 'Rig/hip/head'",
	])
	assert_eq(_run("animation_good", [&"animations"]).size(), 0, "hip position and rotation tracks are fine")


func test_rule9_credits_out_of_date() -> void:
	_expect_only(_run("credits_stale", [&"credits"]), ["content/core/credits.tres: out of date, missing credit for 'assets/core/box.tres'"])
	_expect_only(_run("credits_noauthor", [&"credits"]), ["content/core/credits.tres: credit for 'assets/core/box.tres' lacks its author 'Test Author'"])
	assert_eq(_run("credits_absent", [&"credits"]).size(), 0, "no credits file = rule skipped")


func test_rule10_export_presets() -> void:
	var findings: Array[String] = _run("export_bad", [&"export"])
	for fragment: String in [
		"permissions/internet must be explicitly false",
		"user_data_backup/allow must be explicitly false",
		"forbidden permission permissions/access_network_state is enabled",
		"custom permission 'android.permission.ACCESS_WIFI_STATE' is not allowed",
		"option keystore/release holds a credential",
		"option custom/password holds a credential",
		"exclude_filter must contain 'tests/*'",
		"exclude_filter must contain 'tools/*'",
		"package is 'com.example.wrong'",
		"required preset 'Android Dev' is missing",
	]:
		_expect(findings, fragment)
	_expect(_run("export_missing", [&"export"]), "required preset 'Android Release' is missing")
	_expect(_run("export_missing", [&"export"]), "permissions/internet must be explicitly false")


func test_rule11_background_minimum_size() -> void:
	_expect_only(_run("small_background", [&"content"]), ["assets/core/room_bg.tres: background is 1800x1300, minimum is 1920x1440"])


func test_root_argument_parsing() -> void:
	assert_eq(AssetValidator.root_from_args(PackedStringArray()), "res://")
	assert_eq(AssetValidator.root_from_args(PackedStringArray(["--root", "tests/fixtures/validator/clean"])), "res://tests/fixtures/validator/clean")
	assert_eq(AssetValidator.root_from_args(PackedStringArray(["--root", "res://x/"])), "res://x")


func test_real_repository_is_clean() -> void:
	assert_eq(AssetValidator.run("res://"), [] as Array[String], "the shipped project must validate")

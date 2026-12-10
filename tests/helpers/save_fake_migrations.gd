class_name SaveFakeMigrations
extends SaveMigrations
## Test-only: a pretend schema 0 where entities live under "things" with "def_id" and "x"/"y".
## Never part of the shipped migration chain.


func _migrate_0_to_1(d: Dictionary) -> Dictionary:
	var rows: Array = []
	for thing: Variant in (d.get("things", []) as Array):
		var t: Dictionary = thing
		rows.append({
			"uid": t["id"], "def": t["def_id"], "room": t["room"], "pos": [t["x"], t["y"]],
			"z": t.get("z", 0), "props": t.get("props", {}),
		})
	d.erase("things")
	d["entities"] = rows
	d["seeded"] = d.get("seeded", [])
	return d

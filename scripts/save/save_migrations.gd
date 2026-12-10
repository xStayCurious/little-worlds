class_name SaveMigrations
extends RefCounted
## Sequential schema migrations (C4). A step from schema N is the method `_migrate_<N>_to_<N+1>(d)`
## which takes the raw save dictionary and returns the migrated one; the chain sets `schema` itself.
## Schema 1 is the first shipped format, so there are no real steps yet. A release that bumps SCHEMA
## adds the method here. Tests subclass this to exercise the chain with a fake 0 -> 1 step.


## Returns {"ok": bool, "data": Dictionary, "error": String}. `d` is never mutated.
func migrate(d: Dictionary, from_schema: int, target: int) -> Dictionary:
	var data: Dictionary = d.duplicate(true)
	var current: int = from_schema
	while current < target:
		var method: String = "_migrate_%d_to_%d" % [current, current + 1]
		if not has_method(method):
			return {"ok": false, "data": {}, "error": "no migration from schema %d" % current}
		var result: Variant = call(method, data)
		if not result is Dictionary:
			return {"ok": false, "data": {}, "error": "migration %s did not return a dictionary" % method}
		data = result
		current += 1
		data["schema"] = current
	return {"ok": true, "data": data, "error": ""}

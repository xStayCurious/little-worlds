class_name SaveFiles
extends RefCounted
## The write sequence, the load order and the quarantine rule of CONTRACTS C4 / D-007, over a SaveStore.

const PRIMARY: String = "world.json"
const BAK: String = "world.json.bak"
const TMP: String = "world.json.tmp"
const RESET: String = "world.reset.json"
const LOAD_ORDER: Array[String] = [PRIMARY, BAK, TMP]


class LoadOutcome:
	extends RefCounted
	## Null when nothing usable exists (first run, or everything was quarantined).
	var state: WorldState = null
	var source: String = ""
	var saved_at: int = 0
	var notes: Array[String] = []
	var quarantined: Array[String] = []
	## True when a bad file could not be moved aside: writing now could overwrite it.
	var write_blocked: bool = false


## tmp -> verify -> primary to .bak -> tmp to primary. Any failure leaves every existing file as it was
## (a verified tmp may remain; the loader treats it as the newest candidate).
static func write(store: SaveStore, text: String) -> Error:
	var err: Error = store.ensure_dir()
	if err != OK:
		return err
	err = store.write_text(TMP, text)
	if err != OK:
		return err
	var back: String = store.read_text(TMP)
	if back != text:
		return ERR_FILE_CORRUPT
	var parsed: Variant = SaveCodec.parse_text(back)
	if parsed == null or SaveCodec.decode(parsed as Dictionary) == null:
		return ERR_FILE_CORRUPT
	var rotated: bool = false
	if store.exists(PRIMARY):
		err = store.rename(PRIMARY, BAK)
		if err != OK:
			return err
		rotated = true
	err = store.rename(TMP, PRIMARY)
	if err != OK:
		if rotated:
			store.rename(BAK, PRIMARY)
		return err
	return OK


static func load_best(store: SaveStore, migrations: SaveMigrations, now_unix: int) -> LoadOutcome:
	var out := LoadOutcome.new()
	var best_name: String = ""
	var bad: Array[String] = []
	var newer: Array[String] = []
	for name: String in LOAD_ORDER:
		if not store.exists(name):
			continue
		var parsed: Variant = SaveCodec.parse_text(store.read_text(name))
		if parsed == null:
			bad.append(name)
			out.notes.append("%s is not a JSON object" % name)
			continue
		var decoded: SaveCodec.Decoded = SaveCodec.decode_full(parsed as Dictionary, migrations)
		if decoded.state == null:
			(newer if decoded.newer else bad).append(name)
			out.notes.append("%s unusable: %s" % [name, decoded.error])
		elif best_name == "" or decoded.saved_at > out.saved_at:
			best_name = name
			out.state = decoded.state
			out.saved_at = decoded.saved_at
			out.notes.append_array(decoded.notes)
	out.source = best_name
	var to_move: Array[String] = newer.duplicate()
	for name: String in bad:
		if best_name == "" or name != TMP:
			to_move.append(name)
	for name: String in to_move:
		var moved: String = quarantine(store, name, now_unix)
		if moved == "":
			out.write_blocked = true
			out.notes.append("could not move %s aside" % name)
		else:
			out.quarantined.append(moved)
	if best_name == TMP and not out.write_blocked:
		_promote_tmp(store, out)
	return out


## Completes a write that was interrupted after the tmp was verified.
static func _promote_tmp(store: SaveStore, out: LoadOutcome) -> void:
	if store.exists(PRIMARY) and store.rename(PRIMARY, BAK) != OK:
		out.notes.append("could not rotate the primary while recovering from the tmp")
		return
	if store.rename(TMP, PRIMARY) != OK:
		out.notes.append("could not promote the tmp to the primary")


## world.json -> world.json.corrupt-<unix>; never replaces an existing file. "" on failure.
static func quarantine(store: SaveStore, name: String, now_unix: int) -> String:
	var target: String = "%s.corrupt-%d" % [name, now_unix]
	var n: int = 1
	while store.exists(target):
		target = "%s.corrupt-%d-%d" % [name, now_unix, n]
		n += 1
	return target if store.rename(name, target) == OK else ""


## "Reset world": every save file is renamed to a world.reset.* sibling, replacing the previous reset
## generation, never deleted. The .bak and .tmp go too, or the next boot would resurrect the old world.
static func set_aside(store: SaveStore) -> Error:
	var first: Error = OK
	for name: String in LOAD_ORDER:
		if not store.exists(name):
			continue
		var target: String = RESET + name.trim_prefix(PRIMARY)
		var err: Error = store.rename(name, target)
		if err != OK and first == OK:
			first = err
	return first

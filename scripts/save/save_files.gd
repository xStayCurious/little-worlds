class_name SaveFiles
extends RefCounted
## The write sequence, the load order and the quarantine rule of CONTRACTS C4 / D-007, over a SaveStore.

const PRIMARY: String = "world.json"
const BAK: String = "world.json.bak"
const TMP: String = "world.json.tmp"
const RESET: String = "world.reset.json"
const PARKED_BAK: String = "world.json.bak.rotate"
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


static func write(store: SaveStore, text: String, migrations: SaveMigrations = null) -> Error:
	var err: Error = store.ensure_dir()
	if err != OK:
		return err
	if store.exists(TMP) or store.exists(PARKED_BAK):
		var recovery: LoadOutcome = load_best(store, migrations, int(Time.get_unix_time_from_system()))
		if recovery.write_blocked:
			return ERR_LOCKED
		if recovery.source == TMP and store.exists(TMP):
			return ERR_FILE_CANT_WRITE
	err = store.write_text(TMP, text)
	if err != OK:
		return err
	var back: String = store.read_text(TMP)
	if back != text:
		return ERR_FILE_CORRUPT
	var parsed: Variant = SaveCodec.parse_text(back)
	if parsed == null or SaveCodec.decode(parsed as Dictionary) == null:
		return ERR_FILE_CORRUPT
	return _install_tmp(store)


static func _install_tmp(store: SaveStore) -> Error:
	if not store.exists(PRIMARY):
		return store.rename(TMP, PRIMARY)
	if store.exists(BAK):
		var parked: Error = store.rename(BAK, PARKED_BAK)
		if parked != OK:
			return parked
	var err: Error = store.rename(PRIMARY, BAK)
	if err == OK:
		err = store.rename(TMP, PRIMARY)
	if err != OK and not store.exists(PRIMARY):
		if store.rename(BAK, PRIMARY) != OK:
			return err
	_recover_rotation(store)
	return err


static func _recover_rotation(store: SaveStore) -> Error:
	if not store.exists(PARKED_BAK):
		return OK
	if store.exists(BAK):
		if store.exists(PRIMARY):
			# A committed primary makes the parked generation obsolete.
			return ERR_LOCKED if store.exists(TMP) else store.remove(PARKED_BAK)
		var err: Error = store.rename(BAK, PRIMARY)
		if err != OK:
			return err
	return store.rename(PARKED_BAK, BAK)


static func load_best(store: SaveStore, migrations: SaveMigrations, now_unix: int) -> LoadOutcome:
	var out := LoadOutcome.new()
	if _recover_rotation(store) != OK:
		out.write_blocked = true
		out.notes.append("could not recover the previous backup rotation")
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
	if best_name == TMP and not out.write_blocked and _install_tmp(store) != OK:
		out.notes.append("could not promote the tmp to the primary")
	return out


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
	var first: Error = _recover_rotation(store)
	if first != OK:
		return first
	for name: String in LOAD_ORDER:
		if not store.exists(name):
			continue
		var target: String = RESET + name.trim_prefix(PRIMARY)
		var err: Error = store.rename(name, target)
		if err != OK and first == OK:
			first = err
	return first

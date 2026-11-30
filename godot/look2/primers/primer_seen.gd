class_name PrimerSeen
extends RefCounted
## Which concept cards this save has already shown. The cards open before a job the first time only; "How it works" replays them. The ids live in
## memory for the run and in user://primers_seen.json next to the engine's save (not written when the run does not save: CB_NOSAVE, a shot's
## throwaway job). A new game clears them. QA hook: CB_PRIMERS_SEEN=all makes every card count as seen (the flows that test something else).

const FILE := "user://primers_seen.json"
static var ids := {}
static var loaded := false

static func all_seen() -> bool: return OS.get_environment("CB_PRIMERS_SEEN") == "all"

static func _persist() -> bool: return not OS.has_environment("CB_NOSAVE") and OS.get_environment("CB_L2_TICKET") == ""

static func load_file() -> void:
	if loaded: return
	loaded = true
	if not _persist() or not FileAccess.file_exists(FILE): return
	var d = JSON.parse_string(FileAccess.get_file_as_string(FILE))
	if d is Array: for i in d: ids[str(i)] = true

static func reset() -> void:
	ids.clear(); loaded = true
	if _persist() and FileAccess.file_exists(FILE): DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))

static func is_seen(card_id: String) -> bool:
	load_file()
	return all_seen() or ids.has(card_id)

## true when at least one of the cards has not been shown on this save
static func any_new(cards: Array) -> bool:
	for cd in cards: if not is_seen(str((cd as Dictionary).get("id", ""))): return true
	return false

static func mark(cards: Array) -> void:
	load_file()
	for cd in cards: ids[str((cd as Dictionary).get("id", ""))] = true
	if _persist():
		var f := FileAccess.open(FILE, FileAccess.WRITE)
		if f: f.store_string(JSON.stringify(ids.keys())); f.close()

extends Node
## Offline-first save storage (spec section 22).
## Atomic writes via a temp file, one backup generation, corrupt-save recovery.

const SAVE_PATH := "user://thinkfit_save.json"
const BACKUP_PATH := "user://thinkfit_save.bak.json"
const TMP_PATH := "user://thinkfit_save.tmp.json"
const SAVE_VERSION := 1


func save_data(data: Dictionary) -> bool:
	var payload: Dictionary = data.duplicate(true)
	payload["save_version"] = SAVE_VERSION
	var text := JSON.stringify(payload)
	var file := FileAccess.open(TMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("SaveManager: cannot open temp save file")
		return false
	file.store_string(text)
	file.close()
	# Rotate previous save into the backup slot before replacing it.
	if FileAccess.file_exists(SAVE_PATH):
		var old := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if old != null:
			var backup := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if backup != null:
				backup.store_string(old.get_as_text())
				backup.close()
			old.close()
	var err := DirAccess.rename_absolute(TMP_PATH, SAVE_PATH)
	if err != OK:
		# rename_absolute can fail if the target exists on some platforms; fall back to copy.
		var src := FileAccess.open(TMP_PATH, FileAccess.READ)
		if src == null:
			return false
		var dst := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if dst == null:
			src.close()
			return false
		dst.store_string(src.get_as_text())
		dst.close()
		src.close()
		DirAccess.remove_absolute(TMP_PATH)
	return true


func load_data() -> Dictionary:
	var data := _try_load(SAVE_PATH)
	if not data.is_empty():
		return _migrate(data)
	data = _try_load(BACKUP_PATH)
	if not data.is_empty():
		return _migrate(data)
	return {}


func _try_load(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if parsed is Dictionary:
		return parsed
	push_warning("SaveManager: corrupt save at %s, ignoring" % path)
	return {}


func _migrate(data: Dictionary) -> Dictionary:
	# Version 1 is the first schema. Future migrations branch on save_version here.
	var version := int(data.get("save_version", 1))
	if version < 1:
		data["save_version"] = 1
	return data


func erase_all() -> void:
	for path in [SAVE_PATH, BACKUP_PATH, TMP_PATH]:
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)

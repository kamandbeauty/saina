extends RefCounted

# A pending file is never treated as committed progress.
static func valid(cfg: ConfigFile) -> bool:
	var level = cfg.get_value("game", "level", -1)
	var coins = cfg.get_value("game", "coins", -1)
	return level is int and level >= 0 and coins is int and coins >= 0

static func read(path: String) -> ConfigFile:
	for candidate in [path, path + ".bak"]:
		var cfg := ConfigFile.new()
		if cfg.load(candidate) == OK and valid(cfg):
			return cfg
	return ConfigFile.new()

static func write(path: String, cfg: ConfigFile) -> Error:
	var old := ConfigFile.new()
	var old_valid := old.load(path) == OK and valid(old)
	if old_valid and old.encode_to_text() == cfg.encode_to_text():
		return OK
	var pending := path + ".tmp"
	var result := cfg.save(pending)
	if result != OK:
		return result
	var check := ConfigFile.new()
	if check.load(pending) != OK or not valid(check) or check.encode_to_text() != cfg.encode_to_text():
		return ERR_FILE_CORRUPT
	# Keep the last readable committed save, never overwrite it with corrupt data.
	if old_valid:
		result = DirAccess.copy_absolute(ProjectSettings.globalize_path(path), ProjectSettings.globalize_path(path + ".bak"))
		if result != OK:
			return result
	return DirAccess.rename_absolute(ProjectSettings.globalize_path(pending), ProjectSettings.globalize_path(path))

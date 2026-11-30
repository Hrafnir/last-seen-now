extends RefCounted

const FILE := "user://last_seen_class_v1.cfg"
var token := ""
var origin := ""
var expires_at := 0

func active(base: String) -> bool:
	return not token.is_empty() and base == origin and expires_at > int(Time.get_unix_time_from_system()) + 3

func restore(base: String) -> void:
	var data := ConfigFile.new()
	if data.load(FILE) != OK: return
	origin = str(data.get_value("class","origin",""))
	token = str(data.get_value("class","token",""))
	expires_at = int(data.get_value("class","expires_at",0))
	if not active(base): clear()

func accept(base: String, result: Dictionary) -> bool:
	var expiration: Variant = result.get("expires_at",0)
	var expiry := int(expiration) if str(expiration).is_valid_float() else Time.get_unix_time_from_datetime_string(str(expiration))
	var value := str(result.get("token",""))
	if value.is_empty() or expiry <= int(Time.get_unix_time_from_system()) + 3: return false
	origin = base
	token = value
	expires_at = expiry
	var data := ConfigFile.new()
	data.set_value("class","origin",origin)
	data.set_value("class","token",token)
	data.set_value("class","expires_at",expires_at)
	data.save(FILE)
	return true

func clear() -> void:
	token = ""
	origin = ""
	expires_at = 0
	if FileAccess.file_exists(FILE):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))

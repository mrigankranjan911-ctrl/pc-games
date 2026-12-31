class_name Guard
## Notices when the game stopped by itself, and picks the safer way of drawing after that.
## A small file says what the game was doing. It's deleted on the way out, so if it's still there, the last game never got that far.

const MARK := "user://running.txt"
const AUTO := "user://autosave.sav"
static var on := false              ## not in tests or the editor
static var fell := ""               ## what the last game was doing when it stopped, or nothing
static var bad := 0                 ## times the good renderer has gone down
static var saved_at := 0


static func begin() -> void:
	on = DisplayServer.get_name() != "headless" and (not OS.has_feature("editor") or OS.get_environment("TALWAR_GUARD") != "")
	if not on:
		return
	if FileAccess.file_exists(MARK):
		var l := FileAccess.get_file_as_string(MARK).split("|")
		fell = l[1] if l.size() > 1 else "playing"
		var c := ConfigFile.new()
		c.load("user://crashes.cfg")
		bad = c.get_value("rich", "times", 0) + (1 if l[0] == "rich" else 0)
		c.set_value("rich", "times", bad)
		c.set_value("last", "doing", fell)
		c.save("user://crashes.cfg")
	else:
		var c := ConfigFile.new()
		if c.load("user://crashes.cfg") == OK:
			bad = c.get_value("rich", "times", 0)
	doing("starting")


static func doing(what: String) -> void:
	if not on:
		return
	var f := FileAccess.open(MARK, FileAccess.WRITE)
	if f:
		f.store_string("%s|%s|%s" % ["rich" if Look.rich() else "plain", what, RenderingServer.get_video_adapter_name()])
	print("[%s] %s" % [Time.get_time_string_from_system(), what])


static func done() -> void:
	if on:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MARK))
		on = false


## The good renderer needs a real graphics card, and one that hasn't fallen over with it.
static func wants_rich(quality: int) -> bool:
	if quality == 2:
		return true
	return quality == 1 and bad == 0 and RenderingServer.get_video_adapter_type() == RenderingDevice.DEVICE_TYPE_DISCRETE_GPU


static func forgive() -> void:
	bad = 0
	if FileAccess.file_exists("user://crashes.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://crashes.cfg"))


static func save(w: World) -> void:
	if not on:
		return
	if w.save(AUTO + ".new"):
		DirAccess.rename_absolute(ProjectSettings.globalize_path(AUTO + ".new"), ProjectSettings.globalize_path(AUTO))
		saved_at = Time.get_ticks_msec()


## The newer of your own save and the game's.
static func newest(mine: String) -> String:
	var a := FileAccess.file_exists(AUTO)
	if not a:
		return mine
	if not FileAccess.file_exists(mine):
		return AUTO
	return AUTO if FileAccess.get_modified_time(AUTO) >= FileAccess.get_modified_time(mine) else mine

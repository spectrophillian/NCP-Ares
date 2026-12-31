class_name BugReport
## In-game bug reports (F8). Each report is a folder with report.md (your note plus a snapshot of the game
## state and the log tail) and shot.png (the frame when F8 was pressed); bugs/INDEX.md lists them all.
## Reports go to res://bugs when running from the project (so they sit next to the code), user://bugs in
## an exported build.

static func dir() -> String:
	if OS.has_feature("mobile"):   # where the phone's own file app can see them, if it lets us
		var d := OS.get_system_dir(OS.SYSTEM_DIR_DOCUMENTS).path_join("NineCloudPeak")
		if DirAccess.make_dir_recursive_absolute(d) == OK: return d
	return "user://bugs" if OS.has_feature("template") else "res://bugs"

## Grab the frame before any report UI is drawn over it.
static func grab() -> Image:
	return Main.I.get_viewport().get_texture().get_image() if Main.I else null

static func save(note: String, shot: Image, category: String) -> String:
	var t := Time.get_datetime_dict_from_system()
	var id := "%04d%02d%02d-%02d%02d%02d" % [t.year, t.month, t.day, t.hour, t.minute, t.second]
	var path := dir().path_join(id)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(path))
	if shot: shot.save_png(path.path_join("shot.png"))
	var md := "# Bug %s\n\n- **Category:** %s\n- **Reported:** %s\n- **Status:** open\n\n## What happened\n%s\n\n## Game state\n%s\n## Log tail\n```\n%s\n```\n" % [
		id, category, Time.get_datetime_string_from_system(false, true), note.strip_edges() if note.strip_edges() != "" else "(no description)", _state(), _log_tail(60)]
	var f := FileAccess.open(path.path_join("report.md"), FileAccess.WRITE); f.store_string(md); f.close()
	var index := dir().path_join("INDEX.md")
	var lines := FileAccess.get_file_as_string(index) if FileAccess.file_exists(index) else "# Bug reports\n\nStatus is `open` until fixed. One folder per report.\n\n"
	if not lines.ends_with("\n"): lines += "\n"
	var first := note.strip_edges().split("\n")[0].left(100) if note.strip_edges() != "" else "(no description)"
	lines += "- [ ] `%s` [%s] %s\n" % [id, category, first]
	f = FileAccess.open(index, FileAccess.WRITE); f.store_string(lines); f.close()
	print("bug report saved: ", path)   # (not the full path: reports are passed on, and it holds the name of whoever sent them)
	return id

static func _v(v: Vector3) -> String:
	return "(%.1f, %.1f, %.1f)" % [v.x, v.y, v.z]

static func _state() -> String:
	var m := Main.I
	if m == null or m.player == null: return "(game not running)\n"
	var p := m.player
	var s := ""
	var before: Dictionary = m.hud._bug
	s += "- mode `%s`, screen `%s`, paused: %s (when F8 was pressed)\n" % [before.get("mode", m.mode), before.get("screen", m.hud.screen), str(m.hud.bug_was_paused)]
	s += "- player at %s, yaw %.2f, state `%s`, hp %d/%d, qi %d/%d, on floor %s, velocity %s\n" % [
		_v(p.global_position), p.yaw, p.state, p.hp, p.max_hp(), p.qi, p.max_qi(), str(p.is_on_floor()), _v(p.velocity)]
	s += "- terrain height here %.2f, swimming %s, riding %s\n" % [Terrain.h(p.global_position.x, p.global_position.z), str(p.get("swimming")), str(p.get("ride"))]
	s += "- camera at %s looking %s\n" % [_v(m.cam.cam.global_position), _v(-m.cam.cam.global_basis.z)]
	s += "- character \"%s\" (save %s)\n" % [G.char_name, G.slot]
	s += "- qi lvl %d (%s %s), cult %s/%s, essence %s; body lvl %d (%s), %s/%s; fatigue %d\n" % [G.lvl, G.qname(), G.stage_name(), G.fmt(G.cult), G.fmt(G.need()), G.fmt(G.ess), G.blvl, G.body_name(), G.fmt(G.bpts), G.fmt(G.bneed()), int(G.fatigue)]
	s += "- path `%s`/`%s`, rep %s, core %d, blood %d, method %s tier %d, dark `%s` %d\n" % [G.path, G.sub, G.fmt(G.rep), G.core, G.blood, G.method, G.method_tier(), G.dark, G.dark_n]
	s += "- stones %s, merit %d, kills %d\n" % [G.fmt(G.stones), G.merit, G.kills]
	s += "- mission `%s` %d, met elder %s, won %s, play time %ds\n" % [G.mission, G.mission_n, str(G.met_elder), str(G.won), int(G.time)]
	if m.world and m.world.atmo: s += "- storm %.2f\n" % m.world.atmo.storm
	if p.interact_target: s += "- interact target: %s\n" % p.interact_target.title
	var foes := []
	for e in m.director.foes:
		if is_instance_valid(e) and not e.dead: foes.append(e)
	foes.sort_custom(func(a, b): return a.global_position.distance_to(p.global_position) < b.global_position.distance_to(p.global_position))
	s += "- foes alive: %d; nearest:\n" % foes.size()
	for e in foes.slice(0, 6):
		s += "  - %s lv%d at %s, %.1f m, hp %d/%d, awake %s, state `%s`\n" % [e.type, e.lv, _v(e.global_position), e.global_position.distance_to(p.global_position), e.hp, e.max_hp, str(e.awake), e.s]
	s += "- fps %d, gpu %.1f ms, window %s, %s\n" % [Engine.get_frames_per_second(), m.world.atmo.gpu_ms() if m.world and m.world.atmo else 0.0, str(DisplayServer.window_get_size()), RenderingServer.get_video_adapter_name()]
	return s

static func _log_tail(n: int) -> String:
	var path: String = ProjectSettings.get_setting("debug/file_logging/log_path", "user://logs/godot.log")
	if not FileAccess.file_exists(path): return "(no log file)"
	var lines := FileAccess.get_file_as_string(path).split("\n")
	return "\n".join(lines.slice(maxi(0, lines.size() - n)))

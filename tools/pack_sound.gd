extends SceneTree
# godot --headless --path . -s tools/pack_sound.gd -- /куда/sound.pck
func _initialize():
	var p := PCKPacker.new(); p.pck_start(OS.get_cmdline_user_args()[0]); var n := 0
	for d in ["music","sfx","vo"]:
		for f in DirAccess.get_files_at("res://audio/"+d):
			if not f.ends_with(".ogg.import"): continue
			var c := ConfigFile.new(); c.load("res://audio/%s/%s" % [d,f]); var t: String = c.get_value("remap","path"); p.add_file("res://audio/%s/%s" % [d,f],"res://audio/%s/%s" % [d,f]); p.add_file(t,t); n += 1
	p.flush(); print("звуков ",n); quit()

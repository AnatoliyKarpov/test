extends SceneTree
# godot --headless --path . -s tools/pack_sound.gd -- /куда/sound.pck
func _initialize():
	var p := PCKPacker.new(); p.pck_start(OS.get_cmdline_user_args()[0]); var n := 0
	for d in ["music","sfx","vo"]:
		for f in DirAccess.get_files_at("res://audio/"+d):
			if not f.ends_with(".ogg.import"): continue
			var c := ConfigFile.new(); c.load("res://audio/%s/%s" % [d,f]); var t: String = c.get_value("remap","path"); p.add_file("res://audio/%s/%s" % [d,f],"res://audio/%s/%s" % [d,f]); p.add_file(t,t); n += 1
	for m in ["player", "b_duck", "b_eagle", "b_grouse", "b_gull", "b_owl", "b_part", "b_ptar", "b_raven", "bear", "boar", "fox", "hare", "wolf", "wolf2","boss2","boss5","boss6","brute","brute2"]:
		var f: String = "models/%s.glb.import" % m; var c := ConfigFile.new(); c.load("res://"+f); var t: String = c.get_value("remap","path"); p.add_file("res://"+f,"res://"+f); p.add_file(t,t) # тяжёлые модели едут здесь же: архив игры должен влезть на GitHub
	p.flush(); print("звуков ",n); quit()

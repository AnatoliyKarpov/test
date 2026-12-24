extends SceneTree
# godot --headless --path . -s tools/pack_sound.gd -- /куда/sound.pck
func _initialize():
	var p := PCKPacker.new(); p.pck_start(OS.get_cmdline_user_args()[0]); var n := 0
	var H := "heroes" in OS.get_cmdline_user_args()[0]
	for d in (["music","sfx","vo"] if not H else []):
		for f in DirAccess.get_files_at("res://audio/"+d):
			if not f.ends_with(".ogg.import"): continue
			var c := ConfigFile.new(); c.load("res://audio/%s/%s" % [d,f]); var t: String = c.get_value("remap","path"); p.add_file("res://audio/%s/%s" % [d,f],"res://audio/%s/%s" % [d,f]); p.add_file(t,t); n += 1
	for m in ["hero_m","hero_f"] if H else ["b_duck", "b_eagle", "b_grouse", "b_gull", "b_owl", "b_part", "b_ptar", "b_raven", "bear", "boar", "fox", "hare", "wolf", "wolf2","boss2","boss5","boss6","brute","brute2","q_house","q_house_roof","q_burnt","q_tower","q_mill","q_chapel","q_barn","q_aqua","q_stilt","q_lab","q_lab_roof","q_dome","q_tomb","boss1","boss3"]:
		var f: String = "models/%s.glb.import" % m; var c := ConfigFile.new(); c.load("res://"+f); var t: String = c.get_value("remap","path"); p.add_file("res://"+f,"res://"+f); p.add_file(t,t) # тяжёлые модели едут здесь же: архив игры должен влезть на GitHub
	if H:
		var X := ["hero_hair.webp"]; for sx in ["m","f"]: for q in "anre": X.append("hero_%s_%s.webp" % [sx,q])
		for c in "hbl": for k in range(1,6): X.append("%s_%d.glb" % [c,k])
		for m in X:
			var f: String = "models/%s.import" % m; var c := ConfigFile.new(); c.load("res://"+f)
			for key in c.get_section_keys("remap"): if key.begins_with("path"): var t: String = c.get_value("remap",key); p.add_file(t,t)
			p.add_file("res://"+f,"res://"+f)
	p.flush(); print("звуков ",n); quit()

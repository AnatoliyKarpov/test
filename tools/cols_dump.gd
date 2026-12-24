extends SceneTree
func _initialize():
	await process_frame
	var T := {}; for s in JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).st: T[s[0]] = 1
	for k in OS.get_cmdline_user_args(): T[k] = 1
	var L = load("res://scripts/lib.gd"); DirAccess.make_dir_recursive_absolute("/tmp/cols")
	for t in T:
		if t.begins_with("i_") or t in ["altar","npc"] or not ResourceLoader.exists("res://models/"+t+".glb"): continue
		var f := FileAccess.open("/tmp/cols/"+t,FileAccess.WRITE); f.store_buffer(L.mesh(t).get_faces().to_byte_array())
	quit()

extends SceneTree
func _initialize():
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd"):
			var s=load("res://scripts/"+f)
			if s==null or not s.can_instantiate(): print("FAIL ",f)
	print(load("res://tools/test.gd"))
	quit()

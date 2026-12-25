class_name MobMo
# Живые движения тварей: записи актёров, пересаженные на их скелеты (tools: hero/mobret.py). Ложатся поверх старых с тем же именем
static var H := {}; static var B := PackedByteArray()
static func add(mdl: Node3D, nm: String) -> void:
	if H.is_empty(): H = JSON.parse_string(FileAccess.get_file_as_string("res://data/mobmo.json")); B = FileAccess.get_file_as_bytes("res://data/mobmo.bin")
	if not H.has(nm): return
	var ap: AnimationPlayer = mdl.get_meta("ap"); var lib: AnimationLibrary = ap.get_animation_library(""); if lib.has_meta("mo"): return
	lib.set_meta("mo",1); var idle: Animation = ap.get_animation("idle"); var base := String(idle.track_get_path(0)).get_slice(":",0); var sk: Skeleton3D = mdl.find_children("*","Skeleton3D",true,false)[0]; var bs: Array = H[nm].bones; var nb := bs.size(); var W := nb*4+3
	for cn in H[nm].clips:
		var c: Array = H[nm].clips[cn]; var n := int(c[1]); var D := B.slice(int(c[0]),int(c[0])+n*W*4).to_float32_array(); var a := Animation.new(); a.length = c[2]; a.loop_mode = Animation.LOOP_LINEAR if int(c[3]) else Animation.LOOP_NONE
		for i in nb:
			var bn: String = bs[i]; if sk.find_bone(bn) < 0: bn = bn.replace(".","_")
			if sk.find_bone(bn) < 0: continue
			var t := a.add_track(Animation.TYPE_ROTATION_3D); a.track_set_path(t,NodePath(base+":"+bn)); var o := i*4
			for k in n: var q := k*W+o; a.rotation_track_insert_key(t,k*c[2]/(n-1),Quaternion(D[q],D[q+1],D[q+2],D[q+3]).normalized())
			if bs[i] == "hips":
				var p := a.add_track(Animation.TYPE_POSITION_3D); a.track_set_path(p,NodePath(base+":"+bn))
				for k in n: var q := k*W+nb*4; a.position_track_insert_key(p,k*c[2]/(n-1),Vector3(D[q],D[q+1],D[q+2]))
		if lib.has_animation(cn): lib.remove_animation(cn)
		lib.add_animation(cn,a)

class_name Inert extends SkeletonModifier3D
# Новое движение начинается сразу, а разница со старой позой плавно гаснет: суставы идут кратчайшим путём и не проворачиваются
var ids := PackedInt32Array(); var sd := []; var shown := []; var off := []; var hips := -1; var ps := Vector3.ZERO; var po := Vector3.ZERO
var t := 9.0; var T := .15; var req := 0.0; var ready_ := false
func build(s: Skeleton3D) -> void:
	for i in s.get_bone_count():
		var n := s.get_bone_name(i)
		if n == "aimh" or n.left(2) in ["sk","cp","hb"] or n.left(1) == "f" and n.substr(1,1).is_valid_int(): continue
		ids.append(i); shown.append(Quaternion.IDENTITY); off.append(Quaternion.IDENTITY)
		if n == "hips": hips = i
		sd.append(0 if not (n.begins_with("armU") or n.begins_with("armL") or n.begins_with("hand") or n.begins_with("twist")) else (1 if n.ends_with("R") else 2))
func jolt(sec: float) -> void: req = maxf(req,sec)
func _process_modification() -> void:
	var s := get_skeleton(); var d := minf(get_process_delta_time(),.05); t += d
	if req > 0 and ready_:
		for k in ids.size():
			var q: Quaternion = (shown[k]*s.get_bone_pose_rotation(ids[k]).inverse()).normalized(); off[k] = -q if q.w < 0 else q
		if hips >= 0: po = ps-s.get_bone_pose_position(hips)
		var a := [0.0,0.0,0.0]; for k in ids.size(): a[sd[k]] += off[k].get_angle()
		T = clampf(maxf(req,maxf(a[1],a[2])/deg_to_rad(1900)),.08,.24); t = d # чем дальше рукам идти, тем дольше путь: без рывка
	req = 0.0; var u := t/T; var g := u < 1.0; var w := 0.0
	if g: var v := 1.0-u; w = v*v*v*(1.0+3.0*u+6.0*u*u)
	for k in ids.size():
		var i := ids[k]; var r := s.get_bone_pose_rotation(i)
		if g and off[k].w < .99999: r = (Quaternion.IDENTITY.slerp(off[k],w)*r).normalized(); s.set_bone_pose_rotation(i,r)
		shown[k] = r
	if hips >= 0:
		var p := s.get_bone_pose_position(hips)
		if g: p += po*w; s.set_bone_pose_position(hips,p)
		ps = p
	ready_ = true

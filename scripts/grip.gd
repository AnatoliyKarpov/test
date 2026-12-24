class_name Grip
extends SkeletonModifier3D
# пальцы плотно держат рукоять, что бы ни играло
var on := {"R":false,"L":false}; var w := {"R":0.0,"L":0.0}; var B := {"R":[],"L":[]}
const C := {"1":1.05,"2":1.45,"3":1.05}
func build(s: Skeleton3D) -> void:
	for a in ["L","R"]:
		var hb := s.find_bone("hand."+a); if hb < 0: hb = s.find_bone("hand_"+a)
		for f in ["1","2","3","4","5"]:
			for k in ["1","2","3"]:
				var i := s.find_bone("f%s%s.%s" % [f,k,a]); if i < 0: i = s.find_bone("f%s%s_%s" % [f,k,a])
				if i < 0: continue
				# ось сгиба: поперёк ладони, в системе самой кости
				var g := s.get_bone_global_rest(i).basis; var x := 1.0 if a == "L" else -1.0; var ax := (g.inverse()*Vector3(0,0,1)).normalized()
				var an: float = C[k]*x*-1.0
				if f == "1": ax = (g.inverse()*Vector3(.25*x,-.55,-.8*0+.2)).normalized(); an = [.0,.35,.45,.55][int(k)]*x
				B[a].append([i,Quaternion(ax,1.0*0+an) if absf(an) > .001 else Quaternion.IDENTITY])
func _process_modification() -> void:
	var s := get_skeleton(); var d := get_process_delta_time()
	for a in B:
		w[a] = move_toward(w[a],1.0 if on[a] else 0.0,maxf(d,.02)*7)
		if w[a] < .01: continue
		for q in B[a]: s.set_bone_pose_rotation(q[0],s.get_bone_pose_rotation(q[0]).slerp(s.get_bone_rest(q[0]).basis.get_rotation_quaternion()*q[1],w[a]))

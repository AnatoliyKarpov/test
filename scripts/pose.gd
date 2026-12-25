class_name Pose extends SkeletonModifier3D
# Поверх готовых движений: корпус держит направление удара или прицела, пока ноги идут,
# а руки несут оружие и щит так, как задумано для этого оружия. На ходу рука ходит в такт шагу: три позы (сзади, посередине, впереди)
static var C := {}
var ax: Animx
var cls := {"R":"","L":""}      # поза руки сейчас
var want := {"R":0.0,"L":0.0}   # какой вес нужен
var w := {"R":0.0,"L":0.0}
var cur := {"R":{},"L":{}}      # сглаженная поза
var stp := 0.0                  # мах: 1 левая нога впереди, -1 правая
var kick := 0.0                 # отдача от принятого удара
var B := {}; var sets := {}; var inert: Inert
const TORSO := {"spine":.30,"spine2":.62,"chest":1.0}
const ARM := ["armS","armU","armL","twist","hand"]
func bn(s: Skeleton3D, n: String) -> int: var i := s.find_bone(n); return i if i >= 0 else s.find_bone(n.replace(".","_"))
func build(s: Skeleton3D, a: Animx, nm: String) -> void:
	ax = a
	if C.is_empty(): C = JSON.parse_string(FileAccess.get_file_as_string("res://data/carry.json"))
	for n in ["hips","aimh","spine","spine2","chest"]: B[n] = bn(s,n)
	for sd in ["R","L"]:
		for n in ARM: B[n+sd] = bn(s,n+"."+sd)
		for n in ["legU","legL"]: B[n+sd] = bn(s,n+"."+sd)
	var q: Dictionary = C.get(nm,C.hero_m)
	for c in q: for sd in q[c]:
		var L: Array = q[c][sd] if q[c][sd] is Array else [q[c][sd]]; var P := []
		for e in L:
			var o := {}
			for b in e: var v: Array = e[b]; o[String(b).get_slice(".",0)] = Quaternion(v[0],v[1],v[2],v[3]).normalized()
			P.append(o)
		sets[c+sd] = P
func hold(sd: String, c: String, k: float) -> void:
	if not sets.has(c+sd): k = 0.0; c = cls[sd]
	if absf(k-want[sd]) > .3 or c != cls[sd] and maxf(k,want[sd]) > .02: # новая поза руки начинается сразу, разницу гасит Inert
		if inert: inert.jolt(.20)
		w[sd] = k; if sets.has(c+sd): cur[sd] = _at(c,sd).duplicate()
	if not sets.has(c+sd): want[sd] = 0.0; return
	if cls[sd] != c:
		if w[sd] < .02: cur[sd] = _at(c,sd).duplicate()
		cls[sd] = c
	want[sd] = k
func _at(c: String, sd: String) -> Dictionary: # поза в этой точке шага
	var P: Array = sets[c+sd]
	if P.size() < 3: return P[0]
	var x := clampf((stp if sd == "R" else -stp)/(.75 if c.ends_with("W") else 1.1),-1.0,1.0); var o := {}; var e: Dictionary = P[2] if x > 0 else P[0]
	for b in P[1]: o[b] = (P[1][b] as Quaternion).slerp(e[b],absf(x))
	return o
func _process_modification() -> void:
	var s := get_skeleton(); var d := minf(get_process_delta_time(),.1)
	# корпус: таз ведут ноги, а грудь смотрит туда же, куда в самом движении
	if B.aimh >= 0:
		var D := (s.get_bone_pose_rotation(B.aimh)*s.get_bone_pose_rotation(B.hips).inverse()).normalized()
		if D.w < 0: D = -D
		if D.get_angle() > .012:
			var hq := s.get_bone_global_pose(B.hips).basis.get_rotation_quaternion(); var L := {}
			for n in ["spine","spine2","chest"]: L[n] = s.get_bone_pose_rotation(B[n])
			var g := hq; var pg := hq
			for n in ["spine","spine2","chest"]:
				g = g*L[n]; var t := (Quaternion.IDENTITY.slerp(D,TORSO[n])*g).normalized(); s.set_bone_pose_rotation(B[n],(pg.inverse()*t).normalized()); pg = t
	if kick > .01: # удар пришёлся в блок: корпус и руки подаются назад и возвращаются
		kick = maxf(0.0,kick-d*3.4); var u := 1.0-kick; var a := sin(minf(1.0,u*3.2)*PI*.5)*kick*deg_to_rad(15.0)
		for n in ["spine2","chest"]: var i: int = B[n]; var pq := s.get_bone_global_pose(s.get_bone_parent(i)).basis.get_rotation_quaternion(); s.set_bone_pose_rotation(i,((pq.inverse()*Quaternion(Vector3.RIGHT,-a*.6)*pq)*s.get_bone_pose_rotation(i)).normalized())
	if B.legUL >= 0:
		var f := (s.get_bone_global_pose(B.legLL).origin-s.get_bone_global_pose(B.legUL).origin).normalized().z-(s.get_bone_global_pose(B.legLR).origin-s.get_bone_global_pose(B.legUR).origin).normalized().z
		stp = lerpf(stp,f,1.0-exp(-d*26.0))
	for sd in ["R","L"]:
		w[sd] = move_toward(w[sd],want[sd],d*6.5)
		if w[sd] < .01 or cls[sd] == "": continue
		var S := _at(cls[sd],sd); var cu: Dictionary = cur[sd]; var ke := 1.0-exp(-d*(11.0 if sets[cls[sd]+sd].size() < 3 else 30.0))
		for b in S: cu[b] = (cu[b] as Quaternion).slerp(S[b],ke)
		var ch := s.get_bone_global_pose(B.chest); var cd := (ch.basis*s.get_bone_global_rest(B.chest).basis.inverse()).get_rotation_quaternion()
		var M := cd
		if cls[sd].begins_with("sh"): # щит смотрит на врага, а не туда, куда развернулась грудь
			var fv := cd*Vector3.BACK; var y := atan2(fv.x,fv.z); M = Quaternion(Vector3.UP,-y*.70)*cd
		elif cls[sd].ends_with("R") or cls[sd].ends_with("W"): # на бегу грудь наклонена, а оружие остаётся ровным
			var f2 := cd*Vector3.BACK; M = Quaternion((cd*Vector3.RIGHT).normalized(),-asin(clampf(-f2.y,-.9,.9))*.65)*cd
		elif sets[cls[sd]+sd].size() < 3: M = cd*Quaternion(Vector3.RIGHT,-clampf(stp if sd == "R" else -stp,-1.0,1.0)*deg_to_rad(4.0 if cls[sd].ends_with("G") else 0.0))
		var k: float = smoothstep(0,1,w[sd]); var G := {}
		for n in ARM:
			var i: int = B[n+sd]; if i < 0: continue
			var pi_ := s.get_bone_parent(i); var pb: Quaternion = G[pi_] if G.has(pi_) else s.get_bone_global_pose(pi_).basis.get_rotation_quaternion()
			var tg: Quaternion = (M*(cu[n] as Quaternion)*s.get_bone_global_rest(i).basis.get_rotation_quaternion()).normalized(); var lo := (pb.inverse()*tg).normalized(); var r := s.get_bone_pose_rotation(i).slerp(lo,k); s.set_bone_pose_rotation(i,r); G[i] = (pb*r).normalized()

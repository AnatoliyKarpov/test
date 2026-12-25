class_name Pelt
# Шерсть слоями поверх модели: чем дальше зверь, тем меньше слоёв
const SH := [26, 14, 7, 0]
const COAT := {
	"wolf": {},
	"wolf_c": {"recol":.62,"c0":"2c251d","c1":"8c7657","c2":"e2d6bd","lum":1.10},
	"wolf_b": {"recol":.92,"c0":"08080a","c1":"26262b","c2":"74726f","lum":.92,"ecol":"ffc040"},
	"wolf2": {"recol":.92,"c0":"3c4148","c1":"a4abb2","c2":"f4f6f8","lum":1.12,"lenk":1.25,"ecol":"7fd0ff"},
	"e_mother": {"recol":.92,"c0":"22262c","c1":"8d959e","c2":"f4f6f8","lum":1.05,"lenk":1.3,"ecol":"7fd0ff"},
	"e_wolf": {"recol":.8,"c0":"08080a","c1":"3a3836","c2":"9a948a","lum":.92,"lenk":1.2}}
var o: Node3D; var body: MeshInstance3D; var base: ShaderMaterial; var L: Array = []; var lod := -1; var last := {}
var sk: Skeleton3D; var bi: Array = []; var pp := []; var pv := []; var sx := []; var sv := []; var pt := -1.0
func _init(node: Node3D, mi: MeshInstance3D, coat: String, tex: String) -> void:
	o = node; body = mi; var sh: Shader = load("res://shaders/pelt.gdshader"); var T = load(tex)
	for i in SH[0]+1:
		var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("ta",T); m.set_shader_parameter("h",float(i)/SH[0]); L.append(m)
	sk = mi.get_node_or_null(mi.skeleton) as Skeleton3D
	if sk: for b in (["tail4","body","chest","head"] if sk.find_bone("tail4") >= 0 else ["tail3","body","chest","head"]): bi.append(maxi(0,sk.find_bone(b) if sk.find_bone(b) >= 0 else sk.find_bone("spine")))
	for i in 4: pp.append(Vector3.ZERO); pv.append(Vector3.ZERO); sx.append(Vector3.ZERO); sv.append(Vector3.ZERO)
	base = L[0]; mi.extra_cull_margin = .3; set_coat(coat); set_lod(0)
func all(k: String, v) -> void:
	if last.get(k) == v: return
	last[k] = v; for m in L: m.set_shader_parameter(k,v)
func set_coat(c: String) -> void:
	var d: Dictionary = COAT.get(c,{}); for k in d: all(k, Color(d[k]) if d[k] is String else d[k])
func set_lod(k: int) -> void:
	if k == lod: return
	lod = k; var n: int = SH[k]; var p: ShaderMaterial = base; body.set_surface_override_material(0,base)
	for i in n:
		var j := int(round(float(i+1)/n*SH[0])); p.next_pass = L[j]; p = L[j]
	p.next_pass = null
func upd(cam: Vector3, dt: float) -> void:
	var d := o.global_position.distance_to(cam); set_lod(0 if d < 9 else 1 if d < 22 else 2 if d < 48 else 3)
	if lod > 1 or sk == null or dt <= 0: return
	# физика: у хвоста, крупа, груди и головы своя пружина, шерсть отстаёт от рывков и поворотов
	var B := sk.global_transform.basis.orthonormalized().inverse(); var out := []; dt = minf(dt,.05)
	for i in 4:
		var w: Vector3 = sk.global_transform*sk.get_bone_global_pose(bi[i]).origin
		if pt < 0 or w.distance_to(pp[i]) > 2.5: pp[i] = w; pv[i] = Vector3.ZERO
		var v: Vector3 = (w-pp[i])/dt; var ac: Vector3 = ((v-pv[i])/dt).limit_length(60.0); pp[i] = w; pv[i] = v
		var tg: Vector3 = (-v*.085-ac*.010).limit_length(.95); var n := 3
		for q in n: sv[i] += ((tg-sx[i])*170.0-sv[i]*11.0)*dt/n; sx[i] += sv[i]*dt/n
		sx[i] = sx[i].limit_length(1.1); out.append(B*sx[i])
	pt = 1.0; for m in L: m.set_shader_parameter("sway",out)

class_name Lib
# загрузка моделей и материалов
static var _m := {}
static var _s := {}
static var _i := {}
static var glow: StandardMaterial3D
static var mats := {}
static func gmat() -> StandardMaterial3D:
	if glow == null:
		glow = StandardMaterial3D.new(); glow.vertex_color_use_as_albedo = true; glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; glow.albedo_color = Color(1.9,1.9,1.9)
	return glow
static func pmat(k := "") -> ShaderMaterial:
	if not mats.has(k):
		var m := ShaderMaterial.new(); m.shader = load("res://shaders/prop.gdshader")
		if k == "tree": m.set_shader_parameter("sway", 1.0); m.set_shader_parameter("backlight_amt", .35)
		if k == "small": m.set_shader_parameter("sway", 5.0); m.set_shader_parameter("backlight_amt", .3)
		if k == "low": m.set_shader_parameter("fade", false)
		if k == "ghost": m.set_shader_parameter("fade", false); m.set_shader_parameter("tint", Color(.5,1.2,.6))
		if k == "bad": m.set_shader_parameter("fade", false); m.set_shader_parameter("tint", Color(1.5,.35,.3))
		mats[k] = m
	return mats[k]
static func kind(n: String) -> String:
	if n.begins_with("tree"): return "tree"
	if n.begins_with("bush") or n in ["fern","reed","herb"]: return "small"
	if n.begins_with("p_") or n in ["b_floor","b_rug","mushroom","mushroom_blue"]: return "low"
	return ""
static func mesh(n: String, k := "*") -> Mesh:
	var key := n + k
	if _m.has(key): return _m[key]
	if not ResourceLoader.exists("res://models/" + n + ".glb"): push_error("нет модели " + n); return BoxMesh.new()
	var sc: Node = load("res://models/" + n + ".glb").instantiate()
	var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	var me: Mesh = mi.mesh.duplicate()
	for i in me.get_surface_count():
		me.surface_set_material(i, gmat() if mi.mesh.surface_get_material(i).resource_name == "glow" else pmat(kind(n) if k == "*" else k))
	sc.free(); _m[key] = me; return me
static func inst(n: String, k := "*") -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh(n, k); return m
static func actor(n: String) -> Node3D:
	if not _s.has(n): _s[n] = load("res://models/" + n + ".glb")
	var o: Node3D = _s[n].instantiate(); var vm := ShaderMaterial.new(); vm.shader = load("res://shaders/vc.gdshader")
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, gmat() if mi.mesh.surface_get_material(i).resource_name == "glow" else vm)
	o.set_meta("mat", vm)
	var ap: AnimationPlayer = o.find_child("AnimationPlayer", true, false); o.set_meta("ap", ap)
	for a in ["idle","walk","run","sneak","sit","graze"]:
		if ap.has_animation(a): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return o
static func icon(id: String) -> Texture2D:
	var m: String = DB.I[id].m if DB.I.has(id) else (DB.B[id].m if DB.B.has(id) else id)
	if not _i.has(m): var p := "res://icons/" + m + ".png"; _i[m] = load(p) if ResourceLoader.exists(p) else null
	return _i[m]

class_name Lib
# загрузка моделей и материалов
static var _m := {}
static var _s := {}
static var _i := {}
static var glow: StandardMaterial3D
static var mats := {}
static var _tex := {}
static func arr(pre: String, n: int, suf: String) -> Texture2DArray:
	var im: Array[Image] = []
	for i in n:
		var m := Image.new(); m.load_webp_from_buffer(FileAccess.get_file_as_bytes("res://tex/%s%02d_%s.dat" % [pre,i,suf])); m.convert(Image.FORMAT_RGBA8 if suf == "a" else Image.FORMAT_RGB8); m.generate_mipmaps(); im.append(m)
	var t := Texture2DArray.new(); t.create_from_images(im); return t
static func textures() -> void:
	if _tex.size(): return
	for q in [["mtA","m",20,"a"],["mtN","m",20,"n"],["grA","g",10,"a"],["grN","g",10,"n"]]: _tex[q[0]] = arr(q[1],q[2],q[3]); RenderingServer.global_shader_parameter_set(q[0],_tex[q[0]])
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
static func furm() -> ShaderMaterial: # мех на снятой броне
	if not mats.has("fur"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/hair.gdshader"); m.set_shader_parameter("ta", load("res://models/hero_hair.webp")); mats["fur"] = m
	return mats["fur"]
static func kind(n: String) -> String:
	if n.begins_with("tree"): return "tree"
	if n.begins_with("bush") or n in ["fern","reed","herb","kelp","wheat","heather"]: return "small"
	if n.begins_with("p_") or n.begins_with("sc_") or n in ["pier","kelp","glowshroom","crystal_small","b_floor","b_rug","mushroom","mushroom_blue"]: return "low"
	return ""
static func mesh(n: String, k := "*") -> Mesh:
	var key := n + k
	if _m.has(key): return _m[key]
	if not ResourceLoader.exists("res://models/" + n + ".glb"): push_error("нет модели " + n); return BoxMesh.new()
	var sc: Node = load("res://models/" + n + ".glb").instantiate()
	var mi: MeshInstance3D = sc.find_children("*", "MeshInstance3D", true, false)[0]
	var me: Mesh = mi.mesh.duplicate()
	for i in me.get_surface_count():
		me.surface_set_material(i, gmat() if mi.mesh.surface_get_material(i).resource_name == "glow" else furm() if mi.mesh.surface_get_material(i).resource_name == "hair" else pmat(kind(n) if k == "*" else k))
	sc.free(); _m[key] = me; return me
static var _bows := {}
static func bow(n: String) -> Array: # лук без тетивы и точки, к которым она привязана: тетиву в руках рисует герой
	if _bows.has(n): return _bows[n]
	var src := mesh(n,"low"); var out := ArrayMesh.new(); var hy := src.get_aabb().size.y; var up := Vector3.ZERO; var dn := Vector3.ZERO; var nu := 0; var nd := 0
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i); var V: PackedVector3Array = a[Mesh.ARRAY_VERTEX]; var I: PackedInt32Array = a[Mesh.ARRAY_INDEX]; var J := PackedInt32Array()
		for k in range(0,I.size(),3):
			var y0 := minf(V[I[k]].y,minf(V[I[k+1]].y,V[I[k+2]].y)); var y1 := maxf(V[I[k]].y,maxf(V[I[k+1]].y,V[I[k+2]].y))
			if y1-y0 < hy*.7: J.append_array([I[k],I[k+1],I[k+2]]); continue
			for q in 3: var v := V[I[k+q]]; if v.y > 0: up += v; nu += 1
			for q in 3: var v := V[I[k+q]]; if v.y < 0: dn += v; nd += 1
		if J.is_empty(): continue
		a[Mesh.ARRAY_INDEX] = J; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a); out.surface_set_material(out.get_surface_count()-1,src.surface_get_material(i))
	_bows[n] = [out if nu > 0 else src,up/maxi(1,nu),dn/maxi(1,nd),nu > 0]; return _bows[n]
static func inst(n: String, k := "*") -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = mesh(n, k)
	if n == "fx_fire": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF # пламя теней не даёт
	return m
static func actor(n: String) -> Node3D:
	if not _s.has(n): _s[n] = load("res://models/" + n + ".glb")
	var o: Node3D = _s[n].instantiate(); var vm := ShaderMaterial.new(); var hero := n.begins_with("hero_"); var sk := ResourceLoader.exists("res://models/" + n + "_a.webp") and not hero; var fm: ShaderMaterial = null; var hm: ShaderMaterial = null; var em: ShaderMaterial = null
	if hero:
		fm = ShaderMaterial.new(); fm.shader = load("res://shaders/skin.gdshader"); for q in ["a","n","r"]: fm.set_shader_parameter("t"+q, load("res://models/" + n + "_" + q + ".webp"))
		o.set_meta("skin", fm); hm = ShaderMaterial.new(); hm.shader = load("res://shaders/hair.gdshader"); hm.set_shader_parameter("ta", load("res://models/hero_hair.webp")); em = ShaderMaterial.new(); em.shader = load("res://shaders/eye.gdshader"); em.set_shader_parameter("ta", load("res://models/" + n + "_e.webp")); o.set_meta("hairm", hm)
	vm.shader = load("res://shaders/vct.gdshader" if sk else "res://shaders/vc.gdshader")
	if sk: vm.set_shader_parameter("ta", load("res://models/" + n + "_a.webp")); vm.set_shader_parameter("tn", load("res://models/" + n + "_n.webp")); vm.set_shader_parameter("tr", load("res://models/" + n + "_r.webp"))
	for mi in o.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var mn: String = mi.mesh.surface_get_material(i).resource_name; mi.set_surface_override_material(i, gmat() if mn == "glow" else fm if fm and mn == "skin" else hm if hm and mn == "hair" else em if em and mn == "eye" else vm)
	o.set_meta("mat", vm)
	var ap: AnimationPlayer = o.find_child("AnimationPlayer", true, false); o.set_meta("ap", ap)
	for a in ["idle","walk","trot","run","sneak","sit","graze","sleep","fly","glide"]:
		if ap.has_animation(a): ap.get_animation(a).loop_mode = Animation.LOOP_LINEAR
	return o
static func icon(id: String) -> Texture2D:
	var m: String = DB.I[id].m if DB.I.has(id) else (DB.B[id].m if DB.B.has(id) else id)
	if not _i.has(m): var p := "res://icons/" + m + ".png"; _i[m] = load(p) if ResourceLoader.exists(p) else null
	return _i[m]

static func wings(o: Node, open: bool) -> void: # птица: сложенное крыло на земле, раскрытое в воздухе
	if not o.has_meta("wg"): o.set_meta("wg",[o.find_child("fold",true,false),o.find_child("spread",true,false)])
	var w: Array = o.get_meta("wg"); if w[0] and w[1]: w[0].visible = not open; w[1].visible = open
static func death_of(o: Node, k: int) -> String: # поз смерти несколько, у каждого зверя своя
	var ap: AnimationPlayer = o.get_meta("ap"); var a: String = ["death","death2","death3"][posmod(k*7+k/3,3)]; return a if ap.has_animation(a) else "death"

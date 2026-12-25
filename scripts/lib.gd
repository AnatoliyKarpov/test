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
	for q in [["bkA","bark_a"],["bkN","bark_n"],["lfA","leaf_a"],["lfN","leaf_n"],["gsA","tuft_a"]]: _tex[q[0]] = load("res://tex/"+q[1]+".webp"); RenderingServer.global_shader_parameter_set(q[0],_tex[q[0]])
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
static func flatm() -> StandardMaterial3D: # пасть, зубы, глаза: влажный блеск, цвет из вершин
	if not mats.has("flat"): var m := StandardMaterial3D.new(); m.vertex_color_use_as_albedo = true; m.roughness = .28; m.metallic_specular = .55; m.cull_mode = BaseMaterial3D.CULL_DISABLED; mats["flat"] = m
	return mats["flat"]
static func flamem() -> ShaderMaterial: # языки огня
	if not mats.has("flame"): var m := ShaderMaterial.new(); m.shader = load("res://shaders/flame.gdshader"); m.render_priority = 2; mats["flame"] = m
	return mats["flame"]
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
		me.surface_set_material(i, gmat() if mi.mesh.surface_get_material(i).resource_name == "glow" else furm() if mi.mesh.surface_get_material(i).resource_name == "hair" else flamem() if mi.mesh.surface_get_material(i).resource_name == "flame" else pmat(kind(n) if k == "*" else k))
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
	if n == "fx_fire": m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.extra_cull_margin = 1.2 # пламя теней не даёт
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
			var mn: String = mi.mesh.surface_get_material(i).resource_name; mi.set_surface_override_material(i, gmat() if mn == "glow" else fm if fm and mn == "skin" else hm if hm and mn == "hair" else em if em and mn == "eye" else flatm() if mn == "flat" else vm)
			if mn == "pelt": var pl := Pelt.new(o,mi,n,"res://models/"+n+"_a.webp"); o.set_meta("pelt",pl)
	o.set_meta("mat", o.get_meta("pelt").base if o.has_meta("pelt") else vm)
	var ap: AnimationPlayer = o.find_child("AnimationPlayer", true, false); o.set_meta("ap", ap)
	for a in ["idle","walk","trot","run","lope","stalk","snarl","lie","sneak","sit","graze","sleep","fly","glide"]:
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

static func soft(sz := 64, puff := false) -> Texture2D: # мягкое пятно; puff: клуб дыма с рваным краем
	var k := "soft%d%s" % [sz,puff]
	if not _i.has(k):
		var im := Image.create(sz,sz,false,Image.FORMAT_RGBA8); var fn := FastNoiseLite.new(); fn.seed = 4; fn.frequency = 5.5/sz; fn.fractal_octaves = 3
		for y in sz: for x in sz: var d := Vector2(x+.5-sz*.5,y+.5-sz*.5).length()/(sz*.5); var a := clampf(1.0-d,0,1); a = a*a*(3-2*a); if puff: a *= clampf(.55+fn.get_noise_2d(x,y)*1.5,0,1.2); im.set_pixel(x,y,Color(1,1,1,clampf(a,0,1)))
		im.generate_mipmaps(); _i[k] = ImageTexture.create_from_image(im)
	return _i[k]
static func sparks(n: Node3D, smoke := true) -> void: # искры летят и гаснут, над ними редкий дым
	var g := GPUParticles3D.new(); g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.amount = 22; g.lifetime = 2.4; g.randomness = .6; g.position.y = .35; g.visibility_aabb = AABB(Vector3(-2,-.5,-2),Vector3(4,5,4)); g.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	if not mats.has("spk"):
		var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 20; m.initial_velocity_min = .7; m.initial_velocity_max = 2.0; m.gravity = Vector3(.25,.55,.1); m.scale_min = .5; m.scale_max = 1.3; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .22; m.turbulence_enabled = true; m.turbulence_noise_strength = 1.6; m.turbulence_noise_scale = 3.2; m.turbulence_influence_min = .05; m.turbulence_influence_max = .16
		var c := Gradient.new(); c.set_color(0,Color(1,.85,.5,1)); c.add_point(.45,Color(1,.45,.1,1)); c.set_color(2,Color(.7,.08,0,0)); var ct := GradientTexture1D.new(); ct.gradient = c; m.color_ramp = ct; mats["spk"] = m
		var q := QuadMesh.new(); q.size = Vector2(.009,.024); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; sm.vertex_color_use_as_albedo = true; sm.albedo_texture = soft(32); sm.albedo_color = Color(4.5,4.5,4.5,1); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; sm.cull_mode = BaseMaterial3D.CULL_DISABLED; q.material = sm; mats["spkq"] = q
	g.process_material = mats["spk"]; g.draw_pass_1 = mats["spkq"]; n.add_child(g)
	if not smoke: return
	var s := GPUParticles3D.new(); s.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; s.amount = 12; s.lifetime = 4.6; s.randomness = .4; s.position.y = .95; s.visibility_aabb = AABB(Vector3(-3,-.5,-3),Vector3(6,8,6))
	if not mats.has("smk"):
		var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 7; m.initial_velocity_min = .7; m.initial_velocity_max = 1.05; m.gravity = Vector3(.16,.05,.06); m.angle_min = -180; m.angle_max = 180; m.angular_velocity_min = -18; m.angular_velocity_max = 18; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .12
		var cv := Curve.new(); cv.add_point(Vector2(0,.28)); cv.add_point(Vector2(1,1)); var sc := CurveTexture.new(); sc.curve = cv; m.scale_curve = sc
		var c := Gradient.new(); c.set_color(0,Color(.42,.38,.35,0)); c.add_point(.18,Color(.44,.41,.38,.15)); c.add_point(.55,Color(.47,.45,.44,.075)); c.set_color(3,Color(.5,.5,.5,0)); var ct := GradientTexture1D.new(); ct.gradient = c; m.color_ramp = ct; mats["smk"] = m
		var q := QuadMesh.new(); q.size = Vector2(1.7,1.7); var sm := StandardMaterial3D.new(); sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX; sm.vertex_color_use_as_albedo = true; sm.albedo_texture = soft(64,true); sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; sm.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; sm.roughness = 1; sm.metallic_specular = 0; q.material = sm; mats["smkq"] = q
	s.process_material = mats["smk"]; s.draw_pass_1 = mats["smkq"]; n.add_child(s)

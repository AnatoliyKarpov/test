class_name MenuScene extends Node3D
# Живая сцена главного меню: сумерки на берегу, костёр, герой у огня, прибой и стая вдалеке
var w: World; var cam: Camera3D; var hero: Player; var t := 0.0; var P := Vector3(-100,0,846); var fire: Node3D; var env: Environment
var view := "main"; var cp := Vector3.ZERO; var cl := Vector3.ZERO; var fov := 34.0; var hr := 0.0; var wolves := []; var first := true; var mp := Vector2.ZERO; var hold := 0.0; var spin := 0.0
const PROPS := [["r_tent",-3.9,1.9,-.5,1.0],["b_woodpile",-2.7,-.2,1.2,.8],["tree_pine",-4.5,6.4,.4,.95],["tree_birch",-2.75,7.0,2.2,.72],["tree_spruce",-6.4,7.2,1.4,.95],["tree_pine_v2",8.3,6.2,.9,1.0],["tree_spruce_v2",7.0,7.4,2.0,.8]]
func setup() -> void:
	w = World.new(); add_child(w); w.setup_visual()
	if OS.has_environment("MX"): P.x = float(OS.get_environment("MX")); P.z = float(OS.get_environment("MZ"))
	P.y = w.h(P.x,P.z); w.water.scale = Vector3(6,1,6)
	for i in w.near_props(P+Vector3(1,0,-1),11.0): w.skip[i] = 1 # поляна у огня и вид на море чистые
	for i in w.near_props(P+Vector3(2,0,11),12.0): w.skip[i] = 1
	cam = Camera3D.new(); cam.fov = fov; cam.far = 700; add_child(cam); cam.make_current()
	var moon := DirectionalLight3D.new(); moon.rotation_degrees = Vector3(-30,-142,0); moon.light_color = Color("8fb0ff"); moon.light_energy = .55; moon.shadow_enabled = true; moon.directional_shadow_max_distance = 60; add_child(moon)
	var dusk := DirectionalLight3D.new(); dusk.rotation_degrees = Vector3(-7,28,0); dusk.light_color = Color("ff9a68"); dusk.light_energy = .50; add_child(dusk)
	var we := WorldEnvironment.new(); env = Environment.new(); var sm := ProceduralSkyMaterial.new(); sm.sky_top_color = Color("0c1530"); sm.sky_horizon_color = Color("c9785a"); sm.sky_curve = .11; sm.ground_horizon_color = Color("7b5a52"); sm.ground_bottom_color = Color("10141c"); sm.sun_angle_max = 8; var sk := Sky.new(); sk.sky_material = sm
	env.sky = sk; env.background_mode = Environment.BG_SKY; env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("5b6fa6"); env.ambient_light_energy = .42; env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_white = 5.0; env.glow_enabled = true; env.glow_intensity = .55; env.glow_bloom = .06; env.fog_enabled = true; env.fog_light_color = Color("6d5a66"); env.fog_density = .006; env.fog_sky_affect = .25; env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.08; we.environment = env; add_child(we)
	_stars(); _fire()
	for q in PROPS: if ResourceLoader.exists("res://models/"+q[0]+".glb"): var n: Node3D = Lib.inst(q[0]); n.position = Vector3(P.x+q[1],w.h(P.x+q[1],P.z+q[2]),P.z+q[2]); n.rotation.y = q[3]; n.scale = Vector3.ONE*q[4]; add_child(n)
	new_hero()
	for i in 3: var o := Lib.actor("wolf"); o.get_meta("pelt").set_coat(["wolf_b","wolf","wolf_c"][i]); add_child(o); wolves.append(o); o.set_meta("s",float(i)*1.9)
	for D in w.turf.lay: if D.nm in ["sc_dry","sc_heath"]: D.on = false
	snap()
func _stars() -> void:
	var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; var q := QuadMesh.new(); q.size = Vector2(.9,.9); mm.mesh = q; mm.instance_count = 420; var r := RandomNumberGenerator.new(); r.seed = 7
	for i in 420:
		var a := r.randf()*TAU; var e := asin(r.randf_range(.10,.98)); var d := Vector3(cos(a)*cos(e),sin(e),sin(a)*cos(e))*420.0; var s := pow(r.randf(),3.0)*1.5+.35; mm.set_instance_transform(i,Transform3D(Basis.looking_at(d.normalized(),Vector3.UP if absf(d.normalized().y) < .98 else Vector3.RIGHT).scaled(Vector3.ONE*s),d)); mm.set_instance_color(i,Color(1,.95,.88).lerp(Color(.75,.85,1),r.randf())*Color(1,1,1,r.randf_range(.35,1.0)*smoothstep(.08,.5,sin(e))))
	var mi := MultiMeshInstance3D.new(); mi.multimesh = mm; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.vertex_color_use_as_albedo = true; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; m.disable_fog = true; m.cull_mode = BaseMaterial3D.CULL_DISABLED
	var g := GradientTexture2D.new(); var gr := Gradient.new(); gr.set_color(0,Color.WHITE); gr.set_color(1,Color(1,1,1,0)); g.gradient = gr; g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5,.5); g.fill_to = Vector2(.5,0); g.width = 32; g.height = 32; m.albedo_texture = g; mi.material_override = m; mi.position = P; mi.name = "stars"; add_child(mi)
func _fire() -> void:
	fire = Lib.inst("b_campfire"); fire.position = P; add_child(fire); var f := Lib.inst("fx_fire"); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; f.set_script(load("res://scripts/flick.gd")); fire.add_child(f)
	var l := OmniLight3D.new(); l.light_color = Color("ff9440"); l.light_energy = 5.0; l.omni_range = 13; l.omni_attenuation = 1.2; l.position.y = 1.0; l.shadow_enabled = true; l.set_script(load("res://scripts/flick.gd")); fire.add_child(l)
	Lib.sparks(fire)
	var a := AudioStreamPlayer.new(); a.stream = Snd.st("sfx/fire",true); a.bus = "Amb"; a.volume_db = -11; add_child(a); if a.stream: a.play()
func new_hero() -> void:
	if not Snd.ok and not ResourceLoader.exists("res://models/hero_m.glb"): return
	var old := hero; var h := Player.new(); add_child(h); h.setup(null,-1,{"name":"","col":Net.pcol,"trait":Net.trait_,"sex":Net.sex}); h.set_process(false); h.label.visible = false; h.set_eq(["","","","","",""]); h.position = P+Vector3(-1.25,0,-.15); h.position.y = w.h(h.position.x,h.position.z); h.mdl.rotation.y = hr; h.ax.tick(0.0,0.0); hero = h
	if is_instance_valid(old): old.queue_free()
func shot(v: String) -> Array: # откуда смотрит камера на каждой странице: место, цель, угол
	var h := P+Vector3(-1.25,0,-.15)
	match v:
		"hero": return [h+Vector3(.95,1.30,-4.4),h+Vector3(.95,.98,0),30.0]
		"far": return [P+Vector3(3.2,2.5,-9.5),P+Vector3(1.2,1.5,2),40.0]
	return [P+Vector3(1.9,1.45,-6.6),P+Vector3(1.55,1.12,1.0),36.0]
func snap() -> void: var s := shot(view); cp = s[0]; cl = s[1]; fov = s[2]
func _process(d: float) -> void:
	t += d; var s := shot(view); var k := 1.0-exp(-2.6*d); cp = cp.lerp(s[0],k); cl = cl.lerp(s[1],k); fov = lerpf(fov,s[2],k)
	var vp := get_viewport(); var m := (vp.get_mouse_position()/vp.get_visible_rect().size-Vector2(.5,.5)).clamp(Vector2(-.5,-.5),Vector2(.5,.5)); mp = mp.lerp(m,1.0-exp(-3.0*d))
	var sw := Vector3(sin(t*.17)*.10+mp.x*.30,sin(t*.23)*.05+mp.y*.12,0); cam.position = cp+sw; cam.position.y = maxf(cam.position.y,w.h(cam.position.x,cam.position.z)+.5); cam.look_at(cl+Vector3(-mp.x*.12,-mp.y*.06,0)); cam.fov = fov
	RenderingServer.global_shader_parameter_set("ppos",P+Vector3(0,0,-2)); w.update_view(P); get_node("stars").position = cam.position
	if is_instance_valid(hero):
		hold = maxf(0,hold-d); if view != "hero" and hold <= 0: hr = lerp_angle(hr,PI*.64,1.0-exp(-3*d))
		elif hold <= 0: spin *= exp(-4*d); hr += spin*d
		hero.ax.go("idle" if view == "hero" else "sit"); hero.mdl.rotation.y = hr; hero.ax.tick(d,0.0)
	for o in wolves: # стая бредёт по гребню берега
		var q: float = o.get_meta("s"); var x := 30.0-fposmod(t*1.15-q*1.4,70.0); var z := _edge(P.x+x)-q*.45; var p := Vector3(P.x+x,0,z); p.y = w.h(p.x,p.z); o.visible = p.y > .05 and absf(x) < 34; o.position = p; o.rotation.y = -PI/2; var ap: AnimationPlayer = o.get_meta("ap"); if ap.current_animation != "walk": ap.play("walk"); ap.seek(q,true)
		o.get_meta("pelt").upd(cam.global_position,d)
	Snd.ambient({"amb_lap":.55,"amb_night":.35,"amb_sea":.16},d)
func _edge(x: float) -> float: # кромка берега напротив
	for i in 40: var z := P.z+7.0+i*.5; if w.h(x,z) < .55: return z-.5
	return P.z+14.0
func drag(x: float) -> void: hr += x*.012; spin = x*.35; hold = .05

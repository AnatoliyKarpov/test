class_name Env extends Node3D
# солнце, туман, осадки, живность, звуковая среда, экранные эффекты
var game
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var we: WorldEnvironment
var E: Environment
var post: ColorRect
var P := {}
var birds := []
var wet := 0.0
var wind := .4
var cloud := .3
var fogv := .1
var hush := 0.0
var flash := 0.0
var bt := 0.0
var mt := 0.0
var bio_col := Color("a8bac4")
static var vol_fog := true

func _ready() -> void:
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 85; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_blend_splits = true; sun.shadow_blur = 1.2; sun.light_angular_distance = .6; add_child(sun)
	moon = DirectionalLight3D.new(); moon.light_color = Color("7f9fe0"); moon.rotation_degrees = Vector3(-55,-35,0); moon.shadow_enabled = false; add_child(moon)
	we = WorldEnvironment.new(); E = Environment.new(); we.environment = E; add_child(we); E.background_mode = Environment.BG_COLOR; E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; E.tonemap_mode = Environment.TONE_MAPPER_FILMIC; E.tonemap_white = 1.6; E.tonemap_exposure = .92
	E.glow_enabled = true; E.glow_intensity = .7; E.glow_bloom = .06; E.glow_hdr_threshold = 1.1; E.ssao_enabled = true; E.ssao_radius = 1.4; E.ssao_intensity = 2.2; E.fog_enabled = true; E.fog_mode = Environment.FOG_MODE_EXPONENTIAL; E.fog_light_energy = 1.0; E.fog_sky_affect = 0
	E.volumetric_fog_enabled = vol_fog; E.volumetric_fog_density = .008; E.volumetric_fog_length = 70; E.volumetric_fog_albedo = Color(.85,.9,1); E.volumetric_fog_ambient_inject = .3
	E.adjustment_enabled = true; E.adjustment_contrast = 1.06; E.adjustment_saturation = 1.14
	var cl := CanvasLayer.new(); cl.layer = 0; add_child(cl); post = ColorRect.new(); post.set_anchors_preset(Control.PRESET_FULL_RECT); post.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/post.gdshader"); post.material = m; cl.add_child(post)
	_part("rain", 1500, .5, Vector3(24,.5,22), Vector3(-1.5,-24,0), Vector3(.012,.55,.012), Color(.75,.85,.95,.4), 10)
	_part("snow", 900, 6.0, Vector3(26,1,24), Vector3(-1.2,-2.3,.4), Vector3(.032,.032,.032), Color(1,1,1,.9), 9)
	_part("ash", 260, 8.0, Vector3(26,4,24), Vector3(.5,-.5,.2), Vector3(.035,.014,.035), Color(.55,.5,.5,.8), 6)
	_part("spark", 60, 6.0, Vector3(22,2,20), Vector3(.2,.7,0), Vector3(.05,.05,.05), Color(.4,2.2,1.9), 1, true)
	_part("fly", 70, 5.0, Vector3(20,1,18), Vector3(.1,.12,.1), Vector3(.06,.06,.06), Color(1.8,2.4,.7), 1.2, true)
	_part("pollen", 90, 9.0, Vector3(22,3,20), Vector3(.5,-.05,.2), Vector3(.035,.035,.035), Color(1,1,.85,.7), 3)
	_part("leaf", 26, 7.0, Vector3(22,2,20), Vector3(1.4,-1.0,.5), Vector3(.16,.02,.11), Color(.75,.6,.2), 7)
	var g := GPUParticles3D.new(); g.amount = 26; g.lifetime = 14; g.preprocess = 10; g.visibility_aabb = AABB(Vector3(-50,-10,-50),Vector3(100,30,100)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(32,.3,28); pm.direction = Vector3.RIGHT; pm.spread = 20; pm.initial_velocity_min = .3; pm.initial_velocity_max = 1.0; pm.gravity = Vector3.ZERO; pm.scale_min = 9; pm.scale_max = 17
	var gr := Gradient.new(); gr.offsets = [0,.3,.7,1]; gr.colors = [Color(1,1,1,0),Color(1,1,1,.13),Color(1,1,1,.13),Color(1,1,1,0)]; var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm; var q := QuadMesh.new(); q.material = Fx.puff(); g.draw_pass_1 = q; g.local_coords = false; add_child(g); P["mist"] = g
	for i in 7: var b := Lib.inst("bird"); b.scale = Vector3.ONE*.8; b.visible = false; add_child(b); birds.append({"n":b,"c":Vector3.ZERO,"a":randf()*TAU,"r":randf_range(6,15),"s":randf_range(.35,.6)})
func _part(n: String, am: int, life: float, ext: Vector3, v: Vector3, sz: Vector3, c: Color, y: float, glow := false) -> void:
	var g := GPUParticles3D.new(); g.amount = am; g.lifetime = life; g.preprocess = life*.6; g.visibility_aabb = AABB(Vector3(-50,-30,-50),Vector3(100,60,100)); g.local_coords = false; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = ext; m.direction = v.normalized(); m.spread = 4 if n == "rain" else 30; m.initial_velocity_min = v.length()*.85; m.initial_velocity_max = v.length()*1.15; m.gravity = Vector3.ZERO; m.color = c; m.scale_min = .6; m.scale_max = 1.3
	if n != "rain": m.turbulence_enabled = true; m.turbulence_noise_strength = .7; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .04; m.turbulence_influence_max = .12
	if n in ["fly","spark","pollen"]: var gr := Gradient.new(); gr.offsets = [0,.2,.5,.8,1]; gr.colors = [Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,.3 if n == "fly" else 1.0),Color(1,1,1,1),Color(1,1,1,0)]; var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt
	g.process_material = m; var b := BoxMesh.new(); b.size = sz; var k := StandardMaterial3D.new(); k.vertex_color_use_as_albedo = true; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if glow or n == "rain": k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	b.material = k; g.draw_pass_1 = b; g.emitting = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.set_meta("y", y); add_child(g); P[n] = g
const SUNC := [[0.0,"ff8a4a",0.0],[.21,"ff7a3a",0.0],[.27,"ffa566",1.0],[.36,"ffe9c8",1.45],[.5,"fff5e4",1.6],[.66,"ffe6bd",1.45],[.75,"ff9a52",1.2],[.80,"ff5a2a",0.0],[1.0,"ff8a4a",0.0]]
func tick(d: float, snap := false) -> void:
	var g = game; if g == null or g.me == null: return
	var p: Vector3 = g.me.position; var f: float = fposmod(g.S.t/1200.0,1.0); var n: float = g.night(); var bio: int = g.world.biome(p.x,p.z); var w: String = g.weather; var k := 1.0 if snap else minf(1, d*.5)
	var c := Color.WHITE; var e := 0.0
	for i in SUNC.size()-1: if f >= SUNC[i][0] and f <= SUNC[i+1][0]: var u: float = (f-SUNC[i][0])/(SUNC[i+1][0]-SUNC[i][0]); c = Color(SUNC[i][1]).lerp(Color(SUNC[i+1][1]),u); e = lerpf(SUNC[i][2],SUNC[i+1][2],u); break
	var wt := 1.0 if w in ["rain","storm"] and bio != 5 and bio != 6 else 0.0; wet = lerpf(wet, wt, k*.25 if not snap else 1.0); cloud = lerpf(cloud, {"clear":.25,"cloud":.8,"fog":.9}.get(w,1.0), k); wind = lerpf(wind, {"clear":.3,"cloud":.5,"fog":.12,"rain":.65,"storm":1.25}[w]*(1.35 if bio == 5 else 1.0), k); hush = move_toward(hush, 1.0 if g.hush_on and not g.safe(p) else (.45 if g.hush_on else 0.0), d*.35)
	wind *= 1-hush*.03
	var u2 := clampf((f-.22)/.56,0,1); sun.rotation = Vector3(-(.42+.75*sin(u2*PI)), lerpf(1.9,-1.5,u2), 0); sun.light_color = c; sun.light_energy = e*(1-.62*smoothstep(.45,1.0,cloud))*(1-.5*hush); sun.visible = sun.light_energy > .02; moon.light_energy = n*.42*(1-.5*cloud*.6); moon.visible = n > .02
	var amb := {1:Color("b9cbe0"),2:Color("8fb0a8"),3:Color("8c9a7c"),4:Color("b59f98"),5:Color("c4dcf4"),6:Color("8fc4e4"),0:Color("b0cce0")}[bio] as Color; bio_col = bio_col.lerp(amb, k); var dayc := bio_col; var nightc := Color("2f4270").lerp(bio_col*.35, .25)
	E.ambient_light_color = dayc.lerp(nightc, n); E.ambient_light_energy = lerpf(.62, .5, n)*(1+.15*cloud)+flash*2.5
	var fc := bio_col.lerp(Color("101a30"), n*.92); E.background_color = fc; E.fog_light_color = fc; fogv = lerpf(fogv, {"clear":.0015,"cloud":.003,"rain":.005,"storm":.007,"fog":.010}[w]*(1.0+(1.3 if bio in [3,6] else 0.0))+(.003 if bio == 3 else 0.0)+(.004 if bio == 4 else 0.0)+hush*.02, k); E.fog_density = fogv; E.volumetric_fog_density = .003+fogv*.55; E.volumetric_fog_albedo = bio_col.lerp(Color.WHITE,.4)
	flash = move_toward(flash, 0, d*3.5)
	if w == "storm": bt -= d; if bt < 0: bt = randf_range(5,17); flash = 1.0; get_tree().create_timer(randf_range(.2,1.6)).timeout.connect(func(): Snd.play("thunder", null, -3))
	RenderingServer.global_shader_parameter_set("gwet", wet); RenderingServer.global_shader_parameter_set("gwind", wind); RenderingServer.global_shader_parameter_set("gcloud", clampf(.35+cloud*.5,0,1)*(1-n))
	var on := {"rain":w in ["rain","storm"] and not bio in [5,6],"snow":bio == 5 or bio == 6,"ash":bio == 4,"spark":bio in [4,6],"fly":bio in [1,2,3] and n > .6 and wet < .4,"pollen":bio in [1,2] and n < .4 and wet < .3,"leaf":bio in [1,2] and wind > .25,"mist":true}
	for q in P: P[q].emitting = on[q]; P[q].global_position = Vector3(p.x, p.y+P[q].get_meta("y",.5), p.z-3)
	P["snow"].speed_scale = 1.6 if w in ["storm","rain"] else 1.0; P["mist"].amount_ratio = clampf((.8 if bio in [3,6] else .12)+n*.3+(.6 if w == "fog" else 0.0)+hush, 0, 1)
	for b in birds:
		b.n.visible = n < .5 and wet < .5 and not bio in [4,6] and not g.hush_on
		if b.n.visible:
			if b.c.distance_to(p) > 45: b.c = p+Vector3(randf_range(-26,26),0,randf_range(-26,26))
			b.a += d*b.s; var bp: Vector3 = b.c+Vector3(cos(b.a)*b.r, 0, sin(b.a)*b.r); bp.y = p.y+7.5+sin(b.a*2)*1.2; b.n.position = bp; b.n.rotation = Vector3(0,-b.a+PI,.35); b.n.scale.x = .8*(1.0-.6*absf(sin(b.a*18)))*1.0
	# экран
	var me: Player = g.me; var pm: ShaderMaterial = post.material; pm.set_shader_parameter("hush", hush); pm.set_shader_parameter("hurt", maxf(g.ui.hurt, clampf(1-me.hp/me.max_hp()*2.6,0,1)*(.6+.25*sin(Time.get_ticks_msec()*.006)))); pm.set_shader_parameter("cold", me.cold); pm.set_shader_parameter("hum", smoothstep(.25,1.0,me.hum)); pm.set_shader_parameter("vig", .34+n*.16)
	# звук
	var in_: float = .45 if me.shelter else 1.0; var sea := clampf(1-(Vector2(p.x,p.z).length()-0)/1.0,0,0); var hs: float = g.world.h(p.x,p.z)
	for a in 8: var v := Vector2.from_angle(a*TAU/8)*28; if g.world.h(p.x+v.x,p.z+v.y) < -1.6: sea = minf(1, sea+.22)
	Snd.ambient({"amb_wind":(.25+wind*.5)*in_ if bio != 5 else 0.0,"amb_snow":(.45+wind*.35)*in_ if bio in [5,6] else 0.0,"amb_birds":.6*in_ if bio in [1,2] and n < .5 and wet < .4 else 0.0,"amb_night":.55*in_ if bio in [1,2] and n >= .5 and wet < .5 else 0.0,"amb_swamp":.65*in_ if bio == 3 else 0.0,"amb_ash":.6 if bio == 4 else 0.0,"amb_deep":.7 if bio == 6 else 0.0,"amb_sea":sea*.7*in_ if hs < 9 else sea*.4,"amb_rain":.65*in_ if w == "rain" and not bio in [5,6] else 0.0,"amb_storm":.8*in_ if w == "storm" and not bio in [5,6] else 0.0,"amb_hush":hush}, d)
	Snd.set_hush(maxf(hush*.96, .55*smoothstep(.6,1.0,me.hum)))
	mt -= d
	if mt < 0 or snap: mt = 1.0; _music(bio, n, p)
var calm := 0.0
func _music(bio: int, n: float, p: Vector3) -> void:
	var g = game
	if g.ended: return
	if g.boss: Snd.music(g.boss.def.music, .6); return
	var c := 0
	for k in g.mobs: var m = g.mobs[k]; if not m.dead and m.def.ai != "flee" and m.position.distance_to(p) < 13 and (m.st in ["chase","wind","charge"] or not Net.is_host() and m.anim in ["run","attack1"]): c += 1
	if c >= 2 or c == 1 and g.me.hp < g.me.max_hp()*.5: calm = 7.0
	calm -= 1
	if calm > 0: Snd.music("fight", 1.2); return
	if hush > .5: Snd.music("", 2.0); return
	Snd.music("night" if n > .55 and bio in [1,2] else {0:"meadow",1:"meadow",2:"forest",3:"swamp",4:"ash",5:"snow",6:"deep"}[bio], 5.0)

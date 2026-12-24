class_name Env extends Node3D
# солнце, туман, осадки, живность, звуковая среда, экранные эффекты
var game
var sun: DirectionalLight3D
var moon: DirectionalLight3D
var we: WorldEnvironment
var E: Environment
var post: ColorRect
var P := {}
var bolt: DirectionalLight3D
var sky: ProceduralSkyMaterial
var skc := []
var skt := 0.0
var lt := 0.0
var expo := 1.0
var gr_w := Vector3.ONE
var gr_c := Vector3.ONE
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
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_max_distance = 85; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS; sun.directional_shadow_blend_splits = true; sun.directional_shadow_split_1 = .32; sun.shadow_blur = 1.0; sun.light_angular_distance = .55; sun.shadow_bias = .04; sun.shadow_normal_bias = 1.2; sun.light_volumetric_fog_energy = 2.2; add_child(sun)
	moon = DirectionalLight3D.new(); moon.light_color = Color("86a6ee"); moon.rotation_degrees = Vector3(-52,-38,0); moon.shadow_enabled = false; moon.directional_shadow_max_distance = 60; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; moon.light_angular_distance = .8; moon.light_volumetric_fog_energy = 1.6; add_child(moon)
	bolt = DirectionalLight3D.new(); bolt.light_color = Color("cfdcff"); bolt.shadow_enabled = true; bolt.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; bolt.directional_shadow_max_distance = 60; bolt.visible = false; add_child(bolt)
	we = WorldEnvironment.new(); E = Environment.new(); we.environment = E; add_child(we); sky = ProceduralSkyMaterial.new(); sky.sun_angle_max = 24; sky.sun_curve = .12; var sk := Sky.new(); sk.sky_material = sky; sk.radiance_size = Sky.RADIANCE_SIZE_128; sk.process_mode = Sky.PROCESS_MODE_INCREMENTAL
	E.sky = sk; E.background_mode = Environment.BG_SKY; E.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; E.ambient_light_sky_contribution = 1.0; E.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; E.tonemap_mode = Environment.TONE_MAPPER_ACES; E.tonemap_white = 6.0; E.tonemap_exposure = 1.0
	E.glow_enabled = true; E.glow_intensity = .55; E.glow_strength = 1.05; E.glow_bloom = .03; E.glow_hdr_threshold = 1.0; E.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN; E.set_glow_level(1,.6); E.set_glow_level(2,.9); E.set_glow_level(4,.8); E.set_glow_level(5,.5)
	E.ssao_enabled = true; E.ssao_radius = 1.1; E.ssao_intensity = 2.6; E.ssao_power = 1.6; E.ssao_light_affect = .12; E.ssil_radius = 4.0; E.ssil_intensity = 1.1
	E.fog_enabled = true; E.fog_mode = Environment.FOG_MODE_EXPONENTIAL; E.fog_light_energy = 1.0; E.fog_sky_affect = 0; E.fog_sun_scatter = .12
	E.volumetric_fog_enabled = vol_fog; E.volumetric_fog_density = .008; E.volumetric_fog_length = 60; E.volumetric_fog_albedo = Color(.85,.9,1); E.volumetric_fog_ambient_inject = .08; E.volumetric_fog_anisotropy = .45; E.volumetric_fog_detail_spread = 1.4
	E.adjustment_enabled = true; E.adjustment_contrast = 1.03; E.adjustment_saturation = 1.08
	cavel = OmniLight3D.new(); cavel.light_color = Color("e8dcc8"); cavel.light_energy = 2.4; cavel.omni_range = 13.0; cavel.omni_attenuation = .8; cavel.visible = false; add_child(cavel)
	var cl := CanvasLayer.new(); cl.layer = 0; add_child(cl); post = ColorRect.new(); post.set_anchors_preset(Control.PRESET_FULL_RECT); post.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ShaderMaterial.new(); m.shader = load("res://shaders/post.gdshader"); post.material = m; cl.add_child(post)
	_part("rain", 1500, .5, Vector3(24,.5,22), Vector3(-1.5,-24,0), Vector3(.012,.55,.012), Color(.75,.85,.95,.4), 10)
	_part("snow", 900, 6.0, Vector3(26,1,24), Vector3(-1.2,-2.3,.4), Vector3(.032,.032,.032), Color(1,1,1,.9), 9)
	_part("ash", 260, 8.0, Vector3(26,4,24), Vector3(.5,-.5,.2), Vector3(.035,.014,.035), Color(.55,.5,.5,.8), 6)
	_part("spark", 60, 6.0, Vector3(22,2,20), Vector3(.2,.7,0), Vector3(.05,.05,.05), Color(.4,2.2,1.9), 1, true)
	_part("fly", 70, 5.0, Vector3(20,1,18), Vector3(.1,.12,.1), Vector3(.06,.06,.06), Color(1.8,2.4,.7), 1.2, true)
	_part("pollen", 90, 9.0, Vector3(22,3,20), Vector3(.5,-.05,.2), Vector3(.035,.035,.035), Color(1,1,.85,.7), 3)
	_part("leaf", 26, 7.0, Vector3(22,2,20), Vector3(1.4,-1.0,.5), Vector3(.09,.012,.05), Color(.42,.27,.08), 7)
	var g := GPUParticles3D.new(); g.amount = 26; g.lifetime = 14; g.preprocess = 10; g.visibility_aabb = AABB(Vector3(-50,-10,-50),Vector3(100,30,100)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(32,.3,28); pm.direction = Vector3.RIGHT; pm.spread = 20; pm.initial_velocity_min = .3; pm.initial_velocity_max = 1.0; pm.gravity = Vector3.ZERO; pm.scale_min = 9; pm.scale_max = 17
	var gr := Gradient.new(); gr.offsets = [0,.3,.7,1]; gr.colors = [Color(1,1,1,0),Color(1,1,1,.07),Color(1,1,1,.07),Color(1,1,1,0)]; var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm; var q := QuadMesh.new(); q.material = Fx.puff(); g.draw_pass_1 = q; g.local_coords = false; add_child(g); P["mist"] = g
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
	if bio == 7 or get_meta("lb",0) == 7 and bio != 7: k = 1.0
	set_meta("lb",bio); var wt := 1.0 if w in ["rain","storm"] and not bio in [5,6,7] else 0.0; wet = lerpf(wet, wt, k*.25 if not snap else 1.0); cloud = lerpf(cloud, {"clear":.25,"cloud":.8,"fog":.9}.get(w,1.0), k); wind = lerpf(wind, {"clear":.3,"cloud":.5,"fog":.12,"rain":.65,"storm":1.25}[w]*(1.35 if bio == 5 else 1.0), k); hush = move_toward(hush, 1.0 if g.hush_on and not g.safe(p) else (.45 if g.hush_on else 0.0), d*.35)
	wind *= 1-hush*.03
	var u2 := clampf((f-.22)/.56,0,1); sun.rotation = Vector3(-(.34+.72*sin(u2*PI)), lerpf(2.0,-1.6,u2), 0); sun.light_color = c; sun.light_energy = e*1.45*(1-.72*smoothstep(.45,1.0,cloud))*(1-.5*hush); sun.visible = sun.light_energy > .02
	moon.rotation.y = -.7+sin(g.S.t*.004)*.5; moon.light_energy = n*1.15*(1-.45*cloud)*(1-.5*hush); moon.visible = n > .03
	var low := (1-n)*(1-smoothstep(.0,.55,sin(u2*PI))) # низкое солнце: рассвет, закат
	var amb := {1:Color("9fc0ea"),2:Color("88b0b4"),3:Color("93a077"),4:Color("b2958a"),5:Color("b4d2f6"),6:Color("7fbce4"),7:Color("3a4a5a"),0:Color("a4c6ea")}[bio] as Color; bio_col = bio_col.lerp(amb, k)
	var gnd := {1:Color("6f6a3c"),2:Color("3f4a2c"),3:Color("45462a"),4:Color("54423a"),5:Color("a9bccd"),6:Color("3f7f98"),7:Color("1c2226"),0:Color("8a8260")}[bio] as Color; gcol = gcol.lerp(gnd, k)
	var grey := bio_col.lerp(Color(.62,.66,.70), smoothstep(.4,1.0,cloud)*.6); var top := grey.lerp(Color("1d3064"), n).lerp(Color("5a6fb0"), low*.45); var hor := grey.lerp(Color.WHITE,.25).lerp(Color("2c4680"), n).lerp(c, low*.55); var bot := gcol.lerp(Color("121c30"), n)
	if bio == 5 and n > .5 and cloud < .5: # северное сияние ходит по снегу
		var au := .5+.5*sin(g.S.t*.21); var a2 := (n-.5)*2*(.55+.45*sin(g.S.t*.13+1.0)); moon.light_color = Color("86a6ee").lerp(Color("5cf0b0").lerp(Color("a07cf0"),au),a2*.75); top = top.lerp(Color("2a8a6a").lerp(Color("5a3a9a"),au),a2*.5)
	else: moon.light_color = Color("86a6ee")
	var se := lerpf(.92+.22*cloud, .85, n)*(1-.35*hush)*(1+1.5*n*(1-n))+flash*1.6; skt -= d
	if snap or skt < 0:
		skt = .25; var q0 := [top,hor,bot,se]
		if skc.is_empty() or snap or absf(skc[3]-se) > .02 or absf(skc[0].r-top.r)+absf(skc[0].b-top.b)+absf(skc[1].r-hor.r)+absf(skc[1].b-hor.b)+absf(skc[2].g-bot.g) > .012: skc = q0; sky.sky_top_color = top; sky.sky_horizon_color = hor; sky.ground_horizon_color = hor.lerp(bot,.6); sky.ground_bottom_color = bot; sky.energy_multiplier = 1.0
	E.ambient_light_energy = se; E.background_energy_multiplier = 1.0
	if bio == 7: sun.visible = false; moon.visible = false; bolt.visible = false; E.ambient_light_energy = 2.1
	cavel.visible = bio == 7; cavel.position = p+Vector3(0,3.4,1.0)
	expo = lerpf(expo, ({1:.86,2:1.10,3:.74,4:.80,5:.74,6:.95,0:.95,7:1.25}[bio])*lerpf(1.0,1.45,n), k); E.tonemap_exposure = expo
	var fc := hor.lerp(top,.35); E.fog_light_color = fc; fogv = lerpf(fogv, {"clear":.0009,"cloud":.0018,"rain":.0036,"storm":.0045,"fog":.0085}[w]*(1.5 if bio == 6 else 1.0)+(.0022 if bio == 3 else 0.0)+(.002 if bio == 4 else 0.0)+hush*.014, k); E.fog_density = fogv; E.fog_height = p.y-.2; E.fog_height_density = .02+.05*(1.0 if bio == 3 else 0.0)+.03*n
	E.volumetric_fog_density = .0035+fogv*.8+low*.008+(.004 if bio == 2 else 0.0); E.volumetric_fog_albedo = fc.lerp(Color.WHITE,.45)
	# цветокоррекция: тёплые света, холодные тени; у каждого края свой тон
	var tw: Vector3 = [Vector3(1,1,1),Vector3(1.05,.99,.94),Vector3(1.0,1.03,.93),Vector3(1.0,1.0,.88),Vector3(1.03,.98,.95),Vector3(1.01,1.01,1.0),Vector3(.95,1.02,1.06),Vector3(1.05,1.0,.92)][bio]; var tc: Vector3 = [Vector3(.95,1,1.06),Vector3(.93,1.0,1.08),Vector3(.88,1.0,1.06),Vector3(.94,1.0,.95),Vector3(.94,.97,1.08),Vector3(.90,.98,1.10),Vector3(.86,.98,1.12),Vector3(.86,.97,1.14)][bio]
	tw = tw.lerp(Vector3(1.12,1.0,.86),low*.7).lerp(Vector3(.96,1.0,1.06),n*.6); tc = tc.lerp(Vector3(.80,.92,1.20),n*.6); gr_w = gr_w.lerp(tw,k); gr_c = gr_c.lerp(tc,k)
	_lights(d,p)
	flash = move_toward(flash, 0, d*3.5)
	if w == "storm": bt -= d; if bt < 0: bt = randf_range(5,17); flash = 1.0; bolt.rotation = Vector3(randf_range(-1.1,-.7),randf()*TAU,0); get_tree().create_timer(randf_range(.2,1.6)).timeout.connect(func(): Snd.play("thunder", null, -3))
	bolt.visible = flash > .05; bolt.light_energy = flash*flash*3.4*(.55+.45*sin(flash*31))
	RenderingServer.global_shader_parameter_set("gwet", wet); RenderingServer.global_shader_parameter_set("gwind", wind); RenderingServer.global_shader_parameter_set("gcloud", clampf(.35+cloud*.5,0,1)*(1-n))
	var on := {"rain":w in ["rain","storm"] and not bio in [5,6,7],"snow":bio == 5 or bio == 6,"ash":bio == 4,"spark":bio in [4,6],"fly":bio in [1,2,3] and n > .6 and wet < .4,"pollen":bio in [1,2] and n < .4 and wet < .3,"leaf":bio in [1,2] and wind > .25,"mist":bio != 7}
	for q in P: P[q].emitting = on[q]; P[q].global_position = Vector3(p.x, p.y+P[q].get_meta("y",.5), p.z-3)
	P["snow"].speed_scale = 1.6 if w in ["storm","rain"] else 1.0; P["mist"].amount_ratio = clampf((.8 if bio in [3,6] else .12)+n*.3+(.6 if w == "fog" else 0.0)+hush, 0, 1)
	for b in birds:
		b.n.visible = n < .5 and wet < .5 and not bio in [4,6,7] and not g.hush_on
		if b.n.visible:
			if b.c.distance_to(p) > 45: b.c = p+Vector3(randf_range(-26,26),0,randf_range(-26,26))
			b.a += d*b.s; var bp: Vector3 = b.c+Vector3(cos(b.a)*b.r, 0, sin(b.a)*b.r); bp.y = p.y+7.5+sin(b.a*2)*1.2; b.n.position = bp; b.n.rotation = Vector3(0,-b.a+PI,.35); b.n.scale.x = .8*(1.0-.6*absf(sin(b.a*18)))*1.0
	# экран
	var me: Player = g.me; var pm: ShaderMaterial = post.material; pm.set_shader_parameter("hush", hush); pm.set_shader_parameter("gw", gr_w); pm.set_shader_parameter("gc", gr_c); pm.set_shader_parameter("hurt", maxf(g.ui.hurt, clampf(1-me.hp/me.max_hp()*2.6,0,1)*(.6+.25*sin(Time.get_ticks_msec()*.006)))); pm.set_shader_parameter("cold", me.cold); pm.set_shader_parameter("hum", smoothstep(.25,1.0,me.hum)); pm.set_shader_parameter("vig", .26+n*.14)
	# звук
	var in_: float = .45 if me.shelter else 1.0; var sea := clampf(1-(Vector2(p.x,p.z).length()-0)/1.0,0,0); var hs: float = g.world.h(p.x,p.z)
	for a in 8: var v := Vector2.from_angle(a*TAU/8)*28; if g.world.h(p.x+v.x,p.z+v.y) < -1.6: sea = minf(1, sea+.22)
	var riv := 0.0
	for a in 8: var v := Vector2.from_angle(a*TAU/8); if g.world.h(p.x+v.x*7,p.z+v.y*7) < -.2 or g.world.h(p.x+v.x*13,p.z+v.y*13) < -.2: riv += .2
	riv = minf(1,riv)*(1-minf(1,sea*2)) if bio in [1,2,3,5] else 0.0
	Snd.ambient({"amb_wind":(.25+wind*.5)*in_ if not bio in [5,7] else 0.0,"amb_snow":(.45+wind*.35)*in_ if bio in [5,6] else 0.0,"amb_birds":.6*in_ if bio in [1,2] and n < .5 and wet < .4 else 0.0,"amb_night":.55*in_ if bio in [1,2] and n >= .5 and wet < .5 else 0.0,"amb_swamp":.65*in_ if bio == 3 else 0.0,"amb_ash":.6 if bio == 4 else 0.0,"amb_deep":.7 if bio in [6,7] else 0.0,"amb_river":riv*.55,"amb_sea":sea*.7*in_ if hs < 9 else sea*.4,"amb_rain":.65*in_ if w == "rain" and not bio in [5,6,7] else 0.0,"amb_storm":.8*in_ if w == "storm" and not bio in [5,6,7] else 0.0,"amb_hush":hush}, d)
	Snd.set_hush(maxf(hush*.96, .55*smoothstep(.6,1.0,me.hum)))
	mt -= d
	if mt < 0 or snap: mt = 1.0; _music(bio, n, p)
var gcol := Color("6f6a3c")
var cavel: OmniLight3D
func quality(q: int) -> void:
	E.volumetric_fog_enabled = q >= 2; E.ssao_enabled = q > 0; E.ssil_enabled = q >= 3; E.ssr_enabled = q >= 3; E.ssr_max_steps = 48; E.glow_enabled = true; sun.directional_shadow_max_distance = 60 if q == 0 else 80; moon.shadow_enabled = q >= 2; bolt.shadow_enabled = q >= 1; sun.light_angular_distance = .55 if q >= 2 else 0.0; moon.light_angular_distance = .8 if q >= 3 else 0.0; lt = 0
# тени от ближайших огней: только у нескольких, чтобы не просела частота кадров
func _lights(d: float, p: Vector3) -> void:
	lt -= d
	if lt > 0: return
	lt = .4; var L := []; var mx: int = [0,1,3,5][clampi(Main.gq,0,3)]
	for l in get_tree().get_nodes_in_group("fire"): if l is Light3D and l.is_visible_in_tree(): L.append([l.global_position.distance_to(p),L.size(),l])
	L.sort()
	for i in L.size(): var on: bool = i < mx and L[i][0] < 24; var l: OmniLight3D = L[i][2]; if l.shadow_enabled != on: l.shadow_enabled = on; l.shadow_blur = 1.6; l.shadow_bias = .06; l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if i == 0 and Main.gq > 2 else OmniLight3D.SHADOW_DUAL_PARABOLOID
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
	Snd.music("night" if n > .55 and bio in [1,2] else {0:"meadow",1:"meadow",2:"forest",3:"swamp",4:"ash",5:"snow",6:"deep",7:"deep"}[bio], 5.0)

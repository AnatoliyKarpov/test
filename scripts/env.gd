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
var mistv := .1
var wet := 0.0             # насколько мокрая земля
var rain := 0.0            # сила дождя прямо сейчас, 0..1
var storm := 0.0           # насколько близко гроза
var snowf := .3            # снегопад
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
	moon = DirectionalLight3D.new(); moon.light_color = Color("b4c4e8"); moon.rotation_degrees = Vector3(-52,-38,0); moon.shadow_enabled = false; moon.directional_shadow_max_distance = 60; moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL; moon.light_angular_distance = .8; moon.light_volumetric_fog_energy = 1.6; add_child(moon)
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
	_drops("rain",1500,.62,Vector3(25,4.5,23),23.0,Vector3(.0066,.46,.0066),Color(.78,.86,.95,.40),10,[.88,1.12],[.45,1.35],1.2)
	_drops("rain2",220,.46,Vector3(22,2.0,20),29.0,Vector3(.0094,.80,.0094),Color(.82,.9,1.0,.42),10,[.90,1.10],[.6,1.25],1.0)
	_drops("rain3",420,1.15,Vector3(24,3.5,22),9.5,Vector3(.0066,.11,.0066),Color(.8,.88,.96,.34),8,[.85,1.15],[.6,1.4],2.0)
	# [имя, сколько, жизнь, где, скорость, размер, вид, цвет, высота, яркость]
	_part("snow",900,6.0,Vector3(26,1,24),Vector3(-1.2,-2.3,.4),Vector2(.075,.075),4,Color(1,1,1,.92),9)
	_part("ash",260,8.0,Vector3(26,4,24),Vector3(.5,-.5,.2),Vector2(.07,.045),0,Color(.50,.46,.46,.85),6)
	_part("spark",60,6.0,Vector3(22,2,20),Vector3(.2,.7,0),Vector2(.17,.17),0,Color(.35,1.9,1.7,.9),1,1.3)
	_part("fly",46,7.0,Vector3(20,.8,18),Vector3(.16,.10,.12),Vector2(.40,.40),1,Color(.78,1.0,.30,1),1.1,1.7)
	_part("moth",12,9.0,Vector3(18,.9,15),Vector3(.45,.06,.3),Vector2(.17,.15),3,Color(.62,.60,.52,.95),1.5,.6)
	_part("dust",110,8.0,Vector3(13,3,11),Vector3(.12,-.03,.08),Vector2(.05,.05),0,Color(1,.93,.8,.55),2)
	_part("pollen",120,9.0,Vector3(22,2.2,20),Vector3(.5,-.04,.2),Vector2(.075,.075),0,Color(1,.95,.68,.85),2.2)
	_part("fluff",22,13.0,Vector3(24,2.2,20),Vector3(.75,.06,.25),Vector2(.17,.17),2,Color(1,1,.96,.8),2.4)
	_part("leaf",24,7.0,Vector3(22,2,20),Vector3(1.4,-1.0,.5),Vector2(.15,.09),-1,Color(.52,.32,.09),7)
	_part("petal",18,8.0,Vector3(22,2,20),Vector3(1.1,-.55,.4),Vector2(.085,.065),-1,Color(.95,.72,.80),4)
	_part("gust",7,2.6,Vector3(20,1.0,16),Vector3(5.5,.0,.9),Vector2(.42,3.4),6,Color(1,1,1,.12),1.6)
	_part("rays",9,11.0,Vector3(17,.5,13),Vector3(.10,0,.05),Vector2(2.6,15.0),5,Color(1,.86,.60,.09),4.2)
	var g := GPUParticles3D.new(); g.amount = 26; g.lifetime = 14; g.preprocess = 10; g.visibility_aabb = AABB(Vector3(-50,-10,-50),Vector3(100,30,100)); var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(32,.3,28); pm.direction = Vector3.RIGHT; pm.spread = 20; pm.initial_velocity_min = .3; pm.initial_velocity_max = 1.0; pm.gravity = Vector3.ZERO; pm.scale_min = 9; pm.scale_max = 17
	var gr := Gradient.new(); gr.offsets = [0,.3,.7,1]; gr.colors = [Color(1,1,1,0),Color(1,1,1,.07),Color(1,1,1,.07),Color(1,1,1,0)]; var gt := GradientTexture1D.new(); gt.gradient = gr; pm.color_ramp = gt; g.process_material = pm; var q := QuadMesh.new(); var mi_ := ShaderMaterial.new(); mi_.shader = load("res://shaders/mist.gdshader"); q.material = mi_; g.draw_pass_1 = q; g.local_coords = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.set_meta("k",mi_); add_child(g); P["mist"] = g
# дождь: три слоя. Струи, крупные капли и морось летят каждая со своей скоростью, длиной и наклоном, порывы их косят
func _drops(n: String, am: int, life: float, ext: Vector3, sp: float, sz: Vector3, c: Color, y: float, vr: Array, sr: Array, spread: float) -> void:
	var g := GPUParticles3D.new(); g.amount = am; g.lifetime = life; g.preprocess = life; g.randomness = 1.0; g.visibility_aabb = AABB(Vector3(-50,-30,-50),Vector3(100,60,100)); g.local_coords = false; g.fixed_fps = 30
	var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = ext; m.direction = Vector3.DOWN; m.spread = spread; m.initial_velocity_min = sp*vr[0]; m.initial_velocity_max = sp*vr[1]; m.gravity = Vector3(0,-7,0); m.color = c; m.scale_min = sr[0]; m.scale_max = sr[1]; m.particle_flag_align_y = true; m.lifetime_randomness = .6
	var gr := Gradient.new(); gr.offsets = [0,.5,1]; gr.colors = [Color(1,1,1,.45),Color(1,1,1,1),Color(.8,.9,1,.6)]; var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_initial_ramp = gt
	g.process_material = m; var b := BoxMesh.new(); b.size = sz; var k := StandardMaterial3D.new(); k.vertex_color_use_as_albedo = true; k.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA; k.distance_fade_min_distance = 4.0; k.distance_fade_max_distance = 10.0; b.material = k; g.draw_pass_1 = b; g.emitting = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.set_meta("y",y); add_child(g); P[n] = g
var gust := 0.0
var pudl := 0.0
var rlum := 1.0
var dark := 0.0            # хранитель гасит свет
func _rainy(d: float) -> void: # порывы: косой дождь то ложится, то выпрямляется
	gust += d; var a := .5+.5*sin(gust*.83)*sin(gust*.31+1.7); var k: float = wind*(.10+.42*a*a)+.05*sin(gust*2.7); var z := .10*sin(gust*.47)*wind
	for n in ["rain","rain2","rain3"]:
		var m: ParticleProcessMaterial = P[n].process_material; m.direction = Vector3(-k,-1,z).normalized(); var dm: StandardMaterial3D = (P[n].draw_pass_1 as BoxMesh).material; dm.albedo_color = Color(rlum,rlum,rlum,lerpf(.42,1.0,smoothstep(.15,1.0,rlum))) # все капли в одну сторону; ночью тусклее
	P["rain"].amount_ratio = clampf(pow(rain,.85)*(.80+.35*a),.03,1); P["rain2"].amount_ratio = clampf(smoothstep(.30,1.0,rain)*(.6+.6*a),.01,1); P["rain3"].amount_ratio = clampf(smoothstep(0,.18,rain)*(1-.55*rain),.02,1)
func _part(n: String, am: int, life: float, ext: Vector3, v: Vector3, sz: Vector2, kind: int, c: Color, y: float, gain := 1.0) -> void:
	var g := GPUParticles3D.new(); g.amount = am; g.lifetime = life; g.preprocess = life*.6; g.visibility_aabb = AABB(Vector3(-50,-30,-50),Vector3(100,60,100)); g.local_coords = false; var m := ParticleProcessMaterial.new(); m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; m.emission_box_extents = ext; m.direction = v.normalized(); m.spread = 4.0 if kind >= 5 else 30.0; m.initial_velocity_min = v.length()*.8; m.initial_velocity_max = v.length()*1.2; m.gravity = Vector3.ZERO; m.color = c; m.scale_min = .6; m.scale_max = 1.3
	if kind < 5: m.turbulence_enabled = true; m.turbulence_noise_strength = 1.5 if n in ["fly","moth"] else .7; m.turbulence_noise_scale = 3.0; m.turbulence_influence_min = .10 if n in ["fly","moth"] else .04; m.turbulence_influence_max = .24 if n in ["fly","moth"] else .12
	if not n in ["snow","ash","leaf","petal"]: var gr := Gradient.new(); gr.offsets = [0,.22,.78,1]; gr.colors = [Color(1,1,1,0),Color(1,1,1,1),Color(1,1,1,1),Color(1,1,1,0)]; var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt
	if kind < 0: # листья и лепестки: настоящие плоские лепестки, кувыркаются
		m.particle_flag_rotate_y = true; m.angle_min = -180; m.angle_max = 180; m.angular_velocity_min = -160; m.angular_velocity_max = 160
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var Q := [Vector3(-sz.x*.5,0,0),Vector3(-sz.x*.12,.018,sz.y*.5),Vector3(sz.x*.5,.03,0),Vector3(-sz.x*.12,.018,-sz.y*.5)]
		for t in [0,1,2,0,2,3]: st.set_normal(Vector3.UP); st.add_vertex(Q[t].rotated(Vector3.RIGHT,.5))
		var k := StandardMaterial3D.new(); k.vertex_color_use_as_albedo = true; k.cull_mode = BaseMaterial3D.CULL_DISABLED; k.roughness = .8; var lm := st.commit(); lm.surface_set_material(0,k); g.draw_pass_1 = lm
	else:
		var b := QuadMesh.new(); b.size = Vector2.ONE; var k := ShaderMaterial.new(); k.shader = load("res://shaders/mote.gdshader"); k.set_shader_parameter("kind",kind); k.set_shader_parameter("sz",sz); k.set_shader_parameter("gain",gain); b.material = k; g.draw_pass_1 = b; g.set_meta("k",k); g.set_meta("gain",gain)
	g.process_material = m; g.emitting = false; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.set_meta("y", y); add_child(g); P[n] = g
func _motes(n: float, f: float, bio: int) -> void: # воздух живёт вместе со светом: ночью всё тише, лучи идут от солнца
	var day := clampf(1.0-n,0.0,1.0); var lum := lerpf(.24,1.0,day)*(1.0-.35*cloud); rlum = lerpf(.16,1.0,day*day)
	for q in ["snow","ash","moth"]: P[q].get_meta("k").set_shader_parameter("gain",P[q].get_meta("gain")*(lum if q != "moth" else .8))
	P["pollen"].get_meta("k").set_shader_parameter("gain",.55+sun.light_energy*.55); P["fluff"].get_meta("k").set_shader_parameter("gain",.35+.65*lum)
	var dir := sun.global_transform.basis.z; var k: ShaderMaterial = P["rays"].get_meta("k"); var low := 1.0-smoothstep(.35,.85,dir.y); k.set_shader_parameter("ax",dir); k.set_shader_parameter("gain",clampf(sun.light_energy*(.35+.9*low)*(1.0-smoothstep(.35,.8,cloud)),0,1.6)); (P["rays"].process_material as ParticleProcessMaterial).color = Color(sun.light_color.r,sun.light_color.g*.97,sun.light_color.b*.9,.13 if bio == 2 else .06)
	var ga: GPUParticles3D = P["gust"]; ga.get_meta("k").set_shader_parameter("ax",Vector3(5.5,0,.9).normalized()); ga.get_meta("k").set_shader_parameter("gain",lum*.45*(1.0-smoothstep(0.0,.12,maxf(rain,wet*.5))))
const SUNC := [[0.0,"ff8a4a",0.0],[.21,"ff7a3a",0.0],[.27,"ffa566",1.0],[.36,"ffe9c8",1.45],[.5,"fff5e4",1.6],[.66,"ffe6bd",1.45],[.75,"ffa262",1.2],[.80,"ff7a48",0.0],[1.0,"ff8a4a",0.0]]
func tick(d: float, snap := false) -> void:
	var g = game; if g == null or g.me == null: return
	var p: Vector3 = g.me.position; var f: float = fposmod(g.S.t/1200.0,1.0); var n: float = g.night(); var bio: int = g.world.biome(p.x,p.z); var w: String = g.weather; var k := 1.0 if snap else minf(1, d*.3); var wi: float = g.S.get("wi",.7)
	var c := Color.WHITE; var e := 0.0
	for i in SUNC.size()-1: if f >= SUNC[i][0] and f <= SUNC[i+1][0]: var u: float = (f-SUNC[i][0])/(SUNC[i+1][0]-SUNC[i][0]); c = Color(SUNC[i][1]).lerp(Color(SUNC[i+1][1]),u); e = lerpf(SUNC[i][2],SUNC[i+1][2],u); break
	if bio == 7 or get_meta("lb",0) == 7 and bio != 7: k = 1.0
	set_meta("lb",bio); var nor: bool = not bio in [5,6,7]
	# погода меняется медленно: одно и то же число ведёт капли, звук, облака, ветер и свет
	var rt: float = wi if w in ["rain","storm"] else 0.0; var ct: float = {"clear":clampf(.24-.16*mood+(dtone[3] if dtone.size() else 0.0),.04,.60),"cloud":.74-.10*mood,"fog":.9}.get(w,1.0); if w == "storm" and wi < .2: ct = .92
	if snap: rain = rt; storm = 1.0 if w == "storm" else 0.0; cloud = ct; wet = clampf(rain*1.4,0,1); pudl = maxf(g.S.get("pud",0.0),rain*.8); snowf = {"clear":.22,"cloud":.45,"fog":.3,"rain":.8,"storm":1.0}[w]
	else:
		if rt > rain: rain = move_toward(rain,rt if cloud > .8 else 0.0,d/80.0) # сначала небо, потом капли
		else: rain = move_toward(rain,rt,d/65.0)
		storm = move_toward(storm,1.0 if w == "storm" else 0.0,d/70.0); cloud = move_toward(cloud,ct if rain < .25 or ct > cloud else maxf(ct,.8),d/75.0); snowf = move_toward(snowf,{"clear":.22,"cloud":.45,"fog":.3,"rain":.8,"storm":1.0}[w],d/80.0)
		wet = clampf(wet+d*(rain*.022 if rain > .03 else -.0065*(1.4-cloud)),0,1)
		pudl = clampf(pudl+d*(rain*.0068 if rain > .06 else -.0016*(1.5-cloud)),0,1); g.S["pud"] = pudl # лужи копятся минуты полторы и сохнут долго
	wind = lerpf(wind, ({"clear":.3,"cloud":.5,"fog":.12,"rain":.5+.35*wi,"storm":1.25}[w])*(1.35 if bio == 5 else 1.0), minf(1,d*.035) if not snap else 1.0); hush = move_toward(hush, 1.0 if g.hush_on and not g.safe(p) else (.45 if g.hush_on else 0.0), d*.35)
	wind *= 1-hush*.03; _mood(p,k,n,bio,d)
	var u2 := clampf((f-.22)/.56,0,1); sun.rotation = Vector3(-(.34+.72*sin(u2*PI)), lerpf(2.0,-1.6,u2), 0); sun.light_color = c; sun.light_energy = e*1.45*(1-.72*smoothstep(.45,1.0,cloud))*(1-.5*hush)*(1.0+.12*mood); sun.visible = sun.light_energy > .02
	moon.rotation.y = -.7+sin(g.S.t*.004)*.5; moon.light_energy = n*.98*(1-.35*cloud)*(1-.5*hush); moon.visible = n > .03
	var low := (1-n)*(1-smoothstep(.0,.55,sin(u2*PI))) # низкое солнце: рассвет, закат
	var amb := {1:Color("9fc0ea"),2:Color("88b0b4"),3:Color("93a077"),4:Color("b2958a"),5:Color("b4d2f6"),6:Color("7fbce4"),7:Color("3a4a5a"),0:Color("a4c6ea")}[bio] as Color; bio_col = bio_col.lerp(amb, k)
	var gnd := {1:Color("6f6a3c"),2:Color("3f4a2c"),3:Color("45462a"),4:Color("54423a"),5:Color("a9bccd"),6:Color("3f7f98"),7:Color("1c2226"),0:Color("8a8260")}[bio] as Color; gcol = gcol.lerp(gnd, k)
	var grey := bio_col.lerp(Color(.62,.66,.70), smoothstep(.4,1.0,cloud)*.6); var top := grey.lerp(Color("2a3654"), n).lerp(Color("5f6cb4"), low*.62); var hor := grey.lerp(Color.WHITE,.25).lerp(Color("45557a"), n).lerp(c, low*.36); var bot := gcol.lerp(Color("20283a"), n)
	if bio == 5 and n > .5 and cloud < .5: # северное сияние ходит по снегу
		var au := .5+.5*sin(g.S.t*.21); var a2 := (n-.5)*2*(.55+.45*sin(g.S.t*.13+1.0)); moon.light_color = Color("b4c4e8").lerp(Color("5cf0b0").lerp(Color("a07cf0"),au),a2*.75); top = top.lerp(Color("2a8a6a").lerp(Color("5a3a9a"),au),a2*.5)
	else: moon.light_color = Color("b4c4e8")
	var se := lerpf(.92+.22*cloud, .85, n)*(1-.35*hush)*(1+1.5*n*(1-n))*(1.0+.30*low)+flash*1.6; skt -= d
	if snap or skt < 0:
		skt = .25; var q0 := [top,hor,bot,se]
		if skc.is_empty() or snap or absf(skc[3]-se) > .02 or absf(skc[0].r-top.r)+absf(skc[0].b-top.b)+absf(skc[1].r-hor.r)+absf(skc[1].b-hor.b)+absf(skc[2].g-bot.g) > .012: skc = q0; sky.sky_top_color = top; sky.sky_horizon_color = hor; sky.ground_horizon_color = hor.lerp(bot,.6); sky.ground_bottom_color = bot; sky.energy_multiplier = 1.0
	E.ambient_light_energy = se; E.background_energy_multiplier = 1.0
	cavel.visible = bio == 7
	if bio == 7: _cave(p,d)
	elif cid != "": cid = ""; E.background_mode = Environment.BG_SKY; E.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; E.ambient_light_sky_contribution = 1.0; Snd.cave(false); P["dust"].emitting = false
	expo = lerpf(expo, ({1:.86,2:1.10,3:.74,4:.80,5:.74,6:.95,0:.95,7:1.15}[bio])*lerpf(1.0,1.45 if bio != 7 else 1.0,n), k); E.tonemap_exposure = expo*(1.0+.07*mood*(1-n)*(1.0 if bio != 7 else 0.0))
	var fc := hor.lerp(top,.35); E.fog_light_color = fc; fogv = lerpf(fogv, ({"clear":.0009,"cloud":.0018,"fog":.0085}.get(w,.0018)+rain*.0026)*(1.5 if bio == 6 else 1.0)+(.0022 if bio == 3 else 0.0)+(.002 if bio == 4 else 0.0)+hush*.014+(maxf(0.0,dtone[4])*(1.0+low) if nor else 0.0), minf(1,d*.03) if not snap else 1.0); E.fog_density = fogv; E.fog_height = p.y-.2; E.fog_height_density = .02+.05*(1.0 if bio == 3 else 0.0)+.03*n
	E.volumetric_fog_density = .0035+fogv*.8+low*.008+(.004 if bio == 2 else 0.0); E.volumetric_fog_albedo = fc.lerp(Color.WHITE,.45)
	if bio == 7: var T: Array = CAVES[cid]; E.fog_light_color = T[3]; E.fog_light_energy = 1.0; E.fog_density = T[4]*.30; E.fog_height_density = .05; E.fog_height = p.y+.7; E.volumetric_fog_density = T[4]*.42; E.volumetric_fog_albedo = (T[2] as Color).lerp(Color.WHITE,.3)
	# цветокоррекция: тёплые света, холодные тени; у каждого края свой тон
	var tw: Vector3 = [Vector3(1,1,1),Vector3(1.05,.99,.94),Vector3(1.0,1.03,.93),Vector3(1.0,1.0,.88),Vector3(1.03,.98,.95),Vector3(1.01,1.01,1.0),Vector3(.95,1.02,1.06),Vector3(1.05,1.0,.92)][bio]; var tc: Vector3 = [Vector3(.95,1,1.06),Vector3(.93,1.0,1.08),Vector3(.88,1.0,1.06),Vector3(.94,1.0,.95),Vector3(.94,.97,1.08),Vector3(.90,.98,1.10),Vector3(.86,.98,1.12),Vector3(.86,.97,1.14)][bio]
	tw = tw.lerp(Vector3(1.07,1.0,.92),low*.7).lerp(Vector3(1.02,1.0,1.0),n*.6); tc = tc.lerp(Vector3(.90,.96,1.11),n*.6); if bio != 7: tw *= Vector3.ONE.lerp(dtone[0],1-n); tc *= Vector3.ONE.lerp(dtone[1],1-n)
	gr_w = gr_w.lerp(tw,k); gr_c = gr_c.lerp(tc,k)
	_lights(d,p)
	var bq: Dictionary = g.world.info.poi.get("bor",{}); var gl := 0.0; if bq.size() and nor: gl = 1.0-smoothstep(24.0,48.0,Vector2(p.x-bq.x,p.z-bq.z).length())
	if gl > .01: sun.light_energy *= 1-.52*gl; E.ambient_light_energy *= 1-.30*gl; E.volumetric_fog_density += .010*gl # в чёрном бору сумрак и дымка
	if dark > .001: var q_ := 1.0-.965*dark; sun.light_energy *= q_; moon.light_energy *= 1-.93*dark; E.ambient_light_energy *= q_; E.fog_light_energy = q_; E.background_energy_multiplier = 1-.97*dark; E.tonemap_exposure *= 1-.25*dark; set_meta("dk",1)
	elif has_meta("dk"): remove_meta("dk"); E.fog_light_energy = 1.0
	flash = move_toward(flash, 0, d*3.5)
	if storm > .08 and nor:
		bt -= d
		if bt < 0: # сначала зарницы и далёкий гром, потом ближе
			var st := storm; bt = randf_range(5,17)*(2.2-1.2*st); flash = .18+.82*st*st; bolt.rotation = Vector3(randf_range(-1.1,-.7),randf()*TAU,0); get_tree().create_timer(randf_range(.2,1.6)+(1-st)*5.0).timeout.connect(func(): Snd.play("thunder", null, -20+17*st))
	bolt.visible = flash > .05; bolt.light_energy = flash*flash*3.4*(.55+.45*sin(flash*31))
	RenderingServer.global_shader_parameter_set("gsky",Vector4(smoothstep(.45,.95,n)*(1-smoothstep(.35,.8,cloud))*(1-hush) if bio != 7 else 0.0,(1-n) if bio != 7 else 0.0,cloud,.45*sin(g.S.t*.004)));	RenderingServer.global_shader_parameter_set("gwet", wet); RenderingServer.global_shader_parameter_set("gpud", Vector2(pudl,rain) if nor else Vector2.ZERO); RenderingServer.global_shader_parameter_set("gwind", wind); RenderingServer.global_shader_parameter_set("gcloud", clampf(.35+cloud*.5,0,1)*(1-n)*(1-.8*smoothstep(.8,1.0,cloud)))
	var on := {"rain":rain > .10 and nor,"rain2":rain > .32 and nor,"rain3":rain > .02 and nor,"snow":bio == 5 or bio == 6,"ash":bio == 4,"spark":bio in [4,6],"fly":bio in [1,2,3] and n > .6 and rain < .05 and wet < .6,"pollen":bio in [1,2] and n < .4 and rain < .03 and wet < .5,"fluff":bio == 1 and n < .5 and rain < .03 and wet < .4,"moth":bio in [1,2,3] and n > .5 and rain < .05,"petal":bio == 1 and n < .6 and wind > .2 and rain < .3,"gust":nor and bio != 0 and wind > .34,"rays":bio in [1,2,3] and sun.visible and sun.light_energy > .25 and cloud < .8 and rain < .05 and Main.G.part > 0,"leaf":bio in [1,2] and wind > .25,"mist":true,"dust":bio == 7}
	for q in P: P[q].emitting = on[q]; P[q].global_position = Vector3(p.x, p.y+P[q].get_meta("y",.5), p.z-3)
	if rain > .02: _rainy(d)
	_motes(n,f,bio)
	P["snow"].amount_ratio = snowf; P["snow"].speed_scale = lerpf(.85,1.7,snowf); var steam := clampf(wet-rain*2,0,1)*(1-n)*.5; mistv = move_toward(mistv,clampf((.8 if bio in [3,6,7] else .12)+n*.3+(.6 if w == "fog" else 0.0)+steam+hush,0,1),d*.03 if not snap else 9.0); P["mist"].amount_ratio = mistv; P["mist"].get_meta("k").set_shader_parameter("lit",Vector3(fc.r,fc.g,fc.b)*lerpf(.55,1.15,1-n))
	# экран
	var me: Player = g.me; var pm: ShaderMaterial = post.material; pm.set_shader_parameter("hush", hush); pm.set_shader_parameter("gw", gr_w); pm.set_shader_parameter("gc", gr_c); pm.set_shader_parameter("hurt", maxf(g.ui.hurt, clampf(1-me.hp/me.max_hp()*2.6,0,1)*(.6+.25*sin(Time.get_ticks_msec()*.006)))); pm.set_shader_parameter("cold", me.cold); pm.set_shader_parameter("hum", smoothstep(.25,1.0,me.hum)); pm.set_shader_parameter("vig", .26+n*.14)
	# звук
	var in_: float = .45 if me.shelter else 1.0; var sea := clampf(1-(Vector2(p.x,p.z).length()-0)/1.0,0,0); var hs: float = g.world.h(p.x,p.z)
	for a in 8: var v := Vector2.from_angle(a*TAU/8)*28; if g.world.h(p.x+v.x,p.z+v.y) < -1.6: sea = minf(1, sea+.22)
	var riv := 0.0
	for a in 8: var v := Vector2.from_angle(a*TAU/8); if g.world.h(p.x+v.x*7,p.z+v.y*7) < -.2 or g.world.h(p.x+v.x*13,p.z+v.y*13) < -.2: riv += .2
	riv = minf(1,riv)*(1-minf(1,sea*2)) if bio in [1,2,3,5] else 0.0
	Snd.ambient({"amb_wind":(.25+wind*.5)*in_ if not bio in [5,7] else 0.0,"amb_snow":(.45+wind*.35)*in_ if bio in [5,6] else 0.0,"amb_birds":.6*in_*(1-3*rain) if bio in [1,2] and n < .5 and rain < .3 else 0.0,"amb_night":.55*in_ if bio in [1,2] and n >= .5 and rain < .3 else 0.0,"amb_swamp":.65*in_ if bio == 3 else 0.0,"amb_ash":.6 if bio == 4 else 0.0,"amb_deep":.7 if bio in [6,7] else 0.0,"amb_river":riv*.40,"amb_lap":(riv*.55+minf(sea,.35)*.6)*in_*(1-.6*wind),"amb_meadow":.42*in_*(1-3*rain) if bio == 1 and n < .5 and rain < .3 else 0.0,"amb_howlw":(.30*in_+.35*wind) if bio in [5,6] else (.40*storm*in_ if nor else 0.0),"amb_sea":sea*.7*in_ if hs < 9 else sea*.4,"amb_drizzle":.75*in_*smoothstep(0,.10,rain)*(1-smoothstep(.34,.62,rain)) if nor else 0.0,"amb_rain":.80*in_*smoothstep(.20,.50,rain)*(1-.65*smoothstep(.70,1.0,rain))*(.8 if me.cover < 1 else 1.0) if nor else 0.0,"amb_pour":.95*in_*smoothstep(.58,.95,rain) if nor else 0.0,"amb_roof":.95*pow(rain,.6) if nor and me.shelter and rain > .02 else 0.0,"amb_storm":.55*in_*storm*minf(1,rain*1.6) if nor else 0.0,"amb_hush":hush}, d)
	Snd.set_hush(maxf(hush*.96, .55*smoothstep(.6,1.0,me.hum)))
	mt -= d
	if mt < 0 or snap: mt = 1.0; _music(bio, n, p)
var gcol := Color("6f6a3c")
var mood := 0.0            # -1 хмурое место, 1 залитое солнцем: меняется и по земле, и со временем
# у каждого дня свой тон: золотой, ясный, жемчужный, розоватый, синий: [света, тени, насыщенность, облачность, дымка]
const DAYS := [[Vector3(1.03,1.0,.955),Vector3(.98,.99,1.03),.04,.02,.0008],[Vector3(1.0,1.0,1.0),Vector3(.96,1.0,1.05),.08,-.12,-.0004],[Vector3(.99,1.0,1.01),Vector3(1.0,1.0,1.02),-.07,.24,.0014],[Vector3(1.04,.985,.98),Vector3(1.0,.97,1.05),.03,.06,.0006],[Vector3(.98,1.0,1.03),Vector3(.94,.99,1.07),.02,-.04,.0]]
var dtone := []
func _mood(p: Vector3, k: float, n: float, bio: int, d: float) -> void:
	var t: float = game.S.t; var m: float = clampf((game.world.nt(p.x*.021+t*.0011,p.z*.021+3.0)-.5)*2.6,-1,1); if bio == 2: m -= .25
	mood = lerpf(mood,m,k); var D: Array = DAYS[int(hash("%s%d" % [game.S.get("wid","1"),game.day()]) % DAYS.size())]
	if dtone.is_empty(): dtone = D.duplicate()
	var q := 1.0 if k >= 1.0 else minf(1.0,d*.04)
	for i in 5: dtone[i] = dtone[i].lerp(D[i],q) if i < 2 else lerpf(dtone[i],D[i],q)
	var open_ := 0.0 if bio == 7 else (1.0-.6*n)*(1.0-.6*smoothstep(.6,1.0,cloud)); E.adjustment_saturation = 1.10+(.07*mood+dtone[2])*open_; E.adjustment_contrast = 1.03+.03*mood*open_
var cavel: OmniLight3D
func quality() -> void:
	var G: Dictionary = Main.G; vol_fog = G.fog > 0; E.volumetric_fog_enabled = G.fog > 0; E.ssao_enabled = G.ao > 0; E.ssil_enabled = G.gi > 0; E.ssr_enabled = G.refl > 0; E.ssr_max_steps = [24,24,40][G.refl]; E.glow_enabled = G.glow > 0
	sun.shadow_enabled = G.shadow > 0; sun.directional_shadow_max_distance = [40,50,62,80][G.shadow]; sun.directional_shadow_blend_splits = G.shadow >= 2; moon.shadow_enabled = G.shadow >= 2; bolt.shadow_enabled = G.shadow >= 1; sun.light_angular_distance = .55 if G.soft > 0 else 0.0; moon.light_angular_distance = 0.0; lt = 0
	P["rain"].amount = [700,1500,2400][G.part]; P["rain2"].amount = [120,260,420][G.part]; P["rain3"].amount = [180,420,700][G.part]; P["snow"].amount = [420,900,1300][G.part]
# тени от ближайших огней: только у нескольких, чтобы не просела частота кадров
# у каждой пещеры свой цвет темноты: фон, рассеянный свет, фонарь героя, дымка, густота, капли в секунду
const CAVES := {"c1":[Color("2a221a"),1.5,Color("ffd2a0"),Color("1c140c"),.020,.10],"c2":[Color("1e2822"),1.4,Color("d8e8c8"),Color("101810"),.030,.14],"c3":[Color("2a241c"),1.3,Color("ffc890"),Color("1e160c"),.026,.10],"c4":[Color("182630"),1.5,Color("c0e4f0"),Color("0a181c"),.022,.05],"c5":[Color("2c3743"),1.35,Color("e2e8f0"),Color("16222e"),.026,.12],"c6":[Color("162a28"),1.5,Color("b8e8d8"),Color("081a18"),.032,.40],"c7":[Color("2e2620"),1.6,Color("ffdcb4"),Color("1a140e"),.014,.03]}
var cid := ""
var drip := 0.0
func _cave(p: Vector3, d: float) -> void:
	sun.visible = false; moon.visible = false; bolt.visible = false
	var b := ""; var bd := 1e9; for k in game.world.info.caves: var t: Array = game.world.info.caves[k].to; var q := Vector2(p.x-t[0],(p.z-t[1])*.75).length() if (t[1] > 0) == (p.z > 0) else 1e9; if q < bd and _cave_side(k,p): bd = q; b = k
	if b != cid: cid = b; E.background_mode = Environment.BG_COLOR; E.background_color = Color.BLACK; E.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; Snd.cave(true)
	var T: Array = CAVES[cid]; E.ambient_light_color = T[0]; E.ambient_light_energy = T[1]*3.1*(1-.35*hush); var fl := .94+.06*sin(Time.get_ticks_msec()*.0021)*sin(Time.get_ticks_msec()*.0013)
	cavel.light_color = T[2]; cavel.light_energy = 2.8*fl; cavel.light_volumetric_fog_energy = .25; cavel.omni_range = 12.0; cavel.position = p+Vector3(0,3.2,.8); drip -= d*T[5]
	if drip < 0: drip = randf_range(.4,1.6); var a := randf()*TAU; Snd.play("drip",p+Vector3(cos(a),0,sin(a))*randf_range(3,13),-9,.18,30)
func _cave_side(k: String, p: Vector3) -> bool: # комнаты соседних пещер не перекрываются по сетке
	var t: Array = game.world.info.caves[k].to
	if p.z > 0: return (p.x < 905) == (t[0] < 905) and (p.z < 915+(0 if p.x < 905 else 8)) == (t[1] < 950)
	return (p.x < 905) == (t[0] < 905) and (p.z < -895 if t[1] < -850 else (p.z > -905 or p.x > 905))
func _lights(d: float, p: Vector3) -> void:
	lt -= d
	if lt > 0: return
	lt = .4; var L := []; var mx: int = Main.G.lights
	for l in get_tree().get_nodes_in_group("fire"): if l is Light3D and l.is_visible_in_tree(): L.append([l.global_position.distance_to(p),L.size(),l])
	L.sort()
	for i in L.size(): var on: bool = i < mx and L[i][0] < 24; var l: OmniLight3D = L[i][2]; if l.shadow_enabled != on: l.shadow_enabled = on; l.shadow_blur = 1.6; l.shadow_bias = .06; l.omni_shadow_mode = OmniLight3D.SHADOW_CUBE if i == 0 and Main.G.lights > 3 else OmniLight3D.SHADOW_DUAL_PARABOLOID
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

class_name Fx extends Node3D
# частицы, цифры урона, предупреждения атак, снаряды
var game
var pool := {}
func burst(p: Vector3, c: Color, n := 12, sz := .12, sp := 3.0, life := .6, grav := 9.0, glow := false) -> void:
	var g := GPUParticles3D.new(); g.amount = n; g.one_shot = true; g.explosiveness = .95; g.lifetime = life; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 75; m.initial_velocity_min = sp*.4; m.initial_velocity_max = sp; m.gravity = Vector3(0,-grav,0); m.scale_min = .5; m.scale_max = 1.3; m.angular_velocity_min = -300; m.angular_velocity_max = 300; m.color = c
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .2; g.process_material = m; var b := BoxMesh.new(); b.size = Vector3(sz,sz*.6,sz); var k := StandardMaterial3D.new(); k.vertex_color_use_as_albedo = true; k.roughness = .9
	if glow: k.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; k.albedo_color = Color(2,2,2)
	b.material = k; g.draw_pass_1 = b; g.position = p; add_child(g); g.emitting = true; get_tree().create_timer(life+.3).timeout.connect(g.queue_free)
func smoke(p: Vector3, c: Color, r := 1.0, n := 8) -> void:
	var g := GPUParticles3D.new(); g.amount = n; g.one_shot = true; g.explosiveness = .9; g.lifetime = 1.3; var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 85; m.initial_velocity_min = r*.4; m.initial_velocity_max = r*1.5; m.gravity = Vector3(0,.4,0); m.damping_min = 1; m.damping_max = 2; m.scale_min = r*.6; m.scale_max = r*1.5; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = r*.5
	var gr := Gradient.new(); gr.set_color(0, Color(c,.5)); gr.set_color(1, Color(c,0)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt; g.process_material = m; var q := QuadMesh.new(); q.material = puff(); g.draw_pass_1 = q; g.position = p; add_child(g); g.emitting = true; get_tree().create_timer(1.8).timeout.connect(g.queue_free)
static var _puff: StandardMaterial3D
static func puff() -> StandardMaterial3D:
	if _puff == null:
		var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5,.5); g.fill_to = Vector2(.5,0); var r := Gradient.new(); r.set_color(0, Color.WHITE); r.set_color(1, Color(1,1,1,0)); g.gradient = r
		_puff = StandardMaterial3D.new(); _puff.albedo_texture = g; _puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _puff.vertex_color_use_as_albedo = true; _puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; _puff.billboard_keep_scale = true; _puff.proximity_fade_enabled = true; _puff.proximity_fade_distance = 1.6; _puff.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return _puff
func num(p: Vector3, t: String, c: Color, s := 1.0) -> void:
	var l := Label3D.new(); l.text = t; l.modulate = c; l.outline_modulate = Color(0,0,0,.8); l.outline_size = 10; l.font_size = int(44*s); l.pixel_size = .009; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position = p+Vector3(randf_range(-.4,.4),.2,0); add_child(l)
	var tw := create_tween().set_parallel(); tw.tween_property(l, "position:y", l.position.y+1.3, .8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(l, "modulate:a", 0.0, .35).set_delay(.45); tw.tween_property(l, "outline_modulate:a", 0.0, .35).set_delay(.45); tw.chain().tween_callback(l.queue_free)
func ring(p: Vector3, r: float, c: Color, t := .5) -> void:
	var m := _plane(p, r, 3, c); var mt: ShaderMaterial = m.material_override; var tw := create_tween(); tw.tween_method(func(v): mt.set_shader_parameter("p", v), 0.0, 1.0, t); tw.tween_callback(m.queue_free)
func _plane(p: Vector3, r: float, shape: int, c: Color, arc := PI, w := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(r*2, r*2) if w == 0.0 else Vector2(w*2, r); m.mesh = q; var s := ShaderMaterial.new(); s.shader = load("res://shaders/tele.gdshader"); s.set_shader_parameter("col", c); s.set_shader_parameter("shape", shape); s.set_shader_parameter("arc", arc); m.material_override = s; m.position = p+Vector3(0,.12,0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m

# --- атаки врагов: форма 0 дуга, 1 круг, 2 полоса, 3 расходящееся кольцо ---
var teles: Array = []
func tele(a: Array) -> void:
	# [mob, shape, x, z, yaw, r, arc|ширина, delay, dmg, status, видимость]
	var p := Vector3(a[2], game.gy(a[2],a[3]), a[3]); var m: MeshInstance3D = null
	if a[10] > 0:
		var c := Color(1.0,.28,.12,.85) if a[1] != 3 else Color(.7,.85,1,1)
		if a[1] == 2: m = _plane(p+Vector3(sin(a[4]),0,cos(a[4]))*a[5]*.5, a[5], 2, c, 0, a[6])
		else: m = _plane(p, a[5], a[1], c, a[6])
		m.rotation.y = a[4]
	teles.append({"a":a,"t":0.0,"m":m,"hit":false})
func _inside(a: Array, q: Vector3) -> bool:
	var d := Vector2(q.x-a[2], q.z-a[3]); var l := d.length()
	match int(a[1]):
		0: return l < a[5]+.3 and (l < .8 or absf(angle_difference(atan2(d.x,d.y), a[4])) < a[6])
		1: return l < a[5]+.2
		2: var f := Vector2(sin(a[4]),cos(a[4])); var u := d.dot(f); return u > -.5 and u < a[5]+.3 and absf(d.dot(Vector2(f.y,-f.x))) < a[6]+.3
	return false
var projs: Array = []
func proj(a: Array, mine := false) -> void:
	# [mob|pid, x,y,z, угол, скорость, dmg, цвет, статус, жизнь, модель, son, dt]
	var n: Node3D
	if a[10] == "orb":
		n = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .17; s.height = .34; n.mesh = s; var k := StandardMaterial3D.new(); k.shading_mode = 0; k.albedo_color = Color(a[7])*2.2; n.material_override = k; var l := OmniLight3D.new(); l.light_color = Color(a[7]); l.omni_range = 3.5; l.light_energy = 1.6; n.add_child(l)
	else: n = Lib.inst(a[10])
	n.position = Vector3(a[1],a[2],a[3]); n.rotation.y = a[4]; add_child(n); projs.append({"a":a,"n":n,"t":0.0,"mine":mine,"d":Vector3(sin(a[4]),0,cos(a[4]))})
func _process(d: float) -> void:
	var me = game.me
	for i in range(teles.size()-1, -1, -1):
		var e: Dictionary = teles[i]; var a: Array = e.a; e.t += d; var stop: bool = a[0] >= 0 and (not game.mobs.has(int(a[0])) or game.mobs[int(a[0])].stun > 0)
		var k: float = e.t/a[7]
		if e.m: e.m.material_override.set_shader_parameter("p", minf(k,1.0))
		if a[1] == 3 and me and not e.hit:
			var dist := Vector2(me.position.x-a[2], me.position.z-a[3]).length(); var rr: float = k*a[5]
			if absf(dist-rr) < .75: e.hit = me.take_hit(a[8], int(a[0]), a[9], Vector3(a[2],0,a[3]), true)
		if k >= 1.0 or stop:
			if not stop and a[1] != 3:
				if me and _inside(a, me.position): me.take_hit(a[8], int(a[0]), a[9], Vector3(a[2],0,a[3]))
				if a[10] > 0:
					var p := Vector3(a[2], game.gy(a[2],a[3]), a[3])
					if a[1] == 1: smoke(p+Vector3(0,.3,0), Color(.5,.45,.4), a[5]*.55, 10); burst(p, Color(.35,.3,.25), 14, .16, 5.0); Snd.play("slam", p, -4 if a[5] < 3 else 2, .1, 60); game.cam_shake(p, .12*a[5])
			if e.m: e.m.queue_free()
			teles.remove_at(i)
	for i in range(projs.size()-1, -1, -1):
		var e: Dictionary = projs[i]; var a: Array = e.a; e.t += d; var n: Node3D = e.n; n.position += e.d*a[5]*d; var gone: bool = e.t > a[9]
		var y: float = game.gy(n.position.x, n.position.z); n.position.y = lerpf(n.position.y, y+1.0, d*4)
		if e.has("foe") or a[12] == "":
			if me and Vector2(me.position.x-n.position.x, me.position.z-n.position.z).length() < .55: me.take_hit(a[6], int(a[0]), a[8], n.position-e.d*2); gone = true
		elif e.mine:
			for id in game.mobs:
				var m = game.mobs[id]
				if m.dead: continue
				if Vector2(m.position.x-n.position.x, m.position.z-n.position.z).length() < m.def.r+.3: game.me.deal(m, a[6], a[12], a[11], n.position-e.d*3); gone = true; Snd.play("arrow_hit", n.position); break
		if not gone and e.t > .08:
			for j in game.world.near_props(n.position, 2.6):
				var pr: Array = DB.P.get(game.world.ptype(j), [])
				if pr.size() and pr[3] > 0 and Vector2(game.world.px[j*2]-n.position.x, game.world.px[j*2+1]-n.position.z).length() < pr[3]: gone = true; Snd.play("arrow_hit", n.position, -5); break
			if game.wall_at(n.position): gone = true
		if gone: burst(n.position, Color(a[7]) if a[10] == "orb" else Color(.6,.5,.35), 8, .07, 2.5, .4, 6, a[10] == "orb"); n.queue_free(); projs.remove_at(i)

# следы на земле: кольцевой буфер
var pm: MultiMeshInstance3D
var pmi := 0
func print_(p: Vector3, yaw: float, a: float) -> void:
	if pm == null:
		pm = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.instance_count = 220; var q := PlaneMesh.new(); q.size = Vector2(.16,.34); m.mesh = q; pm.multimesh = m; pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pm.custom_aabb = AABB(Vector3(-1100,-50,-1100),Vector3(2200,200,2200)); var s := ShaderMaterial.new(); s.shader = load("res://shaders/print.gdshader"); pm.material_override = s; add_child(pm)
		for i in 220: m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO),Vector3.ZERO))
	var w = game.world; var h: float = w.h(p.x,p.z); var n := Vector3(w.h(p.x-.3,p.z)-w.h(p.x+.3,p.z), .6, w.h(p.x,p.z-.3)-w.h(p.x,p.z+.3)).normalized(); var f := Vector3(sin(yaw),0,cos(yaw)); var r := n.cross(f).normalized(); f = r.cross(n)
	pm.multimesh.set_instance_transform(pmi, Transform3D(Basis(r,n,f), Vector3(p.x,h+.025,p.z))); pm.multimesh.set_instance_color(pmi, Color(0,0,0,a)); pmi = (pmi+1)%220

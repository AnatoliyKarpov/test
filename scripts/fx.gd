class_name Fx extends Node3D
# частицы, цифры урона, предупреждения атак, снаряды
var game
var pool := {}
# материалы частиц живут всё время: иначе видеокарта заново собирает шейдер на каждый всплеск, и игра спотыкается
var mats := {}
static var tsh: Shader
func _bm(c: Color, sp: float, grav: float) -> ParticleProcessMaterial:
	var k := "b%s,%.1f,%.1f" % [c.to_html(),sp,grav]
	if not mats.has(k):
		var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 75; m.initial_velocity_min = sp*.4; m.initial_velocity_max = sp; m.gravity = Vector3(0,-grav,0); m.scale_min = .5; m.scale_max = 1.3; m.angular_velocity_min = -300; m.angular_velocity_max = 300; m.color = c
		m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .2; mats[k] = m
	return mats[k]
func _bx(sz: float, glow: bool) -> BoxMesh:
	var k := "x%.3f%s" % [sz,glow]
	if not mats.has(k):
		var g := "k%s" % glow
		if not mats.has(g):
			var q := StandardMaterial3D.new(); q.vertex_color_use_as_albedo = true; q.roughness = .9
			if glow: q.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; q.albedo_color = Color(2,2,2)
			mats[g] = q
		var b := BoxMesh.new(); b.size = Vector3(sz,sz*.6,sz); b.material = mats[g]; mats[k] = b
	return mats[k]
func burst(p: Vector3, c: Color, n := 12, sz := .12, sp := 3.0, life := .6, grav := 9.0, glow := false) -> void:
	var g := GPUParticles3D.new(); g.amount = n; g.one_shot = true; g.explosiveness = .95; g.lifetime = life; g.process_material = _bm(c,sp,grav); g.draw_pass_1 = _bx(sz,glow); g.position = p; add_child(g); g.emitting = true; get_tree().create_timer(life+.3).timeout.connect(g.queue_free)
func smoke(p: Vector3, c: Color, r := 1.0, n := 8) -> void:
	var k := "s%s,%.2f" % [c.to_html(),r]
	if not mats.has(k):
		var m := ParticleProcessMaterial.new(); m.direction = Vector3.UP; m.spread = 85; m.initial_velocity_min = r*.4; m.initial_velocity_max = r*1.5; m.gravity = Vector3(0,.4,0); m.damping_min = 1; m.damping_max = 2; m.scale_min = r*.6; m.scale_max = r*1.5; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = r*.5
		var gr := Gradient.new(); gr.set_color(0, Color(c,.5)); gr.set_color(1, Color(c,0)); var gt := GradientTexture1D.new(); gt.gradient = gr; m.color_ramp = gt; mats[k] = m
	if not mats.has("sq"): var q := QuadMesh.new(); q.material = puff(); mats["sq"] = q
	var g := GPUParticles3D.new(); g.amount = n; g.one_shot = true; g.explosiveness = .9; g.lifetime = 1.3; g.process_material = mats[k]; g.draw_pass_1 = mats["sq"]; g.position = p; add_child(g); g.emitting = true; get_tree().create_timer(1.8).timeout.connect(g.queue_free)
static var hold := []
func warm(p: Vector3) -> void: # за чёрным экраном показываем видеокарте всё, что встретится в игре
	for gl in [false,true]: burst(p,Color(.4,.5,.3),4,.05,.6,2.0,.2,gl)
	if hold.is_empty(): for q in ["vc","vct","skin","tele","prop"]: hold.append(load("res://shaders/%s.gdshader" % q))
	smoke(p,Color(.5,.5,.5),.4,3); ring(p,.6,Color(1,1,1,.4),.3); num(p,"0123456789-+",Color(1,1,1,.02)); var i := 0
	for t in ["deer","wolf","hare","b_part","boar","husk"]:
		if not DB.M.has(t): continue
		var o := Lib.actor(DB.M[t].get("mdl",t)); add_child(o); o.position = p+Vector3((i-2.5)*.8,-.2,1.0); o.scale = Vector3.ONE*.3; i += 1; get_tree().create_timer(.8).timeout.connect(o.queue_free)
static var _puff: StandardMaterial3D
static func puff() -> StandardMaterial3D:
	if _puff == null:
		var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(.5,.5); g.fill_to = Vector2(.5,0); var r := Gradient.new(); r.set_color(0, Color.WHITE); r.set_color(1, Color(1,1,1,0)); g.gradient = r
		_puff = StandardMaterial3D.new(); _puff.albedo_texture = g; _puff.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; _puff.vertex_color_use_as_albedo = true; _puff.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; _puff.billboard_keep_scale = true; _puff.proximity_fade_enabled = true; _puff.proximity_fade_distance = 1.6; _puff.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return _puff
func num(p: Vector3, t: String, c: Color, s := 1.0) -> void:
	var l := Label3D.new(); l.text = t; l.modulate = c; l.outline_modulate = Color(0,0,0,.8); l.outline_size = 10; l.font_size = 44; l.pixel_size = .009*s; l.billboard = BaseMaterial3D.BILLBOARD_ENABLED; l.no_depth_test = true; l.position = p+Vector3(randf_range(-.4,.4),.2,0); add_child(l)
	var tw := create_tween().set_parallel(); tw.tween_property(l, "position:y", l.position.y+1.3, .8).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC); tw.tween_property(l, "modulate:a", 0.0, .35).set_delay(.45); tw.tween_property(l, "outline_modulate:a", 0.0, .35).set_delay(.45); tw.chain().tween_callback(l.queue_free)
func clods(p: Vector3, v: Vector3, n := 8, c := Color("4e3b2a"), sz := .055) -> void: # комья летят в одну сторону и падают
	var k := "c%s%.2f%.2f%.2f" % [c.to_html(),snappedf(v.x,.5),snappedf(v.y,.5),snappedf(v.z,.5)]
	if not mats.has(k):
		var m := ParticleProcessMaterial.new(); m.direction = v.normalized(); m.spread = 16; m.initial_velocity_min = v.length()*.7; m.initial_velocity_max = v.length()*1.2; m.gravity = Vector3(0,-9.8,0); m.scale_min = .5; m.scale_max = 1.7; m.angular_velocity_min = -200; m.angular_velocity_max = 200; m.color = c; m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE; m.emission_sphere_radius = .10; mats[k] = m
	var g := GPUParticles3D.new(); g.amount = n; g.one_shot = true; g.explosiveness = .96; g.lifetime = .62; g.process_material = mats[k]; g.draw_pass_1 = _bx(sz,false); g.position = p; add_child(g); g.emitting = true; get_tree().create_timer(.95).timeout.connect(g.queue_free)
# --- звук из резонатора: дуги из уплотнённого воздуха; клик расходится веером, зажатие сходится в витой луч ---
static var arcm: ArrayMesh
static var beamm: ArrayMesh
static func _arc() -> ArrayMesh: # дуга стенкой: UV.x вдоль, UV.y по высоте
	if arcm: return arcm
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 28
	for i in n: for q in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]: var u: float = (i+q[0])/float(n); var a := (u-.5)*2.0; st.set_uv(Vector2(u,q[1])); st.set_normal(Vector3(sin(a),0,cos(a))); st.add_vertex(Vector3(a,float(q[1])-.5,0.0))
	arcm = st.commit(); return arcm
static func _beam() -> ArrayMesh:
	if beamm: return beamm
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := 40; var m := 10
	for i in n: for j in m: for q in [[0,0],[1,0],[1,1],[0,0],[1,1],[0,1]]: var u: float = (i+q[0])/float(n); var v: float = (j+q[1])/float(m); st.set_uv(Vector2(v,u)); st.set_normal(Vector3(cos(v*TAU),sin(v*TAU),0)); st.add_vertex(Vector3(cos(v*TAU),sin(v*TAU),u))
	beamm = st.commit(); return beamm
func _smat(kind: int) -> ShaderMaterial: var s := ShaderMaterial.new(); s.shader = load("res://shaders/sonic.gdshader"); s.set_shader_parameter("kind",kind); return s
func sonic(pl, wait: float, strong: bool) -> void:
	await get_tree().create_timer(wait).timeout
	if not is_instance_valid(pl): return
	var W: Dictionary = DB.I.w_reson; var f := Vector3(sin(pl.yaw),0,cos(pl.yaw)); var o: Vector3 = pl.position+Vector3(0,1.12,0)+f*.85; var root := Node3D.new(); root.position = o; root.rotation.y = pl.yaw; add_child(root)
	Snd.play("reson2" if strong else "reson",pl.position,0,.04,60); game.cam_shake(pl.position,.22 if strong else .06)
	var fl := OmniLight3D.new(); fl.light_color = Color("a8f0e2"); fl.light_energy = 2.2 if strong else .9; fl.omni_range = 7; root.add_child(fl); var tw := create_tween().set_parallel(); tw.tween_property(fl,"light_energy",0.0,.7)
	var R: float = W.reach*(1.45 if strong else 1.0); var ar: float = deg_to_rad(W.arc*(.42 if strong else 1.0))*.5
	for i in (5 if not strong else 6): # дуги бегут одна за другой, каждая мягче предыдущей
		var m := MeshInstance3D.new(); m.mesh = _arc(); var mt := _smat(0); m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.custom_aabb = AABB(Vector3(-20,-3,-2),Vector3(40,6,40)); mt.set_shader_parameter("ang",ar); mt.set_shader_parameter("amp",.85-i*.12); mt.set_shader_parameter("r",.2); mt.set_shader_parameter("hgt",1.0); root.add_child(m); m.visible = false
		var dl := i*(.085 if not strong else .07); var T := 1.05 if not strong else .85; tw.tween_callback(m.show).set_delay(dl); tw.tween_method(func(v): mt.set_shader_parameter("r",lerpf(.3,R,v)); mt.set_shader_parameter("p",v),0.0,1.0,T).set_delay(dl).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	if strong:
		var b := MeshInstance3D.new(); b.mesh = _beam(); var bm := _smat(1); b.material_override = bm; b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; b.scale = Vector3(.55,.55,R); root.add_child(b); tw.tween_method(func(v): bm.set_shader_parameter("p",v),0.0,1.0,1.0)
	tw.chain().tween_callback(root.queue_free)
	for k in 3: var gp := pl.position+f*(1.6+k*2.2) as Vector3; gp.y = game.gy(gp.x,gp.z); smoke(gp+Vector3(0,.12,0),Color(.72,.70,.62),.22 if not strong else .34,3) # пыль приподнялась
func ring(p: Vector3, r: float, c: Color, t := .5) -> void:
	var m := _plane(p, r, 3, c); var mt: ShaderMaterial = m.material_override; var tw := create_tween(); tw.tween_method(func(v): mt.set_shader_parameter("p", v), 0.0, 1.0, t); tw.tween_callback(m.queue_free)
func _plane(p: Vector3, r: float, shape: int, c: Color, arc := PI, w := 0.0) -> MeshInstance3D:
	var m := MeshInstance3D.new(); var q := PlaneMesh.new(); q.size = Vector2(r*2, r*2) if w == 0.0 else Vector2(w*2, r); m.mesh = q; var s := ShaderMaterial.new(); if tsh == null: tsh = load("res://shaders/tele.gdshader")
	s.shader = tsh; s.set_shader_parameter("col", c); s.set_shader_parameter("shape", shape); s.set_shader_parameter("arc", arc); m.material_override = s; m.position = p+Vector3(0,.12,0); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(m); return m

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
var stuck: Array = []      # торчащие стрелы: {n, id, t}
var dots: MultiMeshInstance3D
func _ydir(k: String) -> bool: return DB.I.has(k) and DB.I[k].t in ["missile","mat"]
func _orient(e: Dictionary) -> void:
	var v: Vector3 = e.d*e.a[5]+Vector3(0,e.vy,0); var b := Basis.looking_at(-v.normalized(),Vector3.UP); if _ydir(e.am): b = b*Basis(Vector3.RIGHT,PI/2)*(Basis(Vector3.FORWARD,PI/2)*Basis(Vector3.RIGHT,e.t*17) if "tkn" in e.am or DB.I[e.am].t == "mat" else Basis())
	e.n.basis = b.scaled(Vector3.ONE*(.8 if _ydir(e.am) else 1.0))
const NOSTICK := ["f1","f2","f3","f4","f5","fing","hb","cp","sk","eye","lid","brow","lip","jaw","toe","ear","tail","root","twist","wing"]
func _pierce(n: Node3D, m: Node3D, p: Vector3, v: Vector3, y: bool) -> void: # стрела входит в ближайшую кость по линии полёта и живёт вместе с телом
	var sk: Skeleton3D = m.get("skel") if m.get("skel") else (m.pl.skel if m.get("pl") else null)
	if sk == null: var L := m.find_children("*","Skeleton3D",true,false); if L.size(): sk = L[0]
	var par: Node3D = m; var tip := p; var big: float = m.def.r if m.get("def") is Dictionary else .4
	if sk:
		var bd := 1e9; var bb := -1; var G := sk.global_transform
		for i in sk.get_bone_count():
			var nm := sk.get_bone_name(i); if NOSTICK.any(func(k): return nm.begins_with(k)): continue
			var A: Vector3 = (G*sk.get_bone_global_pose(i)).origin; var ch := sk.get_bone_children(i); var B: Vector3 = A
			for c in ch: if not NOSTICK.any(func(k): return sk.get_bone_name(c).begins_with(k)): B = (G*sk.get_bone_global_pose(c)).origin; break
			var core: bool = nm.begins_with("hip") or nm.begins_with("spine") or nm.begins_with("chest") or nm.begins_with("body") or nm.begins_with("neck")
			var q := Geometry3D.get_closest_points_between_segments(p-v*.5,p+v*1.3,A,B); var d := q[0].distance_to(q[1])-(.12 if core else .02)
			if d < bd: bd = d; bb = i; tip = q[1]+v*(.03 if core else .015)
		if bb >= 0: var at := BoneAttachment3D.new(); at.bone_name = sk.get_bone_name(bb); sk.add_child(at); par = at; at.global_transform = G*sk.get_bone_global_pose(bb); at.add_to_group("arr%d" % m.get_instance_id())
	var gb := n.global_basis; n.get_parent().remove_child(n); par.add_child(n); var ln := .0
	if n is MeshInstance3D and n.mesh: var ab: AABB = n.mesh.get_aabb(); ln = ab.end.y if y else ab.end.z
	n.global_transform = Transform3D(gb,tip-v*ln*gb.get_scale().x); burst(tip-v*.1,Color("7a1712"),9,.035,2.6,.35,8)
	var r0 := n.rotation; var tw := n.create_tween(); tw.tween_method(func(k: float): n.rotation = r0+Vector3(sin(k*44.0)*.09*(1-k),cos(k*37.0)*.05*(1-k),0),0.0,1.0,.45) # древко дрожит
	tw.tween_interval(14.0); tw.tween_property(n,"transparency",1.0,1.2); tw.tween_callback((par if par != m else n).queue_free) # и со временем пропадает
	var all := get_tree().get_nodes_in_group("arr%d" % m.get_instance_id()); if all.size() > 5: all[0].queue_free()
func _stick(e: Dictionary, p: Vector3, m = null) -> void:
	Snd.play("arrow_hit",p,0 if m else -6); var D: Dictionary = DB.I.get(e.am,{}); var keep: float = .5 if D.get("t","") == "ammo" else (.85 if D.get("t","") == "missile" else 1.0); var n: Node3D = e.n
	if DB.I.has(e.am) and D.t == "mat": keep = .0; if e.mine: Net.ask("drop",[e.am,1,p.x,p.z,1])
	if e.mine and D.get("t","") == "mat": Net.ask("noise",[p.x,p.z,9.0])
	if keep == 0.0: n.queue_free(); return
	if m: # торчит из зверя, падает рядом
		_pierce(n,m,p,(e.d*e.a[5]+Vector3(0,e.vy,0)).normalized(),_ydir(e.am))
		if e.mine and randf() < keep*.8: var g := Lib.inst(e.a[10],"low"); add_child(g); var q: Vector3 = p-e.d*randf_range(.3,.9); q.y = game.gy(q.x,q.z)+.04; g.position = q; g.rotation = Vector3(0 if not _ydir(e.am) else PI/2,randf()*TAU,0); stuck.append({"n":g,"id":e.am,"t":60.0})
		return
	n.position = p-(e.d*e.a[5]+Vector3(0,e.vy,0)).normalized()*.12
	if e.mine and randf() < keep: stuck.append({"n":n,"id":e.am,"t":60.0})
	else: stuck.append({"n":n,"id":"","t":9.0})
	if stuck.size() > 60: stuck[0].n.queue_free(); stuck.pop_front()
func _shield(n: Node3D, pl, p: Vector3, e: Dictionary) -> void: # приняли на щит: торчит из щита
	var a: Node3D = pl.hand["armL.L"]; if a.get_child_count() == 0: n.queue_free(); return
	var gb := n.global_basis; var c: Node3D = a.get_child(a.get_child_count()-1); n.get_parent().remove_child(n); a.add_child(n); n.name = "arr"; n.global_transform = Transform3D(gb,c.global_position+Vector3(randf_range(-.16,.16),randf_range(-.16,.16),0)-e.d*.42)
	var tw := n.create_tween(); tw.tween_interval(14.0); tw.tween_property(n,"transparency",1.0,1.2); tw.tween_callback(n.queue_free)
func _arrow(e: Dictionary, d: float) -> bool: # летит по дуге; true когда долетела
	var a: Array = e.a; var n: Node3D = e.n; var me = game.me; var steps := maxi(1,int(ceilf(a[5]*d/.3))); var dd := d/steps
	for i in steps:
		e.vy -= 15.0*dd; e.d = (e.d+Vector3(maxf(0,game.env.wind-.85)*.05,0,0)*dd).normalized(); n.position += e.d*a[5]*dd+Vector3(0,e.vy*dd,0); var p := n.position; var g: float = game.gy(p.x,p.z)
		if a[12] == "":
			if me and Vector2(me.position.x-p.x,me.position.z-p.z).length() < .48 and p.y < me.position.y+1.9 and p.y > me.position.y-.3 and me.dead_t <= 0:
				if me.roll_t <= .08: _stick(e,p,me) if not me.block else _shield(n,me,p,e)
				me.take_hit(a[6],int(a[0]),a[8],p-e.d*3); if me.roll_t > .08: continue
				return true
		else:
			for id in game.mobs:
				var m = game.mobs[id]; if m.dead or e.hit.has(id): continue
				if Vector2(m.position.x-p.x,m.position.z-p.z).length() < m.def.r+.26 and p.y > m.position.y-.35 and p.y < m.position.y+(.7 if m.def.ai == "bird" else 1.25+m.def.r*1.7):
					e.hit[id] = 1
					if e.mine:
						var L: float = Vector2(p.x-a[1],p.z-a[3]).length(); me.deal(m,a[6]*(1.0-.3*(e.hit.size()-1)),a[12],a[11],p-e.d*3,a[16] if a[16] != "" else e.am); if m.def.ai != "bird" or true: me.xp("bow",2.0+minf(2.5,L/9.0)+(3.0 if m.def.ai == "bird" and m.fly > .5 else 0.0))
					if e.hit.size() > a[15]: _stick(e,p,m); return true
					Snd.play("arrow_hit",p)
		if p.y <= g+.02: _stick(e,Vector3(p.x,g+.03,p.z)); return true
		if g < -.05 and p.y < .02: game.rip.push(p,.18,-.12); Snd.play("splash",p,-14,.2); n.queue_free(); return true
		if e.t > .03:
			for j in game.world.near_props(p,2.7):
				var t: String = game.world.ptype(j); var pr: Array = DB.P.get(t,[])
				if pr.size() and pr[3] > 0 and (t.begins_with("tree") or p.y-g < pr[3]*1.5) and Vector2(game.world.px[j*2]-p.x,game.world.px[j*2+1]-p.z).length() < pr[3]*(.75 if t.begins_with("tree") else 1.0): _stick(e,p); return true
			if p.y-g < 1.7 and game.world.solid(p) or p.y-g < 2.5 and game.wall_at(p): _stick(e,p); return true
	_orient(e); return e.t > a[9]
func _arc_dots() -> void:
	var me = game.me; var w: Dictionary = me.eqd("r"); var on: bool = Main.G.arc and me.dead_t <= 0 and (me.draw > 0 and w.has("dmg") or me.chg > 0 and w.get("t","") == "missile"); var sp := 0.0
	if on: var am: Dictionary = DB.I.get(me.ammo_id(),{}); var xb: bool = w.has("xb"); sp = (15+17*(clampf(me.draw/.8,.25,1.0) if not xb else 1.0))*am.get("far",1.0)*w.get("far",1.0)*(1.25 if xb else 1.0) if w.t == "bow" else (23.0 if w.heavy else 20.0)*(1.25 if me.chg >= .95 else 1.0)
	if dots == null:
		dots = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.instance_count = 22; var sm := SphereMesh.new(); sm.radius = .045; sm.height = .09; sm.radial_segments = 8; sm.rings = 4; mm.mesh = sm; var k := StandardMaterial3D.new(); k.shading_mode = 0; k.vertex_color_use_as_albedo = true; k.transparency = 1; k.no_depth_test = false; sm.material = k; dots.multimesh = mm; dots.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; dots.custom_aabb = AABB(Vector3(-1200,-60,-1200),Vector3(2400,200,2400)); add_child(dots)
	dots.visible = on; if not on: return
	var q: Array = me.arc_of(sp); var p: Vector3 = q[2]; var u := Vector3(sin(game.aim_yaw()),0,cos(game.aim_yaw())); var vy: float = q[1]; var end := false
	for i in 22:
		if not end: for j in 3: vy -= 15.0*.024; p += (u*q[0]+Vector3(0,vy,0))*.024; if p.y < game.gy(p.x,p.z): end = true
		dots.multimesh.set_instance_transform(i,Transform3D(Basis().scaled(Vector3.ONE*(0.0 if end or i < 2 else 1.0)),p)); dots.multimesh.set_instance_color(i,Color(1,.95,.8,.75*(1-i/24.0)))
func proj(a: Array, mine := false) -> void:
	# [mob|pid, x,y,z, угол, скорость, dmg, цвет, статус, жизнь, модель, son, dt]
	var n: Node3D
	if a[10] == "orb":
		n = MeshInstance3D.new(); var s := SphereMesh.new(); s.radius = .17; s.height = .34; n.mesh = s; var k := StandardMaterial3D.new(); k.shading_mode = 0; k.albedo_color = Color(a[7])*2.2; n.material_override = k; var l := OmniLight3D.new(); l.light_color = Color(a[7]); l.omni_range = 3.5; l.light_energy = 1.6; n.add_child(l)
	else: n = Lib.inst(a[10])
	n.position = Vector3(a[1],a[2],a[3]); n.rotation.y = a[4]; add_child(n); var e := {"a":a,"n":n,"t":0.0,"mine":mine,"d":Vector3(sin(a[4]),0,cos(a[4])),"hit":{}}
	if a.size() > 13: e["vy"] = float(a[13]); e["am"] = a[14]; _orient(e)
	projs.append(e)
func _process(d: float) -> void:
	var me = game.me
	if me: _arc_dots()
	for i in range(stuck.size()-1,-1,-1):
		var q: Dictionary = stuck[i]; q.t -= d
		if not is_instance_valid(q.n): stuck.remove_at(i); continue
		if q.id != "" and me and me.dead_t <= 0 and me.position.distance_to(q.n.position) < 1.5 and me.has_room(q.id): me.add(q.id,1); Snd.play("pickup",null,-8); q.t = -1
		if q.t < 0: q.n.queue_free(); stuck.remove_at(i)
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
		var e: Dictionary = projs[i]; var a: Array = e.a; e.t += d; var n: Node3D = e.n
		if e.has("vy"): if _arrow(e,d): projs.remove_at(i); if e.t > a[9]: n.queue_free()
		if e.has("vy"): continue
		n.position += e.d*a[5]*d; var gone: bool = e.t > a[9]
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
func print_(p: Vector3, yaw: float, a: float, kind := 0, sz := Vector2(.16,.34)) -> void:
	if pm == null:
		pm = MultiMeshInstance3D.new(); var m := MultiMesh.new(); m.transform_format = MultiMesh.TRANSFORM_3D; m.use_colors = true; m.instance_count = 600; var q := PlaneMesh.new(); q.size = Vector2.ONE; m.mesh = q; pm.multimesh = m; pm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pm.custom_aabb = AABB(Vector3(-1100,-50,-1100),Vector3(6000,200,6000)); var s := ShaderMaterial.new(); s.shader = load("res://shaders/print.gdshader"); pm.material_override = s; add_child(pm)
		for i in 600: m.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ZERO),Vector3.ZERO))
	var w = game.world; var h: float = w.h(p.x,p.z); var n := Vector3(w.h(p.x-.3,p.z)-w.h(p.x+.3,p.z), .6, w.h(p.x,p.z-.3)-w.h(p.x,p.z+.3)).normalized(); var f := Vector3(sin(yaw),0,cos(yaw)); var r := n.cross(f).normalized(); f = r.cross(n)
	pm.multimesh.set_instance_transform(pmi, Transform3D(Basis(r*sz.x,n,f*sz.y), Vector3(p.x,h+.025,p.z))); pm.multimesh.set_instance_color(pmi, Color(kind*.1,0,0,a)); pmi = (pmi+1)%600

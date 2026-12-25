class_name Player extends Node3D
var game
var pid := 1
var info := {"name":"","col":Color.WHITE,"trait":"wood"}
var is_me := false
var mdl: Node3D
var ax: Animx
var skel: Skeleton3D
var cloth: SpringBoneSimulator3D
var grip: Grip
var hand := {}
var eqv := ["","","","","",""]   # рука, левая, шлем, тело, ноги, оберег
var anim := "idle"
var yaw := 0.0
var tpos := Vector3.ZERO
var label: Label3D
var lamp: OmniLight3D
var fill: OmniLight3D
# --- только свой игрок ---
var inv: Array = []
var hp := 50.0
var sta := 100.0
var foods: Array = []       # [id, осталось, всего]
var fx := {}                # эффект -> секунды
var skills := {"melee":0.0,"bow":0.0,"gather":0.0,"run":0.0,"craft":0.0}
var cds := {}
var spawn := Vector3(2,0,797)
var dead_t := 0.0
var lock := 0.0             # анимация действия
var hit_t := -1.0
var act := {}
var combo := 0
var combo_t := 0.0
var roll_t := 0.0
var roll_d := Vector3.ZERO
var block := false
var block_t := 0.0
var draw := 0.0
var vel := Vector3.ZERO
var stepd := 0.0
var regen_wait := 0.0
var cold := 0.0
var wet := 0.0
var hum := 0.0
var sit := false
var sleeping := false
var fresh := {} # когда что сделал: свежее разбирается без потерь
var soff := Vector3.ZERO
var strafe := false # идёт боком, глядя на врага
var seat := 0 # id стула или кровати под нами
var power := 0
var power_cd := 0.0
var send_t := 0.0
var queued := false
var tick := 0.0
var warm := false
var shelter := false
var cover := 1.0          # крона над головой: доля дождя, что проходит
var comfort := 0
var stats := {"kills":0,"deaths":0,"dist":0.0,"crafted":0}
const ANIMS := Animx.ACT
var fight_t := 0.0
var sneak := false
var pstate := 0            # 1 щит 2 лук 4 сидит 8 спит 16 мёртв 32 крадётся 64 оглушён
var lean := Vector2.ZERO
var pyaw := 0.0
var trail: Trail
var idle_t := 0.0
var pant: AudioStreamPlayer
var boat := 0
var bv := 0.0
var pas := false
var byaw := 0.0
var blean := 0.0
var bsend := 0.0
var vy := 0.0
var air := false
var flask := 3
var fcd := 0.0
var last_r := -1
var last_l := -1
var hold_i := -1           # любая вещь в руке, не оружие
var hold_id := ""
var chg := 0.0             # замах сильного удара
var hvy := false           # этот удар сильный
var ramp := 0.0            # разгон парных клинков
var reload := 0.0          # взвод арбалета
var burn := 0.0            # сколько ещё гореть
var press_t := 0.0
var firev: Node3D
var stunp := 0.0
func flask_max() -> int:
	var n := 0; for k in DB.story.elites: if game.S.flags.has(k): n += 1
	return mini(8,3+int(ceil(n/2.0)))
func flask_fill() -> void:
	if flask < flask_max(): flask = flask_max(); game.ui.toast("Фляга полна.","skill")
func sip() -> void:
	if dead_t > 0 or roll_t > 0 or fcd > 0 or sleeping: return
	if flask <= 0: game.ui.toast("Фляга пуста. Отдохни у огня."); Snd.play("ui_fail",null,-6); return
	if hp >= max_hp()-1: game.ui.toast("Ты цел."); return
	flask -= 1; fcd = 1.1; queued = false; draw = 0; block = false; fx["heal"] = 1.6; fx["healv"] = (18+max_hp()*.38)/1.6; Snd.play("drink",position); _act("drink",.95); game.ui.dirty = true; game.fx.burst(position+Vector3(0,1.2,0),Color("ffb45a"),14,.05,2.2,.9,-1.5,true)
# ---- лодка ----
var srt := 0.0
var srt_on := 0
var bseat := 0            # место в лодке: 0 гребёт
var rowv := 0.0           # как быстро идут вёсла
func enter_boat(id: int) -> void: Net.ask("crew",[id,true])
func sit_boat(id: int) -> void:
	var b: Dictionary = game.S.builds[id]; boat = id; byaw = b.r*PI/4; bv = 0; vel = Vector3.ZERO; sit = false; draw = 0; block = false; hullp = Vector3(b.x,0,b.z); position = _bpos(b,byaw); Snd.play("step_wood",position,-2)
func on_crew(c: Array) -> void:
	var i := c.find(pid); if i < 0: return
	if i != bseat or not has_meta("bs"): set_meta("bs",1); bseat = i; pas = i != 0; hullp = Vector3(game.S.builds[boat].x,0,game.S.builds[boat].z); game.ui.toast("Ты на вёслах: [WASD] грести, [Shift] быстрее, [E] выйти." if i == 0 else "Ты пассажир. [E] выйти.")
var hullp := Vector3.ZERO # где сама лодка, пока гребём
func _bpos(b: Dictionary, a: float) -> Vector3: var s: Array = DB.B[b.t].seats[bseat]; return (hullp*Vector3(1,0,1)+Vector3(0,.09,0) if bseat == 0 else Vector3(b.x,.09,b.z))+Vector3(sin(a)*s[1]+cos(a)*s[0],0,cos(a)*s[1]-sin(a)*s[0])
func leave_boat() -> void:
	var bp := Vector3.ZERO; var bd := 99.0
	for r in [1.6,2.4,3.4,4.6]:
		for i in 16: var a := i*TAU/16; var p = position+Vector3(sin(a),0,cos(a))*r; var h: float = game.gy(p.x,p.z); var dd: float = r+absf(angle_difference(a,byaw))*.3; if h > -.75 and dd < bd and game.world.slope(p.x,p.z) < 1.0: bd = dd; bp = p
	if bd > 90: game.ui.toast("Подгреби ближе к берегу."); return
	Net.ask("crew",[boat,false]); remove_meta("bs"); bseat = 0
	boat = 0; pas = false; position = Vector3(bp.x,game.gy(bp.x,bp.z),bp.z); vel = Vector3.ZERO; Snd.play("step_water",position)
func _row(d: float, mv: Vector3) -> void:
	if not game.S.builds.has(boat): boat = 0; return
	var bb: Dictionary = game.S.builds[boat]; var D: Dictionary = DB.B[bb.t]
	if pas: # сидим на своём месте, едем вместе с лодкой
		var pb: Dictionary = bb; byaw = lerp_angle(byaw,pb.r*PI/4,minf(1,d*6)); var t := _bpos(pb,byaw); position = position.lerp(t,minf(1,d*8)) if position.distance_to(t) < 9 else t; vel = Vector3.ZERO; bv = 0; yaw = byaw if game.life.fst == 0 else yaw; return
	var f := Vector3(sin(byaw),0,cos(byaw)); var on = mv.length() > .1 and game.life.fst == 0
	if on:
		var w := atan2(mv.x,mv.z); var df := angle_difference(byaw,w); byaw += clampf(df,-1,1)*d*(1.1+.12*absf(bv)); blean = lerpf(blean,clampf(-df,-1,1)*.10*bv/7,minf(1,d*3)); bv = move_toward(bv,(7.4 if Input.is_action_pressed("run") and sta > 2 or game.bot else 5.2)*D.spd*clampf(cos(df)+.25,0,1),d*2.4)
		if Input.is_action_pressed("run"): sta -= d*5; regen_wait = .5
	else: bv = move_toward(bv,0,d*(1.6 if game.life.fst == 0 else 9.0)); blean = lerpf(blean,0,minf(1,d*3))
	var hl: Vector3 = hullp; var stroke := 1.0+.22*sin(rowp*TAU+.4)*clampf(bv/3,0,1); var np := hl+f*bv*stroke*d; var ok := true # лодка идёт толчками, в такт гребкам
	for k in [D.L*.46,.0,-D.L*.42]: if game.world.h(np.x+f.x*k,np.z+f.z*k) > -.38: ok = false
	if np.length() > 1000 and np.length() > hl.length() and (np.z > -300 or absf(np.x) > 1000 or absf(np.z) > 1000 or np.x > 760 and np.z < -735): ok = false; if randf() < d: game.ui.toast("Течение сносит обратно. Дальше только туман.")
	if game.world.on_pier(np.x,np.z) > -8.0 or game.world.on_pier(np.x+f.x*D.L*.42,np.z+f.z*D.L*.42) > -8.0: ok = false
	if ok: hl = np
	else: bv = move_toward(bv,-1.2,d*14); if game.world.h(hl.x-f.x*D.L*.5,hl.z-f.z*D.L*.5) < -.38: hl += f*bv*d
	hullp = hl; position = _bpos(bb,byaw); position.y = .09+sin(Time.get_ticks_msec()*.0011+boat)*.05; vel = Vector3.ZERO; yaw = byaw+PI if game.life.fst == 0 else yaw # гребец сидит спиной к носу и тянет вёсла на себя
	var tr := (1.0 if on else 0.0)*(.55+.075*absf(bv)); rowv = move_toward(rowv,tr if on else (0.0 if absf(fposmod(rowp,1.0)-.5) < .06 else minf(rowv,.5)),d*1.6); rowp += rowv*d
	bow_t -= d; if bow_t < 0 and absf(bv) > .5: bow_t = .045; bow_wave(hl,f,bv,D)
	bsend += d; if bsend > .12: bsend = 0; Net.ask("boat",[boat,hl.x,hl.z,byaw/(PI/4)])
var rowp := .5
var bow_t := 0.0
func bow_wave(c: Vector3, f: Vector3, v: float, D: Dictionary) -> void: # вода расходится от носа в стороны, за кормой только гладкая дорожка
	var s := Vector3(f.z,0,-f.x); var k := clampf(absf(v)/6.0,0,1); var b: Vector3 = c+f*float(D.L)*.40*signf(v)
	for q in [-1,1]: game.rip.push(b+s*q*D.W*.26,.30,.020*k); game.rip.push(c+f*D.L*.12+s*q*D.W*.52,.26,.010*k)
	game.rip.push(b+f*.25*signf(v),.24,.016*k); game.rip.push(c-f*D.L*.36,.42,-.010*k)
	if k > .55 and randf() < .35: for q in [-1,1]: game.fx.clods(Vector3(b.x,.05,b.z)+s*q*D.W*.22,(s*q*1.5+f*.6+Vector3(0,.9,0))*k,3,Color(.80,.89,.92),.020)
const ESLOT := {"ah":32,"ab":33,"al":34,"t":35,"rn":36}
var port_t := 0.0          # когда руна возврата остынет, настоящее время

func setup(g, id: int, inf: Dictionary) -> void:
	game = g; pid = id; info = inf; var nm := "hero_f" if inf.get("sex","m") == "f" else "hero_m"; mdl = Lib.actor(nm); mdl.set_meta("nm",nm); add_child(mdl); ax = Animx.new(); add_child(ax); ax.setup(mdl.get_meta("ap"), mdl); ax.foot.connect(_foot); skel = mdl.find_children("*","Skeleton3D",true,false)[0]
	var t := ShaderMaterial.new(); t.shader = load("res://shaders/vc.gdshader"); t.set_shader_parameter("tint", info.col); tinc = t; t.set_shader_parameter("tint_white", 1.0); for tq in ["tunic","tunic1"]: var tn: MeshInstance3D = mdl.find_child(tq,true,false); if tn: for ti in tn.mesh.get_surface_count(): if tn.mesh.surface_get_material(ti).resource_name == "vc": tn.set_surface_override_material(ti, t)
	if game: trail = Trail.new(); trail.p = self; game.add_child.call_deferred(trail)
	for b in ["hand.R","hand.L","armL.L","chest"]:
		var a := BoneAttachment3D.new(); var bn: String = b if skel.find_bone(b) >= 0 else b.replace(".","_"); a.bone_name = bn; skel.add_child(a); hand[b] = a
	label = Label3D.new(); label.text = info.name; label.position.y = 2.25; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; label.font_size = 36; label.pixel_size = .007; label.outline_size = 9; label.modulate = info.col.lightened(.45); label.no_depth_test = true; add_child(label)
	fill = OmniLight3D.new(); fill.position = Vector3(.5,2.5,2.0); fill.omni_range = 5.5; fill.omni_attenuation = .7; fill.light_color = Color("cfd8ee"); fill.light_specular = .25; fill.light_cull_mask = 2; fill.light_volumetric_fog_energy = 0.0; fill.visible = false; fill.top_level = true; add_child(fill) # мягкий свет только на героя: ночью он не чёрная тень
	lamp = OmniLight3D.new(); lamp.position = Vector3(0,1.9,.5); lamp.visible = false; lamp.shadow_enabled = false; lamp.omni_attenuation = 1.2; lamp.light_volumetric_fog_energy = 1.3; add_child(lamp); lamp.add_to_group("fire")
	if is_me: label.visible = false; inv.resize(37); pant = AudioStreamPlayer.new(); pant.stream = Snd.st("sfx/breath",true); pant.bus = "Sfx"; pant.volume_db = -60; add_child(pant); var al := AudioListener3D.new(); al.position.y = 1.6; add_child(al); al.make_current()
	_cloth(); _vis()
func _bn(b: String) -> String: return b if skel.find_bone(b) >= 0 else b.replace(".","_")
func _cloth() -> void: # подол и плащ живут по-настоящему: инерция, вес, ветер, не проходят сквозь ноги
	var sb := SpringBoneSimulator3D.new(); var C := []; 
	for i in 3: C.append(["cp%da" % i,"cp%dd" % i,.55,.30,2.2,.035])
	if skel.find_bone(_bn("cp0d")) < 0: sb.free(); return
	if skel.find_bone("hb0") >= 0: C.append(["hb0","hb3",.35,.34,3.0,.028])
	sb.setting_count = C.size()
	for i in C.size():
		var c: Array = C[i]; sb.set_root_bone_name(i,c[0]); sb.set_end_bone_name(i,c[1]); sb.set_extend_end_bone(i,true); sb.set_end_bone_length(i,.09 if String(c[0]).begins_with("hb") else .27); sb.set_end_bone_direction(i,SkeletonModifier3D.BONE_DIRECTION_FROM_PARENT)
		sb.set_stiffness(i,c[2]); sb.set_drag(i,c[3]); sb.set_gravity(i,c[4]); sb.set_radius(i,c[5]); sb.set_enable_all_child_collisions(i,true)
	pose = Pose.new(); skel.add_child(pose); pose.build(skel,ax,mdl.get_meta("nm")); var inr := Inert.new(); skel.add_child(inr); inr.build(skel); ax.inert = inr; pose.inert = inr; grip = Grip.new(); skel.add_child(grip); grip.build(skel); skel.add_child(sb); cloth = sb
	for a in ["L","R"]:
		for q in [["legU.",.104,.50],["legL.",.086,.46]]: var k := SpringBoneCollisionCapsule3D.new(); sb.add_child(k); k.bone_name = _bn(q[0]+a); k.radius = q[1]; k.height = q[2]; k.position_offset = Vector3(0,.20,0)
	var hp_ := SpringBoneCollisionCapsule3D.new(); sb.add_child(hp_); hp_.bone_name = "hips"; hp_.radius = .165; hp_.height = .5; hp_.position_offset = Vector3(0,-.03,0)
	var b := SpringBoneCollisionCapsule3D.new(); sb.add_child(b); b.bone_name = "chest"; b.radius = .125; b.height = .42; b.position_offset = Vector3(0,.05,0)
func _exit_tree() -> void: if is_instance_valid(trail): trail.queue_free()

func _held(slot: String, id: String, bone: String, b: Basis, off := Vector3.ZERO) -> void:
	var a: BoneAttachment3D = hand[bone]
	for c in a.get_children(): if c.name.begins_with(slot): c.name = "x"; c.queue_free()
	if id == "": return
	var m := Lib.inst(DB.I[id].m, "low"); m.name = slot; if slot == "b": m.mesh = Lib.bow(DB.I[id].m)[0]
	var r := skel.get_bone_global_rest(skel.find_bone(a.bone_name)); a.add_child(m)
	var pm := Vector3.ZERO; if bone.begins_with("hand"): var sd := bone.right(1); pm = (skel.get_bone_global_rest(skel.find_bone(_bn("fing."+sd))).origin-r.origin)*.80+Vector3(-.026 if sd == "L" else .026,0,.004)
	m.transform = r.affine_inverse()*Transform3D(b, r.origin+off+pm); if slot in ["r","m"]: m.set_meta("base",[r.affine_inverse(),r.origin+off+pm])
func _vis() -> void:
	var r: String = eqv[0]; var l: String = eqv[1]; if HD.is_empty(): HD = JSON.parse_string(FileAccess.get_file_as_string("res://data/hold.json"))
	wc = DB.cls(r,l != ""); wsc = .84 if r.begins_with("w_sword") else .87 if r.begins_with("w_gsw") else 1.0; gnow = Vector2(0,HD["rot"].get(wc,106.0)); glast = Vector2(9,9); var fw := Basis(Vector3.RIGHT, deg_to_rad(gnow.y))
	if DB.I.has(r) and DB.I[r].t == "bow" and not DB.I[r].has("xb"): _held("r","","hand.R",fw); _held("b",r,"hand.L",Basis(Vector3.RIGHT,deg_to_rad(90)))
	else: _held("b","","hand.L",fw); _held("r",r,"hand.R",fw.scaled(Vector3.ONE*wsc))
	if r == "u_fang": _held("m",r,"hand.L",fw)
	else: _held("m","","hand.L",fw)
	if l.begins_with("w_shield"): _held("l","","hand.L",fw); _held("s",l,"armL.L",Basis(Vector3.UP,deg_to_rad(78)).scaled(Vector3.ONE*.82),Vector3(.105,-.13,.02))
	else: _held("s","","armL.L",fw); _held("l",l,"hand.L",Basis(Vector3.RIGHT,deg_to_rad(40)))
	var V := [0,0,0]
	for k in 3: V[k] = int(DB.I[eqv[2+k]].vis) if eqv[2+k] != "" else 0
	var S_ := {"hands":V[1] <= 2 and V[1] != 4,"hair":V[0] == 0,"beard":V[0] != 4,"tail":V[0] != 4,"shirt0":V[1] == 0,"shirt":V[1] in [1,2,3,5],"trs":true,"tunic":V[1] == 0,"tunic1":V[1] == 1,"boots":V[2] == 0,"cape":eqv[5] == "t_cape" and V[1] != 4}
	for k in 3: for i in range(1,6): S_["%s%d" % ["hbl"[k],i]] = i == V[k]
	for k in S_: var q: Node = mdl.find_child(k,true,false); if q: q.visible = S_[k]
	var trs: MeshInstance3D = mdl.find_child("trs",true,false)
	if trs: # под доспехом штаны видны в щелях у пояса и коленей, но не вылезают наружу
		if not has_meta("trsm"): set_meta("trsm",trs.get_surface_override_material(0))
		if V[2] >= 2: var sm: ShaderMaterial = get_meta("trsm").duplicate(); sm.set_shader_parameter("slim",SLIM[V[2]]); trs.set_surface_override_material(0,sm)
		else: trs.set_surface_override_material(0,get_meta("trsm"))
	var lum: float = DB.I[l].lum if l != "" and DB.I[l].t == "light" else 0.0
	lamp.visible = lum > 0; lamp.omni_range = lum; lamp.light_energy = 2.6; lamp.light_color = Color("ffa85a") if l == "w_torch" else Color("e6ffd0"); lamp.shadow_enabled = is_me and lum > 0
const SLIM := [0.0,0.0,.022,.024,.024,.024]
static var HD := {}
var wc := ""; var wsc := 1.0; var gnow := Vector2.ZERO; var glast := Vector2.ZERO; var grl := 0.0; var grz := 9.0
func _slip(d: float) -> void: # вещь скользит и поворачивается в кулаке: древко копья, рукоять секиры
	if not HD["rot"].has(wc): return
	var t := Vector2(0,HD["rot"][wc]); var rate := 14.0; var a := ax.act; var rl := 0.0
	if a != "" and (ax.hold or ax.act_t > .05) and HD["clip"].has(a):
		var c: Array = HD["clip"][a]; var n: int = c[0].size()-1; var u := 0.0 if ax.hold else clampf(1.0-ax.act_t/maxf(.01,ax.act_len),0,1)*n; var i := mini(int(u),n-1); t = Vector2(lerpf(c[0][i],c[0][i+1],u-i),lerpf(c[1][i],c[1][i+1],u-i)); rate = 14.0 if ax.hold else 34.0; if c.size() > 2: rl = lerpf(c[2][i],c[2][i+1],u-i)
	elif pose and HD["set"].has(pose.cls.R) and pose.want.R > .5: var q: Array = HD["set"][pose.cls.R]; t = Vector2(q[0],q[1])
	gnow = gnow.lerp(t,1.0-exp(-d*rate)); grl = lerpf(grl,rl,1.0-exp(-d*rate))
	if (gnow-glast).abs().dot(Vector2(100,1)) < .15 and absf(grl-grz) < .3: return
	glast = gnow; grz = grl
	for bn_ in ["hand.R","hand.L"]:
		for c in hand[bn_].get_children():
			if not String(c.name).left(1) in ["r","m"] or c.name == "x" or not c.has_meta("base"): continue
			var bs: Array = c.get_meta("base"); c.transform = bs[0]*Transform3D(Basis(Vector3.RIGHT,deg_to_rad(gnow.y)).scaled(Vector3.ONE*wsc),bs[1]).translated_local(Vector3(0,-gnow.x/wsc,0))*Transform3D(Basis(Vector3.UP,deg_to_rad(grl)),Vector3.ZERO)
var pose: Pose
func _grips() -> void:
	if grip: grip.on = {"R":hand["hand.R"].get_children().any(func(c): return c.name.begins_with("r")),"L":hand["hand.L"].get_children().any(func(c): return String(c.name).left(1) in ["b","m","l"]) or eqv[1].begins_with("w_shield")}
var tinc: ShaderMaterial
func recolor(c: Color) -> void:
	info.col = c; tinc.set_shader_parameter("tint",c); label.modulate = c.lightened(.45)
var rune_on := false
func set_eq(e: Array) -> void: eqv = e; _vis(); _grips()
func flash() -> void:
	var m: ShaderMaterial = mdl.get_meta("mat"); var tw := create_tween(); tw.tween_method(func(v): m.set_shader_parameter("flash", v), .8, 0.0, .25)

# ================= инвентарь =================
func eq(slot: String) -> Dictionary:
	for s in inv: if s and s.get("e",false) and DB.I[s.id].get("slot","") == slot: return s
	return {}
func eqd(slot: String) -> Dictionary: var s := eq(slot); return DB.I[s.id] if s else {}
func count(id: String) -> int:
	var n := 0
	for s in inv: if s and s.id == id: n += s.n
	return n
func has_room(id: String) -> bool:
	for s in inv: if DB.I[id].st > 1 and s and s.id == id and s.n < DB.I[id].st: return true
	if inv.slice(0,32).has(null): return true
	return false
func add(id: String, n: int, q := 1, quiet := false) -> int:
	var st: int = DB.I[id].st; var got := n
	if st > 1:
		for s in inv: if s and s.id == id and s.n < st and n > 0: var k := mini(n, st-s.n); s.n += k; n -= k
	while n > 0:
		var i := inv.find(null); var w: int = game.ui.want if game.ui else -1
		if DB.I[id].t in ["mat","armor","trinket","offer"] : for j in range(8,32): if inv[j] == null: i = j; break
		if w >= 0 and w < 32 and inv[w] == null: i = w; game.ui.want = -1
		if i < 0 or i >= 32: break
		var k := mini(n, st); inv[i] = DB.dec(id,k,q); n -= k
	if got-n > 0 and not quiet: game.ui.toast_item(id, got-n); game.saw(id)
	game.ui.dirty = true; return n
func remove(id: String, n: int) -> int:
	for i in range(31,-1,-1):
		if inv[i] and inv[i].id == id and n > 0:
			var k := mini(n, inv[i].n); inv[i].n -= k; n -= k
			if inv[i].n <= 0: inv[i] = null
	game.ui.dirty = true; upd_eq(); return n
func held() -> Dictionary: # вещь в руке без боевого слота
	if hold_i < 0: return {}
	if inv[hold_i] == null or inv[hold_i].id != hold_id:
		hold_i = -1; for i in 32: if inv[i] and inv[i].id == hold_id: hold_i = i; break
		if hold_i < 0: hold_id = ""; return {}
	return inv[hold_i]
func take_in_hand(i: int) -> void:
	for j in 32: if inv[j] and inv[j].get("e",false) and DB.I[inv[j].id].get("slot","") == "r": inv[j].e = false; last_r = j
	hold_i = i; hold_id = inv[i].id; draw = 0; chg = 0; Snd.play("ui_open",null,-6); upd_eq(); game.ui.dirty = true; game.build_mode(false)
func unhand() -> void: hold_i = -1; hold_id = ""; upd_eq(); game.ui.dirty = true
# цифра или клик по быстрому доступу: берём в руку, второй раз пользуемся
func pick_slot(i: int) -> void:
	var s = inv[i]
	if s == null: 
		if held(): unhand()
		return
	if dead_t > 0: return
	var D: Dictionary = DB.I[s.id]
	if D.has("slot"): use_slot(i); return
	if hold_i == i and held():
		if D.t in ["food","potion","kit","offer"]: use_slot(i); held(); upd_eq()
		else: unhand()
		return
	take_in_hand(i)
	if D.t in ["food","potion","kit"]: game.ui.toast("%s в руке. [ЛКМ] или ещё раз цифру: %s" % [D.n,{"food":"съесть","potion":"выпить","kit":"чинить"}[D.t]])
func use_held() -> void:
	var s := held(); if s.is_empty() or lock > 0: return
	var D: Dictionary = DB.I[s.id]
	if D.t in ["food","potion","kit","offer"]: use_slot(hold_i); held(); upd_eq(); lock = maxf(lock,.35); return
	if D.t in ["mat","ammo"]: # бросить одну штуку: шум отвлекает, камень бьёт
		if sta < 5: return
		yaw = game.aim_yaw(); sta -= 5; var id: String = s.id; s.n -= 1; if s.n <= 0: inv[hold_i] = null
		_act("throw",.5); Snd.play("swing",position,-4); game.ui.dirty = true; held(); upd_eq()
		get_tree().create_timer(.24).timeout.connect(func(): _loose(id,(7.0 if id in ["i_stone","i_flint"] else 1.0),14.0,0.0,1.0)); lock = .55
func upd_eq() -> void:
	var e := []
	for k in ["r","l","ah","ab","al","t"]: e.append(eq(k).get("id",""))
	if e[0] != "": hold_i = -1; hold_id = ""
	elif held(): e[0] = hold_id
	if e != eqv: Net.all("eq", [pid]+e) if Net.is_host() else Net.ask("eq", e); set_eq(e)
func use_slot(i: int) -> void:
	var s = inv[i]
	if s == null or dead_t > 0: return
	var d: Dictionary = DB.I[s.id]
	match d.t:
		"food": eat(i)
		"potion": drink(i)
		"live": # забить на месте
			var L: Array = DB.roll(DB.M[{"hare":"hare","bird":"b_part","boar":"boar"}[d.kd]].drop); s.n -= 1
			if s.n <= 0: inv[i] = null
			for e in L: Net.ask("drop",[e[0],e[1],position.x,position.z,1])
			_act("gather",.7); Snd.play("hit_flesh",position,-4); game.ui.dirty = true
		"offer":
			var j: int = game.world.near_static(position, 6.0)
			game.ui.toast("Это нужно положить на алтарь." if j < 0 or game.world.statics[j][4] != "altar" else "Нажми [E] у алтаря.")
		_:
			if d.t == "kit": use_kit(i); return
			if d.has("slot") and broken(s): game.ui.toast("Сломано. Почини у станка или ремнабором."); Snd.play("ui_fail",null,-4); return
			if ESLOT.has(d.get("slot","")): wear(i); return
			if d.has("slot"):
				var on: bool = not s.get("e",false)
				if d.slot == "r" and on: for j in 32: if inv[j] and inv[j].get("e",false) and DB.I[inv[j].id].get("slot","") == "r": last_r = j
				for q in inv: if q and q.get("e",false) and DB.I[q.id].get("slot","") == d.slot: q.e = false
				if on: # лук держат двумя руками: щит и факел убираем, потом возвращаем сами
					if d.slot == "r":
						if d.t in ["bow","rod"] or d.has("two"):
							for j in 36: if inv[j] and inv[j].get("e",false) and DB.I[inv[j].id].get("slot","") == "l": inv[j].e = false; last_l = j
						elif last_l >= 0 and inv[last_l] and DB.I[inv[last_l].id].get("slot","") == "l" and not broken(inv[last_l]) and not eq("l"): inv[last_l].e = true; last_l = -1
						else: last_l = -1
					elif d.slot == "l":
						last_l = -1; for q in inv: if q and q.get("e",false) and (DB.I[q.id].t in ["bow","rod"] or DB.I[q.id].has("two")): q.e = false
				s.e = on; draw = 0; chg = 0; ramp = 0; block = false; if on and d.slot == "r": hold_i = -1; hold_id = ""
				reload = 0.0; Snd.play("ui_open", null, -4); upd_eq(); game.ui.dirty = true; game.build_mode(eqd("r").get("t","") == "hammer")
func broken(s) -> bool: return DB.mdur(s) > 0 and DB.dur(s) <= 0
func wear(i: int) -> void:
	var s = inv[i]
	if s == null: return
	if i >= 32:
		var j := -1
		for k in range(8,32): if inv[k] == null: j = k; break
		if j < 0: j = inv.slice(0,32).find(null)
		if j < 0: game.ui.toast("Нет места в сумке."); return
		inv[j] = s; s.e = false; inv[i] = null
	else:
		var k: int = ESLOT[DB.I[s.id].slot]; var o = inv[k]; if o: o.e = false
		inv[k] = s; s.e = true; inv[i] = o
	Snd.play("equip", null, -3); upd_eq(); game.ui.dirty = true
func worn() -> Array: return inv.filter(func(s): return s and s.get("e",false) and DB.mdur(s) > 0)
func hurt_item(s, n: int) -> void:
	if not s or DB.mdur(s) <= 0 or game.god: return
	var o := float(DB.dur(s))/DB.mdur(s); s["d"] = maxi(0, DB.dur(s)-n); var v := float(s.d)/DB.mdur(s)
	if o > .15 and v <= .15 and v > 0: game.ui.toast("%s: скоро сломается" % DB.nm(s.id)); Snd.play("creak", null, -8)
	if s.d <= 0:
		Snd.play("snap", position, 2); game.ui.toast("%s: сломано!" % DB.nm(s.id)); game.fx.burst(position+Vector3(0,1.2,0), Color("a08a6a"), 12, .07, 4); var i := inv.find(s)
		if i >= 32: wear(i)
		s.e = false
		upd_eq(); if DB.I[s.id].slot == "r": draw = 0
	game.ui.dirty = true
func pick_anim() -> void: # подбор на ходу не останавливает: руки берут, ноги идут
	var w := vel.length() < 1.0; lock = .30 if w else .10; ax.play("gather",.55 if w else .45,w); idle_t = 0; send(ANIMS.find("gather"),.5)
func use_kit(i: int) -> void: game.ui.soc.fix(i)
func kit_fix(k: int, i: int) -> bool: # набор чинит ту вещь, которую выбрали
	var b = inv[i]; if inv[k] == null or b == null or DB.mdur(b) <= 0 or DB.dur(b) >= DB.mdur(b): return false
	b["d"] = mini(DB.mdur(b), DB.dur(b)+int(DB.mdur(b)*.5)); inv[k].n -= 1; if inv[k].n <= 0: inv[k] = null
	Snd.play("repair", position); _act("build", .9); game.ui.toast("%s: починено" % DB.nm(b.id), "skill"); upd_eq(); game.ui.dirty = true; return true
func emote(a: String, t: float) -> void: # жест не держит на месте: пошёл дальше, и он прервался
	if lock > 0 or roll_t > 0 or dead_t > 0 or boat != 0: return
	var w: bool = a in Animx.WHOLE and vel.length() < .6; ax.play(a,t,w); idle_t = 0; fight_t = 0; send(ANIMS.find(a),t)
func eat(i: int) -> void:
	var s: Dictionary = inv[i]; var d: Dictionary = DB.I[s.id]
	for f in foods:
		if f[0] == s.id:
			if f[1] > f[2]*.5: game.ui.toast("Ты ещё сыт этим."); return
			foods.erase(f); break
	if foods.size() >= 3:
		foods.sort_custom(func(a,b): return a[1] < b[1])
		if foods[0][1] > foods[0][2]*.5: game.ui.toast("Больше не лезет."); return
		foods.pop_front()
	var k := 1.4 if info.trait == "cook" else 1.0
	foods.append([s.id, d.dur*k, d.dur*k]); s.n -= 1; hp = minf(max_hp(), hp+d.hp*.35)
	if s.n <= 0: inv[i] = null
	Snd.play("eat", position); _act("eat", 1.0); game.ui.dirty = true
func drink(i: int) -> void:
	var s: Dictionary = inv[i]; var d: Dictionary = DB.I[s.id]
	if cds.get(d.fx, 0.0) > 0: game.ui.toast("Ещё рано. Подожди %d с." % ceil(cds[d.fx])); return
	cds[d.fx] = d.cd
	match d.fx:
		"heal": fx["heal"] = 5.0; fx["healv"] = d.v/5.0
		"stam": sta = max_sta(); fx["breath"] = 30.0
		"warm": fx["warmp"] = d.v; cold = 0
		"anti": fx.erase("poison"); fx["anti"] = d.v
		"nohum": fx["nohum"] = d.v; hum = 0
	s.n -= 1
	if s.n <= 0: inv[i] = null
	Snd.play("drink", position); _act("drink", 1.0); game.ui.dirty = true
var cmf := 0               # уют места, где отдыхал в последний раз
func cozy() -> int: return mini(maxi(0,cmf-2)*2,30) # обжитой дом прибавляет здоровья, пока держится бодрость
func max_hp() -> float:
	var v = 50.0 + eqd("t").get("php",0.0) + (cozy() if fx.has("rested") else 0)
	for f in foods: v += DB.I[f[0]].hp*(.4+.6*clampf(f[1]/f[2]*1.6,0,1))
	return v
func max_sta() -> float:
	var v = 80.0 + eqd("t").get("psta",0.0)
	for f in foods: v += DB.I[f[0]].sta*(.4+.6*clampf(f[1]/f[2]*1.6,0,1))
	return v
func armor() -> float:
	var v := 0.0
	for k in ["ah","ab","al"]: var s := eq(k); if s: v += DB.I[s.id].ar*(1+.12*(s.q-1))
	return v*(1.12 if set_n() > 0 else 1.0)
func set_n() -> int: var a: int = eqd("ah").get("set",0); return a if a > 0 and eqd("ab").get("set",0) == a and eqd("al").get("set",0) == a else 0
func res(k: String) -> float:
	var v: float = eqd("t").get(k,0.0)
	for q in ["ah","ab","al"]: v += eqd(q).get(k,0.0)
	return v
func skill(k: String) -> float: return floorf(sqrt(skills[k]/3.0))
func xp(k: String, v: float) -> void:
	var a := skill(k); skills[k] = maxf(skills[k]+v, a*a*3.0 if v < 0 else 0.0)
	if skill(k) > a: game.ui.toast("%s: %d" % [DB.SK[k], skill(k)], "skill"); Snd.play("skill", null, -6)

# ================= бой =================
func _act(a: String, t: float, sp := 0.0) -> void:
	lock = t; ax.play(a, t*1.15, a in Animx.WHOLE); idle_t = 0; send(ANIMS.find(a), t*1.15)
func rw_t() -> String: return eqd("r").get("t","")
func voice(n: String, db := 0.0) -> void: Snd.play(("f_" if info.get("sex","m") == "f" else "")+n,position,db)
func dig(k: int) -> void: # лопата: -1 копает, 1 насыпает, с Shift ровняет по уровню ног
	var o := Vector3(game.aim.x-position.x,0,game.aim.z-position.z); o = o.limit_length(2.6); var p := position+o; if o.length() > .2: yaw = atan2(o.x,o.z)
	var lv: bool = Input.is_action_pressed("run"); var why: String = game.land.can_dig(p); lock = .55
	if why != "": game.ui.toast(why); Snd.play("ui_fail",null,-8); return
	if sta < 5: game.ui.pulse_sta(); return
	if k > 0 and not lv and not game.god and count("i_soil") < 1: game.ui.toast("Нет земли. Сначала накопай."); Snd.play("ui_fail",null,-8); return
	var tm := .95 if k < 0 or lv else .72; sta -= 6; regen_wait = .6; _act("dig" if k < 0 or lv else "fill",tm); lock = tm; fight_t = 0; _soil(tm*1.15,k < 0 or lv)
	get_tree().create_timer(tm*1.15*(.47 if k < 0 or lv else .62)).timeout.connect(func():
		if not is_inside_tree() or dead_t > 0: return
		Net.ask("dig",[p.x,p.z,.30*k,position.y if lv else 9999.0])
		if not lv and k > 0: remove("i_soil",1)
		elif not lv: add("i_soil",1)
		xp("gather",.4))
# комок земли на лопате: появляется, когда штык поддел, и слетает на броске
func _soil(t: float, up: bool) -> void:
	var sh: Node3D = null
	for c in hand["hand.R"].get_children(): if String(c.name).begins_with("r") and c is MeshInstance3D: sh = c
	if sh == null: return
	if up: Snd.play("dig",position,-7,.1); get_tree().create_timer(t*.30).timeout.connect(func(): if is_instance_valid(sh): Snd.play("dig",position,-4,.1); game.fx.burst(sh.global_transform*Vector3(0,1.15,0),Color("4e3b2a"),7,.05,1.6,.45,11))
	var on := func(): if is_instance_valid(sh): var m := Lib.inst("i_soil","low"); m.name = "soil"; sh.add_child(m); m.transform = Transform3D(Basis(Vector3.RIGHT,-PI/2).scaled(Vector3(.62,.55,.75)),Vector3(0,.98,-.035))
	var off := func():
		if not is_instance_valid(sh): return
		var m := sh.get_node_or_null("soil"); if m == null: return
		var q := (m as Node3D).global_position; m.queue_free(); var f := Vector3(sin(yaw),0,cos(yaw)); game.fx.clods(q,(f.rotated(Vector3.UP,1.15)*2.6+Vector3(0,1.7,0)) if up else (f*.5+Vector3(0,-.3,0)),9); Snd.play("step_dirt",q,-4,.15)
	if up: get_tree().create_timer(t*.50).timeout.connect(on)
	else: on.call()
	get_tree().create_timer(t*(.72 if up else .58)).timeout.connect(off)
func mow() -> void: # коса: широкий мах справа налево, трава ложится полосой
	if sta < 6: game.ui.pulse_sta(); lock = .25; return
	yaw = game.aim_yaw(); sta -= 7; regen_wait = .6; var tm := .85; _act("mow",tm); lock = tm; fight_t = 0; Snd.play("mow",position,-3,.08); var n := 0
	for c in Land.mown(position,yaw): if not game.S.get("mow",{}).has(str(c)) and game.land.grassy(c): n += 1
	get_tree().create_timer(tm*1.15*.42).timeout.connect(func():
		if not is_inside_tree() or dead_t > 0: return
		if n == 0: return
		Net.ask("mow",[snappedf(position.x,.01),snappedf(position.z,.01),snappedf(yaw,.01)]); xp("gather",.2); if randf() < n*.055: add("i_fiber",1))
func attack() -> void:
	if lock > 0 or roll_t > 0: 
		if lock < .28: queued = true
		return
	var s := eq("r"); var w: Dictionary = DB.I[s.id] if s else {"dmg":5.0,"dt":"blunt","spd":.5,"reach":1.8,"arc":90.0,"sta":5.0,"an":"swing","t":"weapon","axe":0,"pick":0}
	sit = false
	if held(): use_held(); return
	if w.t == "rod": lock = .25; game.life.cast_rod(); return
	if w.t == "shovel": dig(-1); return
	if w.t == "scythe": mow(); return
	if w.t == "missile": _missile(s,w); return
	if w.t == "throw":
		if sta < 8: return
		yaw = game.aim_yaw(); s.n -= 1; sta -= 8; if s.n <= 0: inv[inv.find(s)] = null
		upd_eq(); game.ui.dirty = true; _act("throw", .5); Snd.play("swing", position); var tp: Vector3 = game.aim; var dv := tp-position; dv.y = 0; dv = dv.limit_length(13); Net.ask("bomb", [position.x, position.z, position.x+dv.x, position.z+dv.z]); return
	if w.t != "weapon": return
	if w.has("ammo"):
		var need := 3 if hvy else 1
		if s.get("ch",0) < need:
			if remove(w.ammo, 1) > 0:
				if hvy and s.get("ch",0) > 0: hvy = false; need = 1 # на луч не хватает: выйдет обычная волна
				else: game.ui.toast("Резонатор разряжен. Нужна батарея."); Snd.play("ui_fail"); lock = .3; return
			else: s["ch"] = s.get("ch",0)+int(w.per); game.ui.toast("Новая батарея: %d зарядов" % s.ch); Snd.play("equip",position,-4)
		s.ch -= need; game.ui.dirty = true
	if sta < w.sta*.6: game.ui.pulse_sta(); lock = .25; return
	sta -= w.sta; regen_wait = .8; combo = (combo+1)%3 if combo_t > 0 else 0; combo_t = 1.1; yaw = game.aim_yaw()
	fight_t = 6.0; var fin: bool = combo == 2 and w.an in ["swing","stab","great","heavy","dual"]; var id: String = s.id if s else ""; var an: String = "pu%d" % (1+combo%2)
	if id != "": an = "mine" if w.an == "chop" else "rs1" if w.an == "cast" else wc+str(combo+1)
	if tool_aim() == 1 and wc == "ax": an = "ax%d" % (1+combo%2); fin = false
	var tm: float = w.spd*(1.3 if fin else 1.0)
	if w.has("ramp"): tm *= 1.0-.32*ramp
	var mul := 1.6 if fin else 1.0
	if hvy: # сильный удар: у каждого оружия свой
		tm = w.spd*1.35; mul = {"stab":2.1,"swing":1.9,"great":1.8,"heavy":2.1,"dual":2.4,"chop":1.5,"cast":2.6}.get(w.an,1.8); fin = true; sta -= w.sta*.7
		an = "mine" if w.an == "chop" else wc+"4" if id != "" else an
	_act(an, tm); act = {"w":w,"q":s.get("q",1) if s else 1,"mul":mul,"s":s,"hvy":hvy,"fin":fin}; hit_t = tm*.5; if w.an == "cast": game.fx.sonic(self,tm*1.15*.47,hvy)
	else: Snd.play("swing_l" if wgt() < .25 else "swing_m" if wgt() < .6 else "swing_h", position, -1 if fin else -4, .09); trail.start(tm*.22, tm*.72, Color("8fdcff") if w.has("son") else Color(1,.95,.85))
	if w.an != "cast": vel += Vector3(sin(yaw),0,cos(yaw))*((9.5 if w.an == "stab" or "dag" in id else 5.5) if hvy else (4.2 if fin else 2.6))
	hvy = false
func tool_aim() -> int: # 1 дерево 2 камень рядом с прицелом
	for i in game.world.near_props(position+Vector3(sin(game.aim_yaw()),0,cos(game.aim_yaw())), 2.6): var t: String = game.world.ptype(i); if DB.P.has(t): return 1 if DB.P[t][1] == "axe" else 2 if DB.P[t][1] == "pick" else 0
	return 0
func _strike() -> void:
	if wgt() > .6 and act.get("fin",false): var gp := position+Vector3(sin(yaw),0,cos(yaw))*.6; game.fx.smoke(Vector3(gp.x,game.gy(gp.x,gp.z)+.08,gp.z),Color(.5,.45,.38),.35,5); Snd.play("step_dirt",position,-2,.1) # тяжёлый шаг вперёд
	var w: Dictionary = act.w; var f := Vector3(sin(yaw),0,cos(yaw)); var any := false; var base: float = w.dmg*(1+.15*(act.q-1))*act.mul; var hv: bool = act.get("hvy",false); var arc: float = 360.0 if hv and w.an in ["great","swing"] and not "axe" in act.s.get("id","") else (w.arc*.42 if hv and w.an == "cast" else w.arc); var rch: float = w.reach*((1.45 if w.an == "cast" else 1.15) if hv else 1.0)
	var blunt: bool = w.dt == "blunt" and w.get("spd",1.0) > .7
	if hv and blunt: game.fx.ring(position+f*1.4,3.2,Color(1,.9,.7,.8),.35); Snd.play("slam",position,-3); game.cam_shake(position,.3); arc = 200.0; rch += .5
	for id in game.mobs.keys():
		var m = game.mobs[id]
		if m.dead: continue
		var d: Vector3 = m.position-position; d.y = 0; var l := d.length()
		if m.air() < 1.5 and l < rch+m.def.r and (l < m.def.r+.7 or absf(angle_difference(atan2(d.x,d.z), yaw)) < deg_to_rad(arc)*.5+m.def.r/maxf(l,.5)*.5):
			if w.an == "cast" and hv: Net.ask("stun",[m.id,1])
			if blunt and (hv or act.get("fin",false)) and (hv or randf() < .5): Net.ask("stun",[m.id,1])
			deal(m, base*(1+.012*skill("melee")), w.dt, w.get("son",0.0)*act.mul, position); any = true
			if w.dt == "pierce" and w.an == "stab" and not hv: break
	if w.has("ramp"): ramp = minf(1,ramp+.2) if any else 0.0
	if any: hurt_item(act.s, 1); xp("melee", 1.0); Snd.play("hit_flesh", position+f, 0); game.cam_shake(position, .08+.12*wgt()+(.08 if act.get("fin",false) else 0.0)); game.hitstop(.030+.055*wgt()+(.02 if act.get("fin",false) else 0.0)); game.kick(f,(.10+.16*wgt())*(1.5 if act.get("fin",false) else 1.0)); pose.kick = maxf(pose.kick,.25+.35*wgt())
	if w.an == "cast": return
	# ресурсы
	var best := -1; var bs := 9.0
	for i in game.world.near_props(position+f*1.0, 3.4):
		var t: String = game.world.ptype(i)
		if not DB.P.has(t): continue
		var dv := Vector2(game.world.px[i*2]-position.x, game.world.px[i*2+1]-position.z); var l: float = dv.length()-DB.P[t][3]*game.world.pscale(i); var da := absf(angle_difference(atan2(dv.x,dv.y), yaw))
		if l < w.reach-.2 and da < 1.0 and l+da*1.5 < bs: bs = l+da*1.5; best = i
	if best >= 0 and not (any and DB.P[game.world.ptype(best)][1] != "any"):
		var t: String = game.world.ptype(best); var P: Array = DB.P[t]; var tier: int = 9 if P[1] == "any" else (w.axe if P[1] == "axe" else w.pick)
		if tier < P[2]:
			game.ui.toast("Нужен топор получше." if P[1] == "axe" and tier > 0 else ("Нужен топор." if P[1] == "axe" else ("Нужна кирка получше." if tier > 0 else "Нужна кирка."))); Snd.play("hit_metal", position+f, -6)
		else:
			var k := (1.3 if info.trait == "wood" else 1.0)*(1+.02*skill("gather")); Net.ask("phit", [best, base*k*(1.7 if P[1] != "any" else 1.0)]); xp("gather", 1.0); if not any: hurt_item(act.s, 1)
			var pp: Vector3 = game.world.ppos(best); var hp_ := position+f*minf(1.3, position.distance_to(pp))+Vector3(0,1,0)
			if P[1] == "axe": Snd.play("chop", hp_); game.fx.burst(hp_, Color("b8925e"), 9, .1, 3.2)
			elif P[1] == "pick": Snd.play("mine", hp_); game.fx.burst(hp_, Color("9a9c98"), 8, .1, 3.2); game.fx.burst(hp_, Color("ffc070"), 5, .04, 4.5, .3, 9, true)
			else: Snd.play("step_grass", hp_, 4)
			game.cam_shake(position, .08)
	elif not any: game.raid.hit_static(position,f,w,base)
func deal(m, dmg: float, dt: String, son: float, from: Vector3, src := "") -> void:
	var wid: String = src if src != "" else eqv[0]; var W: Dictionary = DB.I.get(wid,{}); var df: int = DB.tier(wid)-m.tr
	if W.has("pen") and df < 0: df = mini(0,df+1) # секиры пробивают защиту
	var tm := DB.tmul(df); if W.has("night") and game.night() > .5: dmg *= 1+W.night
	if W.has("beast") and m.type in Life.CORP: dmg *= 1+W.beast
	if W.has("bleed"): Net.ask("bleed",[m.id,dmg*W.bleed*tm])
	if fx.has("p5"): dmg *= 1.3
	if fx.has("p4"): son += 18
	var k: Dictionary = m.def.get("res",{}); var d: float = dmg*k.get(dt,1.0)+son*k.get("sonic",1.0); var crit: bool = randf() < .06+.004*skill("melee") or m.stun > 0; d *= tm
	if crit: d *= 1.6
	var w: Dictionary = W; var fb := absf(angle_difference(atan2(from.x-m.position.x,from.z-m.position.z),m.yaw)); var un: bool = not m.def.has("boss") and m.st != "chase" and m.aware < .99
	var behind: bool = fb > 2.0 # в спину — только когда и правда зашёл сзади; не заметил — это скрытый удар
	if un and not m.has_meta("bs"):
		var bm: float = w.get("bs",2.2) if w.get("t","") != "bow" else 1.8; if m.def.has("elite"): bm = 1+(bm-1)*.5
		if fx.has("p2"): bm *= 2.0
		if not behind: bm = 1+(bm-1)*.7
		d *= bm; crit = true; m.set_meta("bs",1); game.fx.num(m.position+Vector3(0,2.6,0),("В СПИНУ ×%s" if behind else "СКРЫТЫЙ УДАР ×%s") % str(snappedf(bm,.1)),Color("ffd27a") if behind else Color("a9d3ff"),1.1); Snd.play("snap",m.position,-2); game.hitstop(.09); game.cam_shake(position,.25); xp("melee",3)
	elif w.has("bs") and behind: d *= 1.6; crit = true; game.fx.num(m.position+Vector3(0,2.6,0),"В СПИНУ ×1.6",Color("ffd27a"),.9)
	if m.frac < .5: d *= 1+eqd("t").get("fang",0.0)
	var v: Vector3 = m.position-from; v.y = 0; v = v.normalized(); Net.ask("mhit", [m.id, d, v.x, v.z, crit, df, "bow" if w.get("t","") in ["bow","ammo","missile"] or src != "" else "melee"])
	if W.has("leech"): hp = minf(max_hp(),hp+d*W.leech)
	if df < 0 and not has_meta("weak%d" % m.tr) and not m.def.has("boss"): set_meta("weak%d" % m.tr,1); game.ui.toast("%s почти не берёт. Здесь нужно оружие покрепче: %s." % [DB.nm(wid) if wid != "" else "Кулак",DB.TN[m.tr]],"skill")
func ammo_id() -> String:
	for i in 32: if inv[i] and DB.I[inv[i].id].t == "ammo": return inv[i].id
	return ""
func shoot() -> void:
	var s := eq("r"); var w: Dictionary = DB.I[s.id]; var am := ammo_id()
	if am == "": game.ui.toast("Нет стрел."); draw = 0; return
	var xb: bool = w.has("xb"); var k := clampf(draw/.8, .25, 1.0) if not xb else 1.0; draw = 0
	if sta < 5: game.ui.pulse_sta(); return
	remove(am, 1); sta -= w.sta; regen_wait = .7; yaw = game.aim_yaw(); var dm: float = (w.dmg*(1+.15*(s.get("q",1)-1))+DB.I[am].dmg)*k*(1+.015*skill("bow"))*1.25; Snd.play("bow_shoot", position); lock = .28; fight_t = 6.0; ax.play("bow_rel" if not xb else "xb_rel", .34); send(ANIMS.find("bow_rel" if not xb else "xb_rel"), .34); hurt_item(s, 1)
	if xb: reload = w.spd*(1-.01*skill("bow")); Snd.play("snap",position,-4); vel -= Vector3(sin(yaw),0,cos(yaw))*2.2
	_loose(am, dm, (15+17*k)*DB.I[am].get("far",1.0)*w.get("far",1.0)*(1.25 if xb else 1.0), DB.I[am].get("son",0.0), k, w.get("pierce",0), s.id)
# пускаем снаряд дугой: угол подбирается так, чтобы лечь в точку прицела, если до неё хватает силы
const GRAV := 15.0
func arc_of(sp: float) -> Array: # [скорость по земле, скорость вверх, точка]
	var o := Vector3(position.x+sin(yaw)*.7, position.y+1.25, position.z+cos(yaw)*.7); var t: Vector3 = game.aim3(); var L := maxf(1.0,Vector2(t.x-o.x,t.z-o.z).length()); var dy := t.y-o.y
	var disc := pow(sp,4)-GRAV*(GRAV*L*L+2*dy*sp*sp); var th := deg_to_rad(38.0)
	if disc > 0: th = minf(th, atan((sp*sp-sqrt(disc))/(GRAV*L)))
	return [sp*cos(th),sp*sin(th),o]
func _loose(am: String, dm: float, sp: float, son: float, k: float, prc := 0, wid := "") -> void:
	var q := arc_of(sp); var o: Vector3 = q[2]; var sprd := maxf(0,.05*(1.2-k)*(1-minf(.8,.04*skill("bow")))+(.035 if vel.length() > 2 else 0.0)); var an: float = game.aim_yaw()+randf_range(-sprd,sprd)
	var a := [pid, o.x, o.y, o.z, an, q[0], dm, "ffffff", "", 5.0, "i_arrow_fly" if DB.I[am].t == "ammo" else DB.I[am].m, son, "pierce" if DB.I[am].t != "mat" else "blunt", q[1], am, prc, wid]; game.fx.proj(a, true); Net.ask("arrow", a)
func _missile(s: Dictionary, w: Dictionary) -> void:
	if sta < w.sta*.6: game.ui.pulse_sta(); return
	yaw = game.aim_yaw(); var id: String = s.id; var dm: float = w.dmg*(1+.015*skill("bow"))*(1.5 if hvy else 1.0); sta -= w.sta*(1.6 if hvy else 1.0); regen_wait = .7; s.n -= 1; if s.n <= 0: inv[inv.find(s)] = null
	var sp := (23.0 if w.heavy else 20.0)*(1.25 if hvy else 1.0); hvy = false; fight_t = 6.0; _act("throw", w.spd); Snd.play("swing",position,-2); game.ui.dirty = true
	if s.n <= 0: # берём следующую пачку сами
		for i in 32: if inv[i] and inv[i].id == id: inv[i]["e"] = true; break
	upd_eq(); get_tree().create_timer(w.spd*.42).timeout.connect(func(): if dead_t <= 0: _loose(id,dm,sp,0.0,1.0,0,id))
func take_hit(dmg: float, from: int, st := "", src := Vector3.ZERO, ring := false) -> bool:
	if dead_t > 0 or game.god: return false
	if roll_t > .08: if not ring: game.fx.num(position+Vector3(0,2,0), "мимо", Color(.7,.9,1), .7); if not has_meta("dg"): set_meta("dg",1); xp("run",1.2)
	if roll_t > .08: return true
	if fx.has("p3"): dmg *= .6
	dmg *= game.df("dmg")
	if block and absf(angle_difference(atan2(src.x-position.x, src.z-position.z), yaw)) < 1.5 and not ring:
		var sh := eqd("l"); var bl: float = sh.get("blk", 6.0)*(1+.15*(eq("l").get("q",1)-1))
		if block_t < .24 and sh.has("blk"):
			Snd.play("parry", position); game.fx.burst(position+Vector3(sin(yaw),1.2,cos(yaw)), Color("ffe2a0"), 14, .06, 6, .35, 6, true); game.fx.num(position+Vector3(0,2,0), "ОТБИТО", Color("ffe2a0"), .9); Net.ask("stun", [from]); var pa := "parry" if _blk() == "block" else "block_w_hit"; if pa == "parry": ax.play(pa,.42); set_meta("bre",.4)
			else: pose.kick = .7
			send(ANIMS.find(pa),.42); fight_t = 6.0; hurt_item(eq("l"),1); sta = minf(max_sta(), sta+12); game.hitstop(.08); return true
		sta -= minf(dmg*.45, 30); regen_wait = 1.0; dmg = maxf(0, dmg-bl); Snd.play("block" if not String(eqv[1]).begins_with("w_shield_wood") and not String(eqv[0]).begins_with("w_spear") else "block_w", position); game.cam_shake(position, .15); var ba := "block_hit" if _blk() == "block" else "block_w_hit"; send(ANIMS.find(ba),.34); fight_t = 6.0
		if ba == "block_hit": ax.play(ba,.34); set_meta("bre",.32)
		else: pose.kick = 1.0
		hurt_item(eq("l") if eq("l") else eq("r"), 1+int(dmg/40))
		if sta <= 0: sta = 0; block = false
		if dmg <= 1: return true
	var ar := armor(); dmg = dmg*dmg/(dmg+ar) if ar > 0 else dmg; hp -= dmg; flash(); voice("hurt"); game.ui.hurt = minf(1.0, .35+dmg/max_hp()*1.5); game.cam_shake(position, .25); game.fx.num(position+Vector3(0,2,0), "-%d" % ceil(dmg), Color("ff6a5a")); regen_wait = 1.0
	if st == "poison" and not fx.has("anti"): fx["poison"] = 8.0; fx["poisonv"] = maxf(1.0, dmg*.09)
	if st == "chill" and res("cold") < 1.0 and not fx.has("warmp"): fx["chill"] = 4.0
	if sleeping: sleeping = false
	fight_t = 6.0; for k in ["ah","ab","al"]: if randf() < .7: hurt_item(eq(k), 1)
	var hd := position-src; hd.y = 0; vel += hd.normalized()*minf(5.0,1.5+dmg*.07)
	if lock <= 0 or dmg > max_hp()*.22: _act("hurt" if randf() < .5 else "hurt2", .36)
	if hp <= 0: die()
	return true
func die() -> void:
	if boat != 0: boat = 0
	air = false; vy = 0; hp = 0; dead_t = 7.0; stats.deaths += 1; block = false; draw = 0; sit = false; lock = 0; roll_t = 0; ax.stop(); send(); voice("death"); Snd.sting("st_dread"); var bag := []
	if game.diff == 2: for i in inv.size(): if inv[i] and DB.mdur(inv[i]) > 0: inv[i]["d"] = maxi(1,int(DB.dur(inv[i])*.75)) # суровая сложность: снаряжение помято
	if game.diff > 0: for i in range(8,32): if inv[i] and not inv[i].get("e",false) and DB.I[inv[i].id].t in ["mat","offer"]: bag.append({"id":inv[i].id,"n":inv[i].n,"q":1}); inv[i] = null
	Net.ask("grave", [position.x, position.z, bag, info.name]); fx.clear(); foods = foods.filter(func(f): f[1] *= .6; return f[1] > 30); game.ui.dirty = true; game.ui.death(true)
func respawn() -> void:
	flask = maxi(flask,flask_max()); dead_t = 0; hp = max_hp(); sta = max_sta(); position = spawn; position.y = game.gy(position.x,position.z); cold = 0; hum = 0; burn = 0; ax.go("idle"); game.ui.death(false); Net.ask("reborn", []); fx["safe"] = 6.0; game.cam_snap()
func use_power() -> void:
	if power == 0: return
	if power_cd > 0: game.ui.toast("Отзвук молчит ещё %d с." % ceil(power_cd)); return
	power_cd = 420; Net.ask("power", [power, position.x, position.z]); _act("cheer", 1.1)
func roll_snd() -> void: # кувырок звучит тем, что на герое надето
	var a: String = eqv[3]; var t: int = int(a.get_slice("_",1)) if a.begins_with("b_") else 0; Snd.play("roll_"+("cloth" if t in [0,1] else ("leather" if t == 2 else "metal")),position,-7.0,.10,22)
func roll(dir: Vector3) -> void:
	if roll_t > 0 or (lock > 0 and hit_t > 0) or dead_t > 0: return
	if sta < 12: game.ui.pulse_sta(); return
	sta -= 14*(1-minf(.3,.01*skill("run"))); burn = maxf(0,burn-1.6); chg = 0; regen_wait = .7; roll_d = dir if dir.length() > .1 else Vector3(sin(yaw),0,cos(yaw)); yaw = atan2(roll_d.x, roll_d.z); roll_t = .5; lock = 0; hit_t = -1; draw = 0; block = false; sit = false; ax.play("roll", .58, true); send(ANIMS.find("roll"), .58); game.fx.smoke(position+Vector3(0,.15,0), Color(.5,.46,.38,.6), .5, 6); roll_snd(); if has_meta("dg"): remove_meta("dg")

# ================= такт =================
func _process(d: float) -> void:
	if game == null: return
	if not is_me:
		position = position.lerp(tpos, minf(1, d*14)) if position.distance_to(tpos) < 8 else tpos
		var nv: Vector3 = (position-get_meta("pp", position))/maxf(d,.001); set_meta("pp", position); vel = vel.lerp(nv, minf(1,d*10)); _animate(d); return
	if dead_t > 0:
		dead_t -= d; vel = Vector3.ZERO; _animate(d)
		if dead_t <= 0: respawn()
		send_t += d
		if send_t > .1: send_t = 0; send()
		return
	lock = maxf(0, lock-d); combo_t -= d; fight_t = maxf(0,fight_t-d); power_cd = maxf(0, power_cd-d)
	fcd = maxf(0,fcd-d); for k in cds.keys(): cds[k] -= d; if cds[k] <= 0: cds.erase(k)
	if hit_t > 0: hit_t -= d; if hit_t <= 0: _strike()
	if combo_t < -.6: ramp = 0.0
	var ui: bool = game.ui.modal(); var mv := Vector3.ZERO; stunp = maxf(0,stunp-d); var mus: bool = game.ui.on_bar() # мышь на панели: не бьём
	if not ui and not sleeping and stunp <= 0:
		mv.x = Input.get_axis("left","right"); mv.z = Input.get_axis("up","down"); if game.cyaw != 0.0: mv = mv.rotated(Vector3.UP,game.cyaw)
		if game.bot: mv = game.bot_mv
		if mv.length() > 1: mv = mv.normalized()
	if vel.length() < 1.2: # плитка-сортировщик
		srt += d; if srt > .45:
			srt = 0.0; var on := 0; for id in game._bnear(position,.85): if game.S.builds[id].t == "b_sorter": on = id
			if on != 0 and on != srt_on: game.sort_tile()
			srt_on = on
	if sleeping and not ui and not game.slgo and lock <= 0 and (Input.get_vector("left","right","up","down").length() > .5 or Input.is_action_just_pressed("roll")): sleeping = false; Net.ask("sleep",[false])
	if boat != 0:
		if not ui and (Input.is_action_just_pressed("atk") and rw_t() == "rod"): attack()
		_row(d,mv); pstate = 4|128|1024|(8192 if bseat == 0 else 0)|(4096 if game.life and game.life.fst > 0 else 0); _animate(d); tick += d; if tick > .25: _status(tick); tick = 0
		regen_wait -= d; if regen_wait <= 0: sta = minf(max_sta(),sta+d*17)
		sta = clampf(sta,0,max_sta()); send_t += d; if send_t > .05: send_t = 0; send()
		return
	var rn: bool = (Input.is_action_pressed("run") and not ui or game.bot) and not (reload > 0 and eqd("r").has("xb")) and mv.length() > .1 and sta > 1 and not block and draw <= 0
	var rw := eqd("r"); var bow: bool = rw.get("t","") == "bow"
	if reload > 0 and bow and rw.has("xb"):
		reload -= d; if ax.act != "xb_load" and lock <= 0: ax.play("xb_load",maxf(.4,reload)); send(ANIMS.find("xb_load"),maxf(.4,reload))
		if reload <= 0: Snd.play("bow_draw",position,-2); game.ui.dirty = true
	if not ui and not sleeping and not game.building and stunp <= 0:
		var dn: bool = Input.is_action_pressed("atk") and not mus; var jp: bool = Input.is_action_just_pressed("atk") and not mus
		if bow:
			if dn and lock <= 0 and roll_t <= 0:
				if rw.has("xb"):
					if reload <= 0: draw = .8; fight_t = 6.0; if jp and ammo_id() == "": shoot()
				else:
					if draw == 0: Snd.play("bow_draw", position, -6); ax.play("bow", .8*rw.spd/.55*1.25); send(ANIMS.find("bow"), 1.0); fight_t = 6.0
					draw += d*(.8/rw.spd)*.8
			elif not dn and draw > 0: shoot()
		elif jp: queued = false; chg = 0; press_t = 0; attack()
		elif dn and lock <= 0 and roll_t <= 0:
			press_t += d; queued = false; var wt: String = rw.get("t","")
			if held() or wt in ["rod","throw"]: pass
			elif wt == "shovel": dig(-1)
			elif wt == "scythe": mow()
			elif rw.get("an","") == "chop" or wt == "weapon" and tool_aim() > 0 and rw.get("axe",0)+rw.get("pick",0) > 0 and fight_t < 4.0 or eq("r").is_empty(): attack() # держим: рубим дальше
			elif sta > rw.get("sta",5.0)*.8 or chg > 0: # держим: копим сильный удар
				if chg == 0: if wc == "rs": Snd.hum(self,true)
				if chg == 0 and wc != "rs": Snd.play("bow_draw",position,-12,.1)
				chg = minf(1.0,chg+d*(1.9 if rw.get("spd",.6) < .7 else 1.35)); fight_t = 6.0; if chg >= 1.0 and not has_meta("cg"): set_meta("cg",1); game.fx.burst(position+Vector3(0,1.5,0),Color("ffe2a0"),8,.04,2.4,.35,0,true); Snd.play("ui_pick",null,-6)
		elif not dn and chg > 0:
			var full: bool = chg >= .95; chg = 0; Snd.hum(self,false); if has_meta("cg"): remove_meta("cg")
			hvy = full; attack(); hvy = false
		elif queued and lock <= 0: queued = false; attack()
		if rw.get("t","") == "shovel" and Input.is_action_pressed("blk") and not mus and lock <= 0 and roll_t <= 0: dig(1)
		var bk: bool = Input.is_action_pressed("blk") and not rw.get("t","") in ["shovel","scythe"] and not mus and not bow and lock <= 0 and roll_t <= 0
		if bk and not block: block_t = 0; sit = false; fight_t = 6.0
		if bk: block_t += d
		block = bk
		if Input.is_action_just_pressed("roll"): roll(mv)
	else: if chg > 0: Snd.hum(self,false)
	if ui or sleeping or game.building or stunp > 0: block = false; chg = 0; draw = minf(draw,0.0)
	if mv.length() > .1 and sit: sit = false
	if seat != 0 and (not sit and not sleeping or not game.S.builds.has(seat)): _unseat()
	sneak = Input.is_action_pressed("sneak") and not ui and not rn and draw <= 0 and not block
	# скорость
	var y0: float = game.gy(position.x, position.z); var depth := maxf(0, -y0); var sp := 4.0
	if game.ui.dev.stam and game.ui.dev.ok(): sta = max_sta()
	if rn: sp = 6.7; sta -= d*(3.0 if fx.has("p1") else 8.0)*(1-minf(.6,.015*skill("run")+eqd("t").get("swift",0.0))); regen_wait = maxf(regen_wait, .35); xp("run", Vector2(vel.x,vel.z).length()*d*.018)
	if sneak: sp = 2.1
	if reload > 0 and rw.has("xb"): sp = minf(sp,2.1) # взводит арбалет: на бегу не выйдет
	if block: sp = 2.0
	if draw > 0: sp = 2.2
	if chg > 0: sp = minf(sp,2.6)
	if game.env.pudl > .3 and game.land.pud(position.x,position.z) > .8: sp *= .86 # топко
	if eqd("r").get("an","") in ["great","heavy"]: sp *= .94
	if lock > 0: sp *= .3 if ax.full else (.55 if ax.act in ["eat","drink"] else .45)
	if info.trait == "scout": sp *= 1.1
	if fx.has("p1"): sp *= 1.12
	if fx.has("chill"): sp *= .7
	if hum > .7: sp *= .8
	sp *= 1-clampf(depth*.42, 0, .55)*(1-res("swim")*.8)
	if mv.length() > .1: var gr: float = game.world.h(position.x+mv.x*.8,position.z+mv.z*.8)-game.world.h(position.x-mv.x*.4,position.z-mv.z*.4); sp *= clampf(1.0-gr/1.2*.42,.55,1.12) # в гору тяжелее
	if is_me and game.ui.dev.sp > 1.0: sp *= game.ui.dev.sp
	if game.bot_fast > 0: sp *= game.bot_fast
	if roll_t > 0:
		roll_t -= d; vel = roll_d*.85*(3.6+7.4*sin(clampf(roll_t/.5,0,1)*PI*.62+.35))*(1-clampf(depth*.4,0,.5))
	else: vel = vel.lerp(mv*sp, minf(1, d*((13.0 if mv.length() > .1 else 10.0)-3.2*wgt())))
	var np := position+vel*d; var ny: float = game.gy(np.x, np.z)
	if game.ui.dev.fly: # dev: летим сквозь всё
		var dv_: Dev = game.ui.dev; np = position+mv*(24.0 if Input.is_action_pressed("run") else 12.0)*dv_.sp*d; dv_.alt = clampf(dv_.alt+(float(Input.is_physical_key_pressed(KEY_SPACE))-float(Input.is_physical_key_pressed(KEY_CTRL)))*9.0*d,0.0,40.0); np.y = lerpf(position.y,maxf(0.0,game.gy(np.x,np.z))+dv_.alt,minf(1,d*6)); vel = mv*4.0; air = false; vy = 0; roll_t = 0
	else:
		if ny < -1.35 and ny < y0: # глубоко
			var a := Vector3(np.x, 0, position.z); var b := Vector3(position.x, 0, np.z)
			if game.gy(a.x,a.z) >= -1.35: np = a
			elif game.gy(b.x,b.z) >= -1.35: np = b
			else: np = position
			if randf() < d: game.ui.toast("Течение не пускает дальше.")
		var full_ := np-position; full_.y = 0; var ns := clampi(int(ceilf(full_.length()/.14)),1,14); var cp_ := position
		for si in ns: var q_ := cp_+full_/ns; q_ = game.world.climb(cp_, q_); q_ = game.world.push(q_, .34); q_ = game.step(cp_,game.push_builds(q_, .34)); q_ = game.world.cave_clip(cp_,q_); cp_ = q_
		np.x = cp_.x; np.z = cp_.z
		if not game.S.flags.has("gate") and Vector2(np.x, np.z+850).length() < 104:
			var v := Vector2(np.x, np.z+850).normalized()*104; np.x = v.x; np.z = v.y-850; game.ui.toast("Воздух за вратами не пускает. Пять знаков, пять колоколов.")
		stats.dist += Vector2(np.x-position.x, np.z-position.z).length(); 
		var gnd: float = game.gy(np.x,np.z) # падение с уступов
		if position.y > gnd+.55 or air:
			air = true; vy += 24*d; np.y = position.y-vy*d
			if np.y <= gnd:
				np.y = gnd; air = false; if vy > 5: Snd.play("step_dirt",position,-1); game.fx.smoke(position+Vector3(0,.1,0),Color(.5,.45,.38),.5,8); lock = maxf(lock,.12)
				if vy > 13.5 and not game.god:
					var fd := pow(vy-13.5,1.5)*3.2; hp -= fd; flash(); game.ui.hurt = .5; voice("hurt"); game.fx.num(position+Vector3(0,2,0),"-%d" % ceil(fd),Color("ff6a5a")); game.cam_shake(position,.4); _act("hurt" if randf() < .5 else "hurt2",.5)
					if hp <= 0: die()
				elif vy > 9: game.cam_shake(position,.12); if ax.act == "": ax.play("roll",.5,true)
				vy = 0
		else: vy = 0; np.y = lerpf(position.y, gnd, minf(1, d*16))
	if seat != 0: var sq: Dictionary = game.S.builds[seat]; np = Vector3(sq.x,sq.y,sq.z)+soff; vel = Vector3.ZERO; yaw = sq.r*PI/4; air = false; vy = 0
	var dv := np-position; position = np
	# направление взгляда
	if roll_t <= 0:
		if block or draw > 0 or chg > 0: yaw = lerp_angle(yaw, game.aim_yaw(), minf(1, d*18))
		elif lock > 0 and not ax.act in ["eat","drink"]: pass
		elif mv.length() > .1: yaw = lerp_angle(yaw, atan2(mv.x,mv.z), minf(1, d*13))
	pstate = (1 if block else 0)|(2 if draw > 0 else 0)|(4 if sit else 0)|(8 if sleeping else 0)|(32 if sneak else 0)|(256 if chg > 0 else 0)|(512 if burn > 0 else 0)|((1024 if sit else 2048|(16384 if rugb else 0)) if seat != 0 else 0)|(4096 if game.life and game.life.fst > 0 else 0)|(32768 if fx.has("p2") else 0); _animate(d); tick += d
	var br := clampf(1.0-sta/(max_sta()*.45),0,1) if sta < max_sta()*.45 else 0.0; pant.volume_db = lerpf(pant.volume_db, linear_to_db(maxf(.001,br*.5)), minf(1,d*2))
	if br > .1 and not pant.playing: pant.play()
	elif br <= 0 and pant.volume_db < -45 and pant.playing: pant.stop()
	if tick > .25: _status(tick); tick = 0
	regen_wait -= d
	if regen_wait <= 0 and not (sta <= 0 and rn): sta = minf(max_sta(), sta+d*(17+(9 if fx.has("rested") else 0)+(12 if fx.has("breath") else 0))*(.55 if cold > .5 or wet > .6 and not warm else 1.0)*(.4 if game.hush_on and not game.safe(position) else 1.0)*(.5 if block else 1.0))
	sta = clampf(sta, 0, max_sta()); send_t += d
	if send_t > .05: send_t = 0; send()
var dk := 0; var wasd := false
var rugb := false # лежим на шкуре, а не в кровати
func lie_on(id: int) -> bool: rugb = seat_in(id,true); return rugb
func seat_in(id: int, bed: bool) -> bool:
	var q: Dictionary = game.S.builds[id]
	for k in game.players: var p: Player = game.players[k]; if p != self and p.pstate & 3072 and Vector2(p.position.x-q.x,p.position.z-q.z).length() < .5 and q.t != "b_bench": game.ui.toast("Здесь уже занято."); return false
	soff = Vector3.ZERO; rugb = false
	if q.t == "b_bench": # на скамье двое: садимся на свободную сторону, что ближе
		var sa: float = q.r*PI/4; var sv := Vector3(cos(sa),0,-sin(sa))*.42; var o1 := Vector3(q.x,0,q.z); var L := [sv,-sv]; L.sort_custom(func(a,b): return (o1+a-position*Vector3(1,0,1)).length() < (o1+b-position*Vector3(1,0,1)).length()); soff = L[0]
		for k in game.players: var p2: Player = game.players[k]; if p2 != self and p2.pstate & 3072 and Vector2(p2.position.x-q.x-soff.x,p2.position.z-q.z-soff.z).length() < .4: soff = L[1]
	seat = id; sit = not bed; sleeping = bed; lock = .6 if bed else lock; draw = 0; block = false; vel = Vector3.ZERO; ax.stop(); return true
func _unseat() -> void: # встаём на свободную сторону, а не внутрь мебели
	var q: Dictionary = game.S.builds.get(seat,{}); var bed := pstate & 2048 != 0; seat = 0; sit = false
	if q.is_empty(): return
	var a: float = q.r*PI/4; var f := Vector3(sin(a),0,cos(a)); var s := Vector3(f.z,0,-f.x); var o := Vector3(q.x,position.y,q.z); var best := o; var bd := 1e9
	for e in ([s*.95,s*-.95,f*1.5] if bed else [f*.62,s*.65,s*-.65,f*-.65]):
		var c: Vector3 = o+e; var z: Vector3 = game.push_builds(game.world.push(c,.34),.34); var w := Vector2(z.x-c.x,z.z-c.z).length()+absf(game.gy(c.x,c.z)-o.y)*.5+bd*0.0
		if w < bd-.05: bd = w; best = z
	best.y = game.gy(best.x,best.z); position = best
func _fill(d: float) -> void:
	var n: float = game.night() if game else 0.0; var on: bool = n > .3 and lamp and not lamp.visible or game and game.world.biome(position.x,position.z) == 7; fill.visible = on
	if not on: return
	fill.light_energy = .85*clampf((n-.3)/.4,0,1) if game.world.biome(position.x,position.z) != 7 else .45; fill.global_position = position+Vector3(.8,2.7,2.2).rotated(Vector3.UP,game.cyaw); fill_t -= d
	if fill_t <= 0: fill_t = .7; for m in find_children("*","GeometryInstance3D",true,false): m.layers |= 2
var fill_t := 0.0
func _animate(d: float) -> void:
	if game: _fill(d)
	var dn: bool = dead_t > 0 or pstate & 16 != 0; if dn and not wasd: dk = (int(absf(global_position.x*3+global_position.z*5))+dk+1)%3
	wasd = dn
	var dead := dead_t > 0 or pstate & 16; var hs := Vector2(vel.x,vel.z).length(); var f := Vector3(sin(yaw),0,cos(yaw)); var fwd := vel.dot(f); var side := vel.dot(Vector3(f.z,0,-f.x)); var want := "idle"; var sp := 1.0; var aim_ := (pstate & 3) != 0
	idle_t += d
	if ax.full and ax.act_t > 0 and hs > .7 and (ax.act.begins_with("em_") or ax.act == "cheer"): ax.stop()
	if dead: want = ["death","death2","death3"][dk%3]
	elif pstate & 8: want = "sleep"
	elif pstate & 4: want = "sitc" if pstate & 1024 else "sit"; if pstate & 8192 and not pstate & 4096: want = "row"
	elif hs > .45 and roll_t <= 0:
		idle_t = 0
		if aim_ or strafe or lock > 0 and hs < 3.2: want = ("walk_l" if side > 0 else "walk_r") if absf(side) > absf(fwd)*1.2 else ("walk_b" if fwd < 0 else "walk")
		elif pstate & 32: want = "sneak"
		elif hs < 2.3: want = "walk"
		elif hs < 4.9: want = "jog"
		elif hs < 7.1: want = "run"
		else: want = "sprint"
		sp = clampf(hs/maxf(.3,ax.nat.get(want,1.0)), .6, 2.3)
	elif pstate & 32: want = "sneak"; sp = .0
	elif fight_t > 0: want = "idle_c"
	elif idle_t > 14: want = ["idle2","idle3"][int(idle_t/14)%2] if fmod(idle_t,14.0) < 4.5 else "idle"
	anim = "sneak" if want == "sneak" else "run" if want in ["run","sprint"] else want; ax.go(want, sp)
	# удержание щита и лука
	var bre: float = get_meta("bre",0.0); if bre > 0: set_meta("bre", bre-d)
	var H_ := ""; var it: Dictionary = DB.I.get(eqv[0],{}); var busy: bool = dead or pstate & 12 != 0 or roll_t > 0
	if pstate & 4096: H_ = "" if ax.act == "fish_cast" and ax.act_t >= .1 else "fish"
	elif pstate & 1: H_ = "" if bre > 0 else _blk()
	elif pstate & 2: H_ = ("" if ax.act == "bow" and ax.act_t >= .16 else "bow_hold") if not it.has("xb") else "xb_hold"
	elif pstate & 256: H_ = "chg_"+(wc if wc in ["sw","ax","mc","dg","du","sp","ss","gs","ga","rs"] else "ax")
	elif not busy and boat == 0: H_ = _carry(it, hs)
	if H_ != "" and ax.act != H_:
		if not (H_.begins_with("car_") or H_.begins_with("grd_")) or ax.act == "" or ax.hold or ax.act_t < .10: ax.play(H_, 1.0)
	elif H_ == "" and ax.hold: ax.hold = false; ax.act_t = .1
	_flames(pstate & 512 != 0)
	if dead or pstate & 12 and not pstate & 4096: if ax.act != "": ax.stop()
	var put_: bool = pstate & 12 != 0 and not pstate & 128 and not dead # сидя и во сне оружие убрано
	if get_meta("put",false) != put_:
		set_meta("put",put_); for k in hand: hand[k].visible = not put_
		_grips(); if put_ and grip: grip.on = {"R":false,"L":false}
	if pose: _bear(it,hs,busy or put_)
	if (ax.act == "port") != rune_on: # пока читают руну, в руке она, а не оружие
		rune_on = not rune_on; var e0 := eqv; if rune_on: eqv = e0.duplicate(); eqv[0] = "i_rune"; eqv[1] = ""
		_vis(); _grips(); eqv = e0
	ax.rate = rowv*2.0; ax.tick(d, hs); _slip(d); var hy := (.06 if pstate & 16384 else .5) if pstate & 2048 and not dead else 0.0; if mdl.position.y != hy: mdl.position.y = move_toward(mdl.position.y,hy,d*2.2)
	if dead: mdl.quaternion = mdl.quaternion.slerp(Mob.slope_q(game,global_position,yaw,1.1),minf(1,d*3)); pyaw = yaw; lean = Vector2.ZERO; return # тело ложится по склону
	# наклоны корпуса на поворотах и разгоне
	mdl.rotation.y = lerp_angle(mdl.rotation.y, yaw, minf(1, d*(22 if is_me else 14))); var tr := angle_difference(pyaw, mdl.rotation.y)/maxf(d,.001); pyaw = mdl.rotation.y; var k := clampf(hs/6.0,0,1) if roll_t <= 0 and not dead else 0.0
	var lt := Vector2(clampf(-tr*.038,-.24,.24)*k, clampf((hs-get_meta("ohs",hs))/maxf(d,.001)*.015,-.20,.19)); var h2 := minf(d,.04); lv += ((lt-lean)*(92.0-34.0*wgt())-lv*(9.5-1.5*wgt()))*h2; lean += lv*h2; lean = lean.clamp(Vector2(-.32,-.28),Vector2(.32,.28)); set_meta("ohs", lerpf(get_meta("ohs",hs),hs,minf(1,d*9))); mdl.rotation.z = lean.x; mdl.rotation.x = lean.y
var lv := Vector2.ZERO
const WGT := {"dg":.05,"du":.12,"sw":.3,"ax":.42,"sp":.35,"ss":.45,"mc":.65,"gs":.75,"ga":1.0,"rs":.7,"tl":.35,"lt":.3,"xb":.4}
func wgt() -> float: return WGT.get(wc,0.0) # вес того, что в руках: 0 пусто, 1 секира
func _bear(it: Dictionary, hs: float, off: bool) -> void: # как нести то, что в руках: отдельно правая и левая рука
	var l: String = eqv[1]; var mv := hs > .45; var a := ax.act; var on: bool = a != "" and (ax.hold or ax.act_t > .10); var pas := a.begins_with("car_") or a.begins_with("grd_"); var sh := l.begins_with("w_shield")
	var R := ""; var kr := 0.0; var L := ""; var kl := 0.0; var c := {"ss":"sp"}.get(wc,wc) as String; var fg := fight_t > 0 and (hs < 3.4 or lock > 0); var duo: bool = wc in ["du","dg","gs","ga","sp"]
	if not off:
		if wc != "" and not wc in ["bow","xb"]:
			if on and not pas:
				if a in ["hurt","hurt2","block_hit","parry"]: R = wc+"G"; kr = 1.0; if duo and l == "": L = R; kl = 1.0
				elif a == "roll": R = ("lt" if c in ["gs","ga"] else c)+"W"; kr = 1.0 # в кувырке вещь прижата к боку, а не торчит сквозь грудь
			elif not pas:
				R = wc+"G" if fg else c+("I" if not mv else "W" if hs < 2.7 else "R"); kr = 1.0
				if fg and duo or wc == "du": L = R; kl = 1.0
			if kr > 0 and not pose.sets.has(R+"R"): R = c+"I" if pose.sets.has(c+"IR") else ""; kr = 1.0 if R != "" else 0.0
			if kl > 0 and not pose.sets.has(L+"L"): kl = 0.0
		if sh:
			L = "sh" if mv and not fg else "shg" if fight_t > 0 else "shw"; kl = 1.0
			if on and (a in ["block","block_hit","parry","gather","eat","drink","port","roll"] or a.begins_with("em_")): kl = 0.0 if a != "roll" else 1.0
		elif l != "" and DB.I[l].t == "light": L = "torch"; kl = 1.0 if not on or pas or HD["clip"].has(a) or a in ["roll","hurt","hurt2"] else 0.0
		elif wc == "bow": L = "bow"; kl = 1.0 if not on and (mv or fight_t <= 0) else 0.0
	pose.hold("R",R,kr); pose.hold("L",L,kl); strq = [eqv[0],it,a.begins_with("bow") and a != "bow_rel" and on]
	if not has_meta("stq"): set_meta("stq",1); skel.skeleton_updated.connect(func(): if strq.size(): _string(strq[0],strq[1],strq[2]))
var strq := [] # тетиву рисуем после всех поправок позы: иначе на ходу она отстаёт от руки
var stv := 0.0; var arr: Node3D; var strg: MeshInstance3D
func _string(id: String, it: Dictionary, dr: bool) -> void: # натянутая тетива идёт к правой руке, на ней лежит стрела
	if it.get("t","") != "bow" or it.has("xb"):
		if strg and strg.visible: strg.visible = false; arr.visible = false
		return
	if strg == null:
		strg = MeshInstance3D.new(); strg.mesh = ImmediateMesh.new(); var m := StandardMaterial3D.new(); m.albedo_color = Color("d8cfb4"); m.cull_mode = BaseMaterial3D.CULL_DISABLED; strg.material_override = m; strg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; strg.top_level = true; add_child(strg)
		arr = Lib.inst("i_arrow_fly","low"); arr.top_level = true; add_child(arr)
	var bw: Node3D = null; for c in hand["hand.L"].get_children(): if c.name.begins_with("b"): bw = c
	if bw == null: return
	var hr: Vector3 = hand["hand.R"].global_position; var fg := skel.find_bone(_bn("fing.R")); if fg >= 0: hr = hand["hand.R"].global_transform*(skel.get_bone_rest(fg).origin*.95)
	var bq := Lib.bow(it.m); var tx: Transform3D = bw.global_transform; var up: Vector3 = tx*(bq[1] as Vector3); var dn: Vector3 = tx*(bq[2] as Vector3); var gp := tx*Vector3(0,.03,.02); dr = dr and (ax.act_t < ax.act_len*.45 or ax.hold or ax.act == "bow")
	if not dr: # тетива отпущена: прямая, после выстрела дрожит
		stv = maxf(0.0,stv-get_process_delta_time()*3.2) if ax.act == "bow_rel" or stv < 1.0 else stv; hr = (up+dn)*.5+tx.basis.z.normalized()*(sin(stv*46.0)*.05*stv*stv if stv < 1.0 else 0.0)
	else: stv = .999
	var im: ImmediateMesh = strg.mesh; im.clear_surfaces(); strg.global_transform = Transform3D.IDENTITY; var cd := (get_viewport().get_camera_3d().global_position-gp).normalized() if is_inside_tree() and get_viewport().get_camera_3d() else Vector3.UP
	im.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for q in [[up,hr],[hr,dn]]:
		var n: Vector3 = (q[1]-q[0]).cross(cd).normalized()*.005; for v in [q[0]-n,q[0]+n,q[1]+n,q[0]-n,q[1]+n,q[1]-n]: im.surface_set_normal(cd); im.surface_add_vertex(v)
	im.surface_end(); strg.visible = hand["hand.L"].visible; arr.visible = dr
	var d := (gp-hr).normalized(); if dr and d.length() > .5: arr.global_transform = Transform3D(Basis.looking_at(-d,Vector3.UP if absf(d.y) < .9 else Vector3.RIGHT),hr+d*.36)
func _blk() -> String:
	if String(eqv[1]).begins_with("w_shield"): return "block"
	return "blk_"+{"tl":"ax","lt":"ax","jv":"sw","ss":"sw"}.get(wc,wc) if wc in ["sw","ax","mc","dg","du","sp","gs","ga","tl","lt","jv","ss"] else "block_w"
func _carry(it: Dictionary, hs: float) -> String: # стойка: оружие там, откуда начнётся удар; резонатор и арбалет держат двумя руками всегда
	if hs < .9 and fight_t > 0 and wc in ["sw","ax","mc","dg","du","sp","ss","gs","ga","jv","rs"]: return "grd_"+wc
	return "car_x" if wc == "xb" else "car_r" if wc == "rs" else ""
func _flames(on: bool) -> void:
	if on == (firev != null): return
	if not on: firev.queue_free(); firev = null; return
	firev = Node3D.new(); add_child(firev); var f := Lib.inst("fx_fire"); f.set_script(load("res://scripts/flick.gd")); f.position.y = .7; firev.add_child(f); game._light(firev,"ff8a3a",2.6,7,1.2); game._sparks(firev)
var wadet := 0.0
func _wade(d: float) -> void: # ноги, что идут по воде, гонят перед собой волну
	wadet -= d; if wadet > 0 or roll_t < 0 and false: return
	wadet = .033; var hs := Vector2(vel.x,vel.z).length()
	if hs < .4 or game == null or game.rip == null: return
	var y: float = game.world.h(position.x,position.z)
	if y < .02 and boat == 0: game.rip.push(position+vel*.03,.24,-.0035*minf(hs,6)-(.03 if roll_t > 0 else 0.0))
	elif game.env.pudl > .1 and game.land.pud(position.x,position.z) > .3: game.rip.push(position+vel*.03,.17,-.0016*minf(hs,6)-(.02 if roll_t > 0 else 0.0))
func _foot(right: bool) -> void:
	if roll_t > 0 or dead_t > 0: return
	var hs := Vector2(vel.x,vel.z).length(); if hs < .5: return
	var f0 := Vector3(sin(yaw),0,cos(yaw)); var b: int = game.world.biome(position.x,position.z); var fc_ := Vector2i(floori(position.x/2),floori(position.z/2)); var fl: bool = game.floors.has(fc_) or game.lifts.has(fc_) or game.ramps.has(fc_)
	var fp := position+Vector3(f0.z,0,-f0.x)*(-.11 if right else .11); var s: String = game.land.surf(fp.x,fp.z); var y: float = game.world.h(fp.x,fp.z)
	Snd.play(s, position, (-7 if hs > 5 else -11)-(15 if pstate & 32 else 0), .1, 22 if not pstate & 32 else 9)
	if s == "step_water": game.rip.push(fp,.20,-.045-.008*hs); game.fx.burst(Vector3(fp.x,.05,fp.z),Color(.72,.82,.9,.8),6 if hs > 4 else 3,.022,2.2 if hs > 4 else 1.3,.4,11)
	elif s == "step_puddle": game.rip.push(fp,.15,-.040-.010*hs); game.fx.burst(Vector3(fp.x,y+.06,fp.z), Color(.72,.82,.9,.8), 9 if hs > 4 else 4, .020, 2.6 if hs > 4 else 1.6, .4, 11)
	elif s == "step_wet": game.fx.burst(Vector3(fp.x,y+.12,fp.z), Color(.75,.85,.88,.75), 5 if hs > 4 else 3, .018, 1.7, .32, 9)
	else:
		if not fl and (b in [3,4,5,6] or y < 1.0): game.fx.print_(fp, yaw, .5 if b == 5 else .32)
		if s == "step_snow" or hs > 5 and randf() < .5: game.fx.smoke(position+Vector3(0,.1,0), Color(.9,.94,1) if s == "step_snow" else Color(.5,.44,.36), .22, 3)
func _status(d: float) -> void:
	for k in fx.keys():
		if k in ["healv","poisonv"]: continue
		fx[k] -= d
		if fx[k] <= 0: fx.erase(k); if k.begins_with("p") and k.length() == 2: game.ui.toast("Отзвук стих.")
	for f in foods.duplicate(): f[1] -= d*game.df("food"); if f[1] <= 0: foods.erase(f); game.ui.dirty = true
	var rg := .12
	for f in foods: rg += DB.I[f[0]].reg*.16
	if fx.has("rested"): rg *= 1.5
	if fx.has("heal"): hp += fx.healv*d
	warm = game.near_fire(position, 5.5); shelter = game.under_roof(position); var b: int = game.world.biome(position.x,position.z); var rain: float = game.env.rain if not b in [5,6,7] else 0.0; cover = game.fire.tree_cover(position); if not shelter and cover < 1.0: rain *= cover
	var fb: bool = game.fire.at(position); if fb and roll_t <= 0: burn = 3.0
	if burn > 0:
		burn -= d; if game.gy(position.x,position.z) < -.25 or rain > .7: burn = 0.0
		if not game.god: hp -= d*(2.5+max_hp()*.045)*(1.6 if fb else 1.0); game.ui.hurt = maxf(game.ui.hurt,.35); if hp <= 0: die(); return
	var tw := 1.0 if (rain > .04 and not shelter) or boat == 0 and game.gy(position.x,position.z) < -.35 else 0.0; wet = move_toward(wet, tw, d*(.055*maxf(rain,1.0 if game.gy(position.x,position.z) < -.35 else 0.0) if tw > wet else (.12 if warm else .03)))
	var cs := 0.0
	if b == 5 or b == 6: cs = 1.25 if game.night() > .5 else 1.0
	elif game.night() > .6 and not b in [3,7]: cs = .38
	if wet > .5: cs += .3
	if shelter: cs *= .45
	cs -= res("cold"); if eqd("l").get("t","") == "light": cs -= .12
	if fx.has("warmp") or fx.has("p5") or warm: cs = -1.5
	cold = clampf(cold+d*cs*.022*game.df("cold"), 0, 1) if cs > .35 else clampf(cold-d*.06, 0, 1)
	if b != 5 and b != 6: cold = minf(cold, .75)
	var hs := 0.0
	if b == 4: hs = 1.0-res("hum"); if fx.has("nohum") or fx.has("p4"): hs = -1
	if game.hush_on and not game.safe(position) and not fx.has("safe"): hs = maxf(hs, .9 if res("hush") < 1 else .15)
	hum = clampf(hum+d*(hs*.03 if hs > 0 else -.08), 0, 1)
	if cold >= .98: hp -= d*(1.6+max_hp()*.008); rg = 0
	if hum >= .98: hp -= d*(1.6+max_hp()*.01); rg = 0
	if fx.has("poison"): hp -= fx.get("poisonv",1.5)*d; rg = 0
	hp = clampf(hp+rg*d, 0, max_hp())
	if warm and shelter or warm and sit:
		comfort = game.comfort(position); fx["rest_c"] = 5.0; set_meta("rt", get_meta("rt",0.0)+d)
		if get_meta("rt") > 9: if not fx.has("rested"): game.ui.toast("Ты отдохнул. Уют: %d%s" % [comfort,", здоровье +%d, пока ты бодр" % mini(maxi(0,comfort-2)*2,30) if comfort > 2 else ""], "skill"); 
		if get_meta("rt") > 9: fx["rested"] = maxf(fx.get("rested",0.0), 360.0+mini(comfort,16)*90); cmf = maxi(comfort,cmf if fx.get("rested",0.0) > 1800 else 0)
		if get_meta("rt") > 2.5 and get_meta("rt")-d <= 2.5 and eqv[5] == "t_box": Snd.play("musicbox",position,-4,0)
		if get_meta("rt") > 2.5 and flask < flask_max(): flask_fill()
		if eqv[5] == "t_box": hp += rg*d
	else: set_meta("rt", 0.0)
	if hp <= 0: die()
func send(a := -1, sp := 1.0) -> void:
	if multiplayer.get_peers().size() == 0: return
	Net.ps.rpc([snappedf(position.x,.01), snappedf(position.z,.01), snappedf(yaw,.01), a, sp, int(hp/max_hp()*100), pstate|(16 if dead_t > 0 else 0)])
func pack() -> Dictionary: return {"inv":inv,"hp":hp,"foods":foods,"skills":skills,"spawn":[spawn.x,spawn.z],"pos":[position.x,position.z],"power":power,"stats":stats,"rested":fx.get("rested",0.0),"flask":flask,"port_t":port_t,"cmf":cmf}
func unpack(q: Dictionary) -> void:
	q.inv = Game.mig(q.inv)
	for i in 37: inv[i] = q.inv[i] if i < q.inv.size() and q.inv[i] and DB.I.has(q.inv[i].id) else null
	for s in inv: if s: s.n = int(s.n); s.q = int(s.get("q",1)); if s.has("ch"): s.ch = int(s.ch)
	for s in inv: if s and s.has("d"): s.d = int(s.d)
	for i in 32: # надетое из старых сохранений
		var s = inv[i]
		if s and s.get("e",false) and ESLOT.has(DB.I[s.id].get("slot","")): var k: int = ESLOT[DB.I[s.id].slot]; if inv[k] == null: inv[k] = s; inv[i] = null
	port_t = minf(q.get("port_t",0.0),Time.get_unix_time_from_system()+Home.CD); cmf = int(q.get("cmf",0)); flask = int(q.get("flask",3)); foods = q.foods; skills.merge(q.skills, true); spawn = Vector3(q.spawn[0],0,q.spawn[1]); position = Vector3(q.pos[0],0,q.pos[1]); hp = q.hp; power = int(q.get("power",0)); stats.merge(q.get("stats",{}), true); if q.get("rested",0) > 0: fx["rested"] = q.rested

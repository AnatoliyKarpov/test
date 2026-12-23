class_name Player extends Node3D
var game
var pid := 1
var info := {"name":"","col":Color.WHITE,"trait":"wood"}
var is_me := false
var mdl: Node3D
var ap: AnimationPlayer
var skel: Skeleton3D
var hand := {}
var eqv := ["","",""]
var anim := "idle"
var yaw := 0.0
var tpos := Vector3.ZERO
var label: Label3D
var lamp: OmniLight3D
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
var power := 0
var power_cd := 0.0
var send_t := 0.0
var queued := false
var tick := 0.0
var warm := false
var shelter := false
var comfort := 0
var stats := {"kills":0,"deaths":0,"dist":0.0,"crafted":0}
const ANIMS := ["idle","walk","run","sneak","attack1","attack2","chop","stab","hurt","death","block","bow","roll","gather","sit","eat","jump"]

func setup(g, id: int, inf: Dictionary) -> void:
	game = g; pid = id; info = inf; mdl = Lib.actor("player"); add_child(mdl); ap = mdl.get_meta("ap"); skel = mdl.find_children("*","Skeleton3D",true,false)[0]
	var t := ShaderMaterial.new(); t.shader = load("res://shaders/vc.gdshader"); t.set_shader_parameter("tint", info.col); var tn: MeshInstance3D = mdl.find_child("tunic",true,false); tn.set_surface_override_material(0, t)
	for b in ["hand.R","hand.L","armL.L","chest"]:
		var a := BoneAttachment3D.new(); var bn: String = b if skel.find_bone(b) >= 0 else b.replace(".","_"); a.bone_name = bn; skel.add_child(a); hand[b] = a
	label = Label3D.new(); label.text = info.name; label.position.y = 2.25; label.billboard = BaseMaterial3D.BILLBOARD_ENABLED; label.font_size = 36; label.pixel_size = .007; label.outline_size = 9; label.modulate = info.col.lightened(.45); label.no_depth_test = true; add_child(label)
	lamp = OmniLight3D.new(); lamp.position = Vector3(0,1.9,.5); lamp.visible = false; lamp.shadow_enabled = false; add_child(lamp)
	if is_me: label.visible = false; inv.resize(32); var al := AudioListener3D.new(); al.position.y = 1.6; add_child(al); al.make_current()
	_vis(); ap.play("idle")

func _held(slot: String, id: String, bone: String, b: Basis, off := Vector3.ZERO) -> void:
	var a: BoneAttachment3D = hand[bone]
	for c in a.get_children(): if c.name.begins_with(slot): c.name = "x"; c.queue_free()
	if id == "": return
	var m := Lib.inst(DB.I[id].m, "low"); m.name = slot; var r := skel.get_bone_global_rest(skel.find_bone(a.bone_name)); a.add_child(m)
	m.transform = r.affine_inverse()*Transform3D(b, r.origin+off)
func _vis() -> void:
	var fw := Basis(Vector3.RIGHT, deg_to_rad(68)); var r: String = eqv[0]; var l: String = eqv[1]
	if r.begins_with("w_bow"): _held("r","","hand.R",fw); _held("b",r,"hand.L",Basis(Vector3.RIGHT,deg_to_rad(90)))
	else: _held("b","","hand.L",fw); _held("r",r,"hand.R",fw)
	if l.begins_with("w_shield"): _held("l","","hand.L",fw); _held("s",l,"armL.L",Basis(Vector3.UP,deg_to_rad(65)),Vector3(.1,-.12,.03))
	else: _held("s","","armL.L",fw); _held("l",l,"hand.L",Basis(Vector3.RIGHT,deg_to_rad(40)))
	var v: int = DB.I[eqv[2]].vis if eqv[2] != "" else 0
	for i in range(1,5): mdl.find_child("armor%d" % i,true,false).visible = i == v
	mdl.find_child("hair",true,false).visible = v == 0; mdl.find_child("tunic",true,false).visible = v in [0,1]
	var lum: float = DB.I[l].lum if l != "" and DB.I[l].t == "light" else 0.0
	lamp.visible = lum > 0; lamp.omni_range = lum; lamp.light_energy = 2.6; lamp.light_color = Color("ffa85a") if l == "w_torch" else Color("e6ffd0"); lamp.shadow_enabled = is_me and lum > 0
func set_eq(e: Array) -> void: eqv = e; _vis()
func play(a: String, sp := 1.0, bl := .1) -> void:
	anim = a
	if ap.has_animation(a): ap.play(a, bl, sp)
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
	for s in inv: if s == null or (s.id == id and s.n < DB.I[id].st): return true
	return false
func add(id: String, n: int, q := 1, quiet := false) -> int:
	var st: int = DB.I[id].st; var got := n
	if st > 1:
		for s in inv: if s and s.id == id and s.n < st and n > 0: var k := mini(n, st-s.n); s.n += k; n -= k
	while n > 0:
		var i := inv.find(null)
		if DB.I[id].t in ["mat"] : for j in range(8,32): if inv[j] == null: i = j; break
		if i < 0: break
		var k := mini(n, st); inv[i] = {"id":id,"n":k,"q":q}; n -= k
	if got-n > 0 and not quiet: game.ui.toast_item(id, got-n); game.saw(id)
	game.ui.dirty = true; return n
func remove(id: String, n: int) -> int:
	for i in range(31,-1,-1):
		if inv[i] and inv[i].id == id and n > 0:
			var k := mini(n, inv[i].n); inv[i].n -= k; n -= k
			if inv[i].n <= 0: inv[i] = null
	game.ui.dirty = true; upd_eq(); return n
func upd_eq() -> void:
	var e := [eq("r").get("id",""), eq("l").get("id",""), eq("a").get("id","")]
	if e != eqv: Net.all("eq", [pid]+e) if Net.is_host() else Net.ask("eq", e); set_eq(e)
func use_slot(i: int) -> void:
	var s = inv[i]
	if s == null or dead_t > 0: return
	var d: Dictionary = DB.I[s.id]
	match d.t:
		"food": eat(i)
		"potion": drink(i)
		"offer":
			var j: int = game.world.near_static(position, 6.0)
			game.ui.toast("Это нужно положить на алтарь." if j < 0 or game.world.statics[j][4] != "altar" else "Нажми [E] у алтаря.")
		_:
			if d.has("slot"):
				var on: bool = not s.get("e",false)
				for q in inv: if q and q.get("e",false) and DB.I[q.id].get("slot","") == d.slot: q.e = false
				if d.t in ["bow"] and on: for q in inv: if q and q.get("e",false) and DB.I[q.id].t == "shield": q.e = false
				s.e = on; draw = 0; block = false; Snd.play("ui_open", null, -4); upd_eq(); game.ui.dirty = true; game.build_mode(eqd("r").get("t","") == "hammer")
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
	Snd.play("eat", position); _act("eat", .8); game.ui.dirty = true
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
	Snd.play("drink", position); _act("eat", .8); game.ui.dirty = true
func max_hp() -> float:
	var v = 50.0 + eqd("t").get("php",0.0)
	for f in foods: v += DB.I[f[0]].hp*(.4+.6*clampf(f[1]/f[2]*1.6,0,1))
	return v
func max_sta() -> float:
	var v = 80.0 + eqd("t").get("psta",0.0)
	for f in foods: v += DB.I[f[0]].sta*(.4+.6*clampf(f[1]/f[2]*1.6,0,1))
	return v
func armor() -> float:
	var s := eq("a"); return DB.I[s.id].ar*(1+.12*(s.q-1)) if s else 0.0
func res(k: String) -> float: return eqd("a").get(k,0.0)+eqd("t").get(k,0.0)
func skill(k: String) -> float: return floorf(sqrt(skills[k]/3.0))
func xp(k: String, v: float) -> void:
	var a := skill(k); skills[k] += v
	if skill(k) > a: game.ui.toast("%s: %d" % [DB.SK[k], skill(k)], "skill"); Snd.play("skill", null, -6)

# ================= бой =================
func _act(a: String, t: float, sp := 0.0) -> void:
	lock = t; play(a, (ap.get_animation(a).length/t) if sp == 0.0 else sp, .06); _net_anim(a, ap.get_playing_speed())
func _net_anim(a: String, sp: float) -> void: send(ANIMS.find(a), sp)
func attack() -> void:
	if lock > 0 or roll_t > 0: 
		if lock < .28: queued = true
		return
	var s := eq("r"); var w: Dictionary = DB.I[s.id] if s else {"dmg":5.0,"dt":"blunt","spd":.5,"reach":1.8,"arc":90.0,"sta":5.0,"an":"swing","t":"weapon","axe":0,"pick":0}
	sit = false
	if w.t == "throw":
		if sta < 8: return
		yaw = game.aim_yaw(); s.n -= 1; sta -= 8; if s.n <= 0: inv[inv.find(s)] = null
		upd_eq(); game.ui.dirty = true; _act("attack1", .5); Snd.play("swing", position); var tp: Vector3 = game.aim; var dv := tp-position; dv.y = 0; dv = dv.limit_length(13); Net.ask("bomb", [position.x, position.z, position.x+dv.x, position.z+dv.z]); return
	if w.t != "weapon": return
	if w.has("ammo"):
		if s.get("ch",0) <= 0:
			if remove(w.ammo, 1) > 0: game.ui.toast("Нужна батарея."); Snd.play("ui_fail"); cds["reson"] = .5; lock = .3; return
			s["ch"] = w.per
		s.ch -= 1; game.ui.dirty = true
	if sta < w.sta*.6: game.ui.pulse_sta(); lock = .25; return
	sta -= w.sta; regen_wait = .8; combo = (combo+1)%3 if combo_t > 0 else 0; combo_t = 1.1; yaw = game.aim_yaw()
	var an: String = {"swing":["attack1","attack2","chop"][combo],"stab":"stab","chop":"chop","cast":"stab"}[w.an]; var tm: float = w.spd*(1.25 if an == "chop" and w.an == "swing" else 1.0)
	_act(an, tm); act = {"w":w,"q":s.get("q",1),"mul":1.6 if an == "chop" and w.an == "swing" else 1.0}; hit_t = tm*.48; Snd.play("reson" if w.an == "cast" else "swing", position)
	vel += Vector3(sin(yaw),0,cos(yaw))*2.4
	if w.an == "cast": game.fx.ring(position+Vector3(sin(yaw),0,cos(yaw))*2, 3.0, Color("6ff0e0"), .35)
func _strike() -> void:
	var w: Dictionary = act.w; var f := Vector3(sin(yaw),0,cos(yaw)); var any := false; var base: float = w.dmg*(1+.15*(act.q-1))*act.mul
	for id in game.mobs.keys():
		var m = game.mobs[id]
		if m.dead: continue
		var d: Vector3 = m.position-position; d.y = 0; var l := d.length()
		if l < w.reach+m.def.r and (l < m.def.r+.7 or absf(angle_difference(atan2(d.x,d.z), yaw)) < deg_to_rad(w.arc)*.5+m.def.r/maxf(l,.5)*.5):
			deal(m, base*(1+.012*skill("melee")), w.dt, w.get("son",0.0)*act.mul, position); any = true
			if w.dt == "pierce" and w.an == "stab": break
	if any: xp("melee", 1.0); Snd.play("hit_flesh", position+f, 0); game.cam_shake(position, .12); game.hitstop(.05)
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
			var k := (1.3 if info.trait == "wood" else 1.0)*(1+.02*skill("gather")); Net.ask("phit", [best, base*k*(1.7 if P[1] != "any" else 1.0)]); xp("gather", 1.0)
			var pp: Vector3 = game.world.ppos(best); var hp_ := position+f*minf(1.3, position.distance_to(pp))+Vector3(0,1,0)
			if P[1] == "axe": Snd.play("chop", hp_); game.fx.burst(hp_, Color("b8925e"), 9, .1, 3.2)
			elif P[1] == "pick": Snd.play("mine", hp_); game.fx.burst(hp_, Color("9a9c98"), 8, .1, 3.2); game.fx.burst(hp_, Color("ffc070"), 5, .04, 4.5, .3, 9, true)
			else: Snd.play("step_grass", hp_, 4)
			game.cam_shake(position, .08)
	elif not any:
		var b: int = game.build_near(position+f*1.2, 1.4)
		if b > 0 and w.axe > 0 and false: pass
func deal(m, dmg: float, dt: String, son: float, from: Vector3) -> void:
	if fx.has("p5"): dmg *= 1.3
	if fx.has("p4"): son += 18
	var k: Dictionary = m.def.get("res",{}); var d: float = dmg*k.get(dt,1.0)+son*k.get("sonic",1.0); var crit: bool = randf() < .06+.004*skill("melee") or m.stun > 0
	if crit: d *= 1.6
	var v: Vector3 = m.position-from; v.y = 0; v = v.normalized(); Net.ask("mhit", [m.id, d, v.x, v.z, crit])
func shoot() -> void:
	var s := eq("r"); var w: Dictionary = DB.I[s.id]; var am := ""
	for i in 32: if inv[i] and DB.I[inv[i].id].t == "ammo": am = inv[i].id; break
	if am == "": game.ui.toast("Нет стрел."); draw = 0; return
	var k := clampf(draw/.8, .25, 1.0); draw = 0
	if sta < 5: game.ui.pulse_sta(); return
	remove(am, 1); sta -= w.sta; regen_wait = .7; yaw = game.aim_yaw(); var dm: float = (w.dmg*(1+.15*(s.get("q",1)-1))+DB.I[am].dmg)*k*(1+.015*skill("bow"))*1.25; Snd.play("bow_shoot", position); xp("bow", 1.2); lock = .22; play("idle",1,.2)
	var a := [pid, position.x+sin(yaw)*.7, position.y+1.2, position.z+cos(yaw)*.7, yaw+randf_range(-.05,.05)*(1.2-k), 15+17*k, dm, "ffffff", "", 1.3, "i_arrow_fly", DB.I[am].son, "pierce"]; game.fx.proj(a, true); Net.ask("arrow", a)
func take_hit(dmg: float, from: int, st := "", src := Vector3.ZERO, ring := false) -> bool:
	if dead_t > 0 or game.god: return false
	if roll_t > .08: if not ring: game.fx.num(position+Vector3(0,2,0), "мимо", Color(.7,.9,1), .7)
	if roll_t > .08: return true
	if fx.has("p3"): dmg *= .6
	if game.diff == 0: dmg *= .65
	elif game.diff == 2: dmg *= 1.4
	if block and absf(angle_difference(atan2(src.x-position.x, src.z-position.z), yaw)) < 1.5 and not ring:
		var sh := eqd("l"); var bl: float = sh.get("blk", 6.0)*(1+.15*(eq("l").get("q",1)-1))
		if block_t < .24 and sh.has("blk"):
			Snd.play("parry", position); game.fx.burst(position+Vector3(sin(yaw),1.2,cos(yaw)), Color("ffe2a0"), 14, .06, 6, .35, 6, true); game.fx.num(position+Vector3(0,2,0), "ОТБИТО", Color("ffe2a0"), .9); Net.ask("stun", [from]); sta = minf(max_sta(), sta+12); game.hitstop(.08); return true
		sta -= minf(dmg*.45, 30); regen_wait = 1.0; dmg = maxf(0, dmg-bl); Snd.play("block", position); game.cam_shake(position, .15)
		if sta <= 0: sta = 0; block = false
		if dmg <= 1: return true
	var ar := armor(); dmg = dmg*dmg/(dmg+ar) if ar > 0 else dmg; hp -= dmg; flash(); Snd.play("hurt", position); game.ui.hurt = minf(1.0, .35+dmg/max_hp()*1.5); game.cam_shake(position, .25); game.fx.num(position+Vector3(0,2,0), "-%d" % ceil(dmg), Color("ff6a5a")); regen_wait = 1.0
	if st == "poison" and not fx.has("anti"): fx["poison"] = 8.0; fx["poisonv"] = maxf(1.0, dmg*.09)
	if st == "chill" and res("cold") < 1.0 and not fx.has("warmp"): fx["chill"] = 4.0
	if sleeping: sleeping = false
	if dmg > max_hp()*.18 and lock <= 0: _act("hurt", .3)
	if hp <= 0: die()
	return true
func die() -> void:
	hp = 0; dead_t = 7.0; stats.deaths += 1; block = false; draw = 0; sit = false; lock = 0; roll_t = 0; play("death"); _net_anim("death", 1); Snd.play("death", position); Snd.sting("st_dread"); var bag := []
	for i in range(8,32): if inv[i] and not inv[i].get("e",false) and DB.I[inv[i].id].t in ["mat","offer"]: bag.append({"id":inv[i].id,"n":inv[i].n,"q":1}); inv[i] = null
	Net.ask("grave", [position.x, position.z, bag, info.name]); fx.clear(); foods = foods.filter(func(f): f[1] *= .6; return f[1] > 30); game.ui.dirty = true; game.ui.death(true)
func respawn() -> void:
	dead_t = 0; hp = max_hp(); sta = max_sta(); position = spawn; position.y = game.gy(position.x,position.z); cold = 0; hum = 0; play("idle"); game.ui.death(false); Net.ask("reborn", []); fx["safe"] = 6.0; game.cam_snap()
func use_power() -> void:
	if power == 0: return
	if power_cd > 0: game.ui.toast("Отзвук молчит ещё %d с." % ceil(power_cd)); return
	power_cd = 420; Net.ask("power", [power, position.x, position.z]); _act("chop", .7)
func roll(dir: Vector3) -> void:
	if roll_t > 0 or (lock > 0 and hit_t > 0) or dead_t > 0: return
	if sta < 12: game.ui.pulse_sta(); return
	sta -= 14; regen_wait = .7; roll_d = dir if dir.length() > .1 else Vector3(sin(yaw),0,cos(yaw)); yaw = atan2(roll_d.x, roll_d.z); roll_t = .5; lock = 0; hit_t = -1; draw = 0; block = false; sit = false; play("roll", 1.1, .03); _net_anim("roll", 1.1); Snd.play("roll", position); xp("run", .3)

# ================= такт =================
func _process(d: float) -> void:
	if game == null: return
	if not is_me:
		position = position.lerp(tpos, minf(1, d*14)) if position.distance_to(tpos) < 8 else tpos; mdl.rotation.y = lerp_angle(mdl.rotation.y, yaw, minf(1, d*14))
		_steps(d, position-get_meta("pp", position), anim); set_meta("pp", position); return
	if dead_t > 0:
		dead_t -= d
		if dead_t <= 0: respawn()
		send_t += d
		if send_t > .1: send_t = 0; send()
		return
	lock = maxf(0, lock-d); combo_t -= d; power_cd = maxf(0, power_cd-d)
	for k in cds.keys(): cds[k] -= d; if cds[k] <= 0: cds.erase(k)
	if hit_t > 0: hit_t -= d; if hit_t <= 0: _strike()
	var ui: bool = game.ui.modal(); var mv := Vector3.ZERO
	if not ui and not sleeping:
		mv.x = Input.get_axis("left","right"); mv.z = Input.get_axis("up","down")
		if game.bot: mv = game.bot_mv
		if mv.length() > 1: mv = mv.normalized()
	var rn: bool = (Input.is_action_pressed("run") and not ui or game.bot) and mv.length() > .1 and sta > 1 and not block and draw <= 0
	var rw := eqd("r"); var bow: bool = rw.get("t","") == "bow"
	if not ui and not sleeping and not game.building:
		if Input.is_action_pressed("atk") or Input.is_action_just_pressed("atk"):
			if bow:
				if lock <= 0 and roll_t <= 0: 
					if draw == 0: Snd.play("bow_draw", position, -6); play("bow", 1.0); _net_anim("bow", 1.0)
					draw += d*(.8/rw.spd)*.8
			elif Input.is_action_just_pressed("atk") or queued and lock <= 0 or (lock <= 0 and combo_t < .8): queued = false; attack()
		elif draw > 0: shoot()
		elif queued and lock <= 0: queued = false; attack()
		var bk := Input.is_action_pressed("blk") and not bow and lock <= 0 and roll_t <= 0
		if bk and not block: block_t = 0; play("block"); _net_anim("block", 1); sit = false
		if bk: block_t += d
		block = bk
		if Input.is_action_just_pressed("roll"): roll(mv)
	else: block = false; if draw > 0: draw = 0
	if mv.length() > .1 and sit: sit = false
	# скорость
	var y0: float = game.gy(position.x, position.z); var depth := maxf(0, -y0); var sp := 4.0
	if rn: sp = 6.7; sta -= d*(3.0 if fx.has("p1") else 8.0)*(1-.005*skill("run")); regen_wait = maxf(regen_wait, .35); xp("run", d*.12)
	if block: sp = 2.0
	if draw > 0: sp = 2.2
	if lock > 0 and hit_t > -1 and anim in ["attack1","attack2","chop","stab","eat"]: sp *= .38
	if info.trait == "scout": sp *= 1.1
	if fx.has("p1"): sp *= 1.12
	if fx.has("chill"): sp *= .7
	if hum > .7: sp *= .8
	sp *= 1-clampf(depth*.42, 0, .55)
	if game.bot_fast > 0: sp *= game.bot_fast
	if roll_t > 0:
		roll_t -= d; vel = roll_d*(9.2 if roll_t > .14 else 4.0)*(1-clampf(depth*.4,0,.5))
		if roll_t <= 0: play("idle")
	else: vel = vel.lerp(mv*sp, minf(1, d*(13 if mv.length() > .1 else 10)))
	var np := position+vel*d; var ny: float = game.gy(np.x, np.z)
	if ny < -1.35 and ny < y0: # глубоко
		var a := Vector3(np.x, 0, position.z); var b := Vector3(position.x, 0, np.z)
		if game.gy(a.x,a.z) >= -1.35: np = a
		elif game.gy(b.x,b.z) >= -1.35: np = b
		else: np = position
		if randf() < d: game.ui.toast("Течение не пускает дальше.")
	np = game.world.push(np, .34); np = game.push_builds(np, .34)
	if not game.S.flags.has("gate") and Vector2(np.x, np.z+850).length() < 104:
		var v := Vector2(np.x, np.z+850).normalized()*104; np.x = v.x; np.z = v.y-850; game.ui.toast("Воздух за вратами не пускает. Пять знаков, пять колоколов.")
	stats.dist += Vector2(np.x-position.x, np.z-position.z).length(); np.y = lerpf(position.y, game.gy(np.x,np.z), minf(1, d*16)); var dv := np-position; position = np
	# направление взгляда
	if roll_t <= 0:
		if block or draw > 0: yaw = lerp_angle(yaw, game.aim_yaw(), minf(1, d*18))
		elif lock > 0 and anim != "eat": pass
		elif mv.length() > .1: yaw = lerp_angle(yaw, atan2(mv.x,mv.z), minf(1, d*13))
	mdl.rotation.y = yaw
	if roll_t <= 0 and lock <= 0 and not block and draw <= 0:
		var hs := Vector2(vel.x,vel.z).length(); var want := "idle"
		if sleeping: want = "death"
		elif sit: want = "sit"
		elif hs > 5.0: want = "run"
		elif hs > .5: want = "walk"
		if anim != want: play(want, 1.0, .18)
		if want == "run": ap.speed_scale = hs/6.4
		elif want == "walk": ap.speed_scale = maxf(.7, hs/3.0)
		else: ap.speed_scale = 1.0
	else: ap.speed_scale = 1.0
	_steps(d, dv, anim); tick += d
	if tick > .25: _status(tick); tick = 0
	regen_wait -= d
	if regen_wait <= 0 and not (sta <= 0 and rn): sta = minf(max_sta(), sta+d*(17+(9 if fx.has("rested") else 0)+(12 if fx.has("breath") else 0))*(.55 if cold > .5 or wet > .6 and not warm else 1.0)*(.4 if game.hush_on and not game.safe(position) else 1.0)*(.5 if block else 1.0))
	sta = clampf(sta, 0, max_sta()); send_t += d
	if send_t > .05: send_t = 0; send()
func _steps(d: float, dv: Vector3, an: String) -> void:
	if not an in ["walk","run","block","bow","idle"]: return
	stepd += Vector2(dv.x,dv.z).length()
	if stepd > (1.9 if an == "run" else 1.25):
		stepd = 0; var y: float = game.world.h(position.x,position.z); var b: int = game.world.biome(position.x,position.z); var s: String = ["step_water","step_grass","step_dirt","step_dirt","step_stone","step_snow","step_stone"][b]
		if game.floors.has(Vector2i(floori(position.x/2),floori(position.z/2))): s = "step_wood"
		elif y < .02: s = "step_water"
		elif y < 1.0 and b == 1: s = "step_dirt"
		Snd.play(s, position, -9 if an == "run" else -13, .12, 22)
		if s == "step_water": game.fx.ring(Vector3(position.x,0,position.z), .8, Color(.6,.8,.9,.5), .6)
		elif s == "step_snow" or an == "run" and randf() < .5: game.fx.smoke(position+Vector3(0,.1,0), Color(.9,.94,1) if s == "step_snow" else Color(.5,.44,.36), .22, 3)
func _status(d: float) -> void:
	for k in fx.keys():
		if k in ["healv","poisonv"]: continue
		fx[k] -= d
		if fx[k] <= 0: fx.erase(k); if k.begins_with("p") and k.length() == 2: game.ui.toast("Отзвук стих.")
	for f in foods.duplicate(): f[1] -= d; if f[1] <= 0: foods.erase(f); game.ui.dirty = true
	var rg := .12
	for f in foods: rg += DB.I[f[0]].reg*.16
	if fx.has("rested"): rg *= 1.5
	if fx.has("p2"): rg += 2.5+max_hp()*.012
	if fx.has("heal"): hp += fx.healv*d
	warm = game.near_fire(position, 5.5); shelter = game.under_roof(position); var b: int = game.world.biome(position.x,position.z); var rain: bool = game.weather in ["rain","storm"] and b != 5
	var tw := 1.0 if (rain and not shelter) or game.gy(position.x,position.z) < -.35 else 0.0; wet = move_toward(wet, tw, d*(.05 if tw > wet else (.12 if warm else .03)))
	var cs := 0.0
	if b == 5 or b == 6: cs = 1.25 if game.night() > .5 else 1.0
	elif game.night() > .6 and b != 3: cs = .38
	if wet > .5: cs += .3
	if shelter: cs *= .45
	cs -= res("cold"); if eqd("l").get("t","") == "light": cs -= .12
	if fx.has("warmp") or fx.has("p5") or warm: cs = -1.5
	cold = clampf(cold+d*cs*.022, 0, 1) if cs > .35 else clampf(cold-d*.06, 0, 1)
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
		if get_meta("rt") > 9: if not fx.has("rested"): game.ui.toast("Ты отдохнул. Уют: %d" % comfort, "skill"); 
		if get_meta("rt") > 9: fx["rested"] = maxf(fx.get("rested",0.0), 360.0+comfort*90)
	else: set_meta("rt", 0.0)
	if hp <= 0: die()
func send(a := -1, sp := 1.0) -> void:
	if multiplayer.get_peers().size() == 0: return
	Net.ps.rpc([snappedf(position.x,.01), snappedf(position.z,.01), snappedf(yaw,.01), ANIMS.find(anim) if a < 0 else a, sp, int(hp/max_hp()*100), a >= 0, sleeping])
func pack() -> Dictionary: return {"inv":inv,"hp":hp,"foods":foods,"skills":skills,"spawn":[spawn.x,spawn.z],"pos":[position.x,position.z],"power":power,"stats":stats,"rested":fx.get("rested",0.0)}
func unpack(q: Dictionary) -> void:
	for i in 32: inv[i] = q.inv[i] if i < q.inv.size() and q.inv[i] and DB.I.has(q.inv[i].id) else null
	for s in inv: if s: s.n = int(s.n); s.q = int(s.get("q",1)); if s.has("ch"): s.ch = int(s.ch)
	foods = q.foods; skills.merge(q.skills, true); spawn = Vector3(q.spawn[0],0,q.spawn[1]); position = Vector3(q.pos[0],0,q.pos[1]); hp = q.hp; power = int(q.get("power",0)); stats.merge(q.get("stats",{}), true); if q.get("rested",0) > 0: fx["rested"] = q.rested

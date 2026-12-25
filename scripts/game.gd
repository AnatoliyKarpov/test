class_name Game extends Node3D
const DAY := 1200.0
var S := {}                 # общее состояние мира
var world: World
var ui
var fx: Fx
var bfx: BossFx
var rite: Rite
var env: Env
var players := {}
var me: Player
var mobs := {}
var nid := 1
var drops := {}
var bnodes := {}
var bcell := {}
var floors := {}
var lifts := {}            # помосты: клетка -> высота настила
var ramps := {}            # лестницы: клетка -> [низ, поворот, постройка]
var roofs := {}
var walls := {}
var cam: Camera3D
var zoom := 17.0
var shake := 0.0
var aim := Vector3.ZERO
var weather := "clear"
var hush_on := false
var god := false
var diff := 1
func df(k: String) -> float: return DB.DF[k][clampi(diff,0,2)]
var bot := false
var bot_mv := Vector3.ZERO
var bot_fast := 0.0
var building := false
var btype := ""
var brot := 0.0
var ghost: MeshInstance3D
var bok := {}
var zones := []
var slot := "world"
var tms := 0.0
var tz := 0.0
var tsave := 0.0
var sleepers := {}
var slgo := false      # кто-то подтвердил: спим до утра
var slc := [0,1]       # сколько лежит, сколько всего
func sl_all() -> bool: return slc[0] >= slc[1]
var explored := Image.create(128,128,false,Image.FORMAT_L8)
var ex_t := 0.0
var pings := []
var boss: Mob
var seen_poi := {}
var ended := false
var tscale := 1.0
var life: Life
var fire: Fire
var raid: Raid
var farm: Farm
var home: Home
var land: Land
var fcamps := {}
var tgt3 = null            # зверь или птица под прицелом

static func fresh() -> Dictionary:
	var r := {}; var kb := {}
	for k in DB.R: if DB.R[k].how == "start": r[k] = 1
	for k in DB.B: if DB.B[k].how == "start": kb[k] = 1
	return {"t":DAY*.30,"stage":0,"flags":{},"dead":{},"boxes":{},"builds":{},"nid":1,"recipes":r,"kb":kb,"seen":{},"kills":{},"hush":DAY*1.55,"hush_n":0,"looted":{},"grow":{},"wid":str(randi()),"notes":[],"graves":[],"ways":{"camp":1},"deaths":0,"weather":"clear","wt":0.0,"diff":1,"wv":4,"corpses":{},"burnt":{},"gone":{},"plan":[],"wi":.7,"dry":1,"wrow":0,"raid":DAY*4.4,"camps":{},"hunt":{},"rn":0}

# мир 1.0 -> 1.1: рельеф поднялся, мест стало больше
func _up_world() -> void:
	if int(S.get("wv",1)) >= 4: return
	if int(S.get("wv",1)) == 3: # 1.4 -> 1.5: руины, рощи и поля
		S["wv"] = 4; var W: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); var dn: int = W.st.size()-689; var b2 := {}; var fl := FileAccess.get_file_as_bytes("res://data/flat.bin")
		for k in S.boxes: b2["s%d" % (int(k.substr(1))+dn) if k.begins_with("s") and int(k.substr(1)) >= 689 else k] = S.boxes[k]
		S.boxes = b2; var B: Array = S.builds.values()
		for q in B: q.y += fl.decode_s8(clampi(int((q.z+1024)/4),0,511)*512+clampi(int((q.x+1024)/4),0,511))/40.0
		if B.is_empty(): return
		for i in range(689,W.st.size()): # рядом со старым лагерем ничего нового не вырастает
			var s: Array = W.st[i]; var R := 9.0 if s[0].begins_with("q_") else 7.0 if s[4] == "chest" else 3.0
			if B.any(func(q): return Vector2(q.x-s[1],q.z-s[2]).length() < R): S.gone[i] = 1
		var f := FileAccess.open("res://data/props.bin",FileAccess.READ); var pc := f.get_32(); f.get_buffer(pc); var xy := f.get_buffer(pc*8).to_float32_array()
		for i in range(int(W.np15),pc):
			for q in B: if absf(q.x-xy[i*2]) < 6 and absf(q.z-xy[i*2+1]) < 6: S.dead[i] = 1e12; break
		return
	if int(S.get("wv",1)) == 2: # 1.1 -> 1.2: на карте появились лагеря, номера мешков сдвинулись
		S["wv"] = 4; var dn: int = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).st.size()-514; var b2 := {}
		for k in S.boxes: b2["s%d" % (int(k.substr(1))+dn) if k.begins_with("s") and int(k.substr(1)) >= 514 else k] = S.boxes[k]
		S.boxes = b2; return
	S["wv"] = 4; var sh := FileAccess.get_file_as_bytes("res://data/shift.bin"); var n: int = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")).st.size()-358
	for k in S.builds: var b: Dictionary = S.builds[k]; var q := sh.decode_s8(clampi(int((b.z+1024)/4),0,511)*512+clampi(int((b.x+1024)/4),0,511)); b.y += q/4.0
	var nb := {}
	for k in S.boxes: nb["s%d" % (int(k.substr(1))+n) if k.begins_with("s") and int(k.substr(1)) >= 358 else k] = S.boxes[k]
	S.boxes = nb
static func mig(L: Array) -> Array: # старая броня распадается на части
	var o := []; var ex := []
	for s in L:
		if s and String(s.get("id","")).begins_with("w_dual_"): s = s.duplicate(); s.id = s.id.replace("w_dual_","w_axe_"); s.e = false; s.erase("d") # парных топоров больше нет: остаётся один обычный
		if s and DB.SPLIT.has(s.get("id","")):
			var k: int = DB.SPLIT[s.id]; var e: bool = s.get("e",false); o.append({"id":"b_%d" % k,"n":1,"q":int(s.get("q",1)),"e":e})
			for p in "hl": ex.append({"id":"%s_%d" % [p,k],"n":1,"q":int(s.get("q",1)),"e":e})
		else: o.append(s)
	for s in ex:
		var i := o.find(null)
		if i >= 0: o[i] = s
		else: o.append(s)
	return o
func start(data: Dictionary, char_data) -> void:
	S = data; for k in S.boxes: S.boxes[k] = mig(S.boxes[k])
	for k in DB.SPLIT:
		if not S.recipes.has(k): continue
		S.recipes.erase(k)
		for p in "hbl": S.recipes["%s_%d" % [p,DB.SPLIT[k]]] = 1
	for k in S.recipes.keys(): if String(k).begins_with("w_dual_"): S.recipes.erase(k)
	for k in DB.R: if DB.R[k].how == "start": S.recipes[k] = 1
	Net.game = self; diff = int(S.get("diff",1)); var dd := {}
	for k in S.dead: dd[int(k)] = S.dead[k]
	S.dead = dd; var bb := {}
	for k in S.builds: bb[int(k)] = S.builds[k]
	if not S.has("hp2"): S["hp2"] = 1; for k in bb: if bb[k].has("hp"): bb[k].hp *= 2.0 # старый лагерь тоже стал крепче
	S.builds = bb; weather = S.weather; var cc := {}
	for k in S.get("corpses",{}): cc[int(k)] = S.corpses[k]
	S["corpses"] = cc; _up_world(); var fr := fresh(); var g2 := {}
	for k in fr: if not S.has(k): S[k] = fr[k]
	for k in S.gone: g2[int(k)] = S.gone[k]
	S.gone = g2; S.raid = clampf(S.raid,S.t+DAY*.3,S.t+DAY*3.0) if S.t > DAY*3 else S.raid # набег не откладывается каждым заходом в игру
	if S.flags.has("bench"): for k in DB.B: if DB.B[k].how == "bench": S.kb[k] = 1
	for k in DB.R: if DB.R[k].how == "start": S.recipes[k] = 1
	world = World.new(); world.game = self; add_child(world); world.setup_visual(); fx = Fx.new(); fx.game = self; add_child(fx); bfx = BossFx.new(); bfx.game = self; add_child(bfx); rite = Rite.new(); add_child(rite); rite.setup(self); env = Env.new(); env.game = self; add_child(env); life = Life.new(); add_child(life); fire = Fire.new(); add_child(fire); raid = Raid.new(); add_child(raid); farm = Farm.new(); add_child(farm); farm.setup(self); home = Home.new(); add_child(home); home.setup(self)
	for g in S.graves: add_bag(g[0], g[1])
	cam = Camera3D.new(); cam.fov = 38; cam.far = 260; add_child(cam); cam.make_current(); ui = load("res://scripts/ui.gd").new(); ui.game = self; add_child(ui); ui.setup()
	var my := multiplayer.get_unique_id(); add_player(my, {"name":Net.pname,"col":Net.pcol,"trait":Net.trait_,"sex":Net.sex}, true)
	if char_data:
		me.unpack(char_data); me.position.y = gy(me.position.x, me.position.z)
		if char_data.has("ex"): explored.set_data(128,128,false,Image.FORMAT_L8,Marshalls.base64_to_raw(char_data.ex))
	else:
		me.position = Vector3(randf_range(-2,2)+3, 0, 811); me.position.y = gy(me.position.x,me.position.z); me.hp = me.max_hp(); me.sta = me.max_sta(); var st: String = DB.TRAITS[Net.trait_][2]
		me.add("i_meat_c", 2, 1, true)
		if st == "w_bow_wood": me.add("w_bow_wood",1,1,true); me.add("w_arrow_wood",30,1,true)
		else: me.add(st, 8 if DB.I[st].st > 1 else 1, 1, true)
	me.upd_eq(); fire.setup(self); raid.setup(self); for id in S.builds: _bnode(id)
	land = Land.new(); add_child(land); land.setup(self); rip = Ripple.new(self); add_child(rip)
	life.setup(self)
	if Net.is_host(): for z in world.info.zones: zones.append({"p":Vector3(z[0],0,z[1]),"r":z[2],"t":z[3],"n":int(z[4]),"ids":[],"next":0.0})
	cam_snap(); env.tick(0.0, true)
	if S.get("lob",0): ui.lobby()
	elif not char_data and S.stage == 0: ui.intro()
	else: ui.over.color = Color.BLACK; var tb := create_tween(); tb.tween_interval(.9); tb.tween_property(ui.over,"color",Color(0,0,0,0),.7)
	fx.warm.call_deferred(me.position); Snd.warm()
	if not Net.is_host(): Net.ask("ready", [])

func add_bag(x: float, z: float) -> void:
	world.statics.append(["bag", x, z, 0.0, "chest", "bag", 1.2, 0.0, world.statics.size()]); var i := world.statics.size()-1; var c := Vector2i(floori(x/World.CH), floori(z/World.CH))
	if not world.chunk_stat.has(c): world.chunk_stat[c] = []
	world.chunk_stat[c].append(i)
	if world.chunks.has(c): world._make_static(i, world.chunks[c])
func add_player(id: int, inf: Dictionary, mine := false) -> void:
	if players.has(id): return
	var p := Player.new(); p.is_me = mine; add_child(p); p.setup(self, id, inf); players[id] = p
	if mine: me = p
	else: ui.toast("%s на острове" % inf.name, "quest"); p.position = Vector3(3,1,808); p.tpos = p.position
func on_leave(id: int) -> void:
	if players.has(id): ui.toast("%s ушёл" % players[id].info.name); players[id].queue_free(); players.erase(id); sleepers.erase(id); if Net.is_host(): crew_out(id)
func host_lost() -> void: save_char(); get_parent().to_menu("Хост покинул игру. Персонаж сохранён.")

# ================= геометрия =================
func gy(x: float, z: float) -> float:
	var k := Vector2i(floori(x/2), floori(z/2)); var h := world.h(x,z)
	if floors.has(k): h = maxf(h,floors[k])
	if lifts.has(k): h = maxf(h,lifts[k])
	if absf(x-world.pier.x) < 9.5 and absf(z-world.pier.y) < 9.5: h = maxf(h,world.on_pier(x,z))
	if ramps.has(k): var q: Array = ramps[k]; var f := _rf(q[1]); h = maxf(h,q[0]+1.2*clampf(((x-k.x*2-1)*f.x+(z-k.y*2-1)*f.y)*.54+.5,0,1))
	return h
static func _rf(r) -> Vector2i: return [Vector2i(0,1),Vector2i(1,0),Vector2i(0,-1),Vector2i(-1,0)][posmod(roundi(r),4)]
func step(a: Vector3, b: Vector3) -> Vector3: # на помост без лестницы не войти, с лестницы сквозь перила не выйти
	if absf(b.x-world.pier.x) < 9.5 and absf(b.z-world.pier.y) < 9.5 and world.on_pier(b.x,b.z) > -8.0 and gy(b.x,b.z)-gy(a.x,a.z) > .55: # с воды на мостки не запрыгнуть
		if gy(b.x,a.z)-gy(a.x,a.z) < .55: return Vector3(b.x,b.y,a.z)
		if gy(a.x,b.z)-gy(a.x,a.z) < .55: return Vector3(a.x,b.y,b.z)
		return Vector3(a.x,b.y,a.z)
	if lifts.is_empty() and ramps.is_empty(): return b
	var ca := Vector2i(floori(a.x/2),floori(a.z/2)); var cb := Vector2i(floori(b.x/2),floori(b.z/2))
	if not (lifts.has(ca) or lifts.has(cb) or ramps.has(ca) or ramps.has(cb)): return b
	if _stepok(a,b): return b
	var c := Vector3(b.x,b.y,a.z); if _stepok(a,c): return c
	c = Vector3(a.x,b.y,b.z); if _stepok(a,c): return c
	return Vector3(a.x,b.y,a.z)
func _stepok(a: Vector3, b: Vector3) -> bool:
	if gy(b.x,b.z)-gy(a.x,a.z) > .62: return false
	var ca := Vector2i(floori(a.x/2),floori(a.z/2)); var cb := Vector2i(floori(b.x/2),floori(b.z/2)); var d := cb-ca
	for c in ([ca,cb] if ca != cb else [cb]):
		if not ramps.has(c): continue
		var f := _rf(ramps[c][1]); var s := Vector2i(f.y,-f.x); var l: float = (b.x-c.x*2-1)*s.x+(b.z-c.y*2-1)*s.y; var l0: float = (a.x-c.x*2-1)*s.x+(a.z-c.y*2-1)*s.y; var o: Vector2i = c+s*(1 if l > 0 else -1); var wide: bool = ramps.has(o) and _rf(ramps[o][1]) == f
		if d.x*s.x+d.y*s.y != 0 and not (ramps.has(ca) and ramps.has(cb) and _rf(ramps[ca][1]) == _rf(ramps[cb][1])): return false
		if absf(l) > .62 and c == cb and not wide and (absf(l) > absf(l0)+.0001 or ca != cb): return false
	return true
func night() -> float: var f := fposmod(S.t/DAY,1.0); return clampf(1-smoothstep(.20,.28,f)+smoothstep(.76,.84,f), 0, 1)
func day() -> int: return int(S.t/DAY)+1
func aim_yaw() -> float: var q: Vector3 = tgt3 if tgt3 != null else aim; return atan2(q.x-me.position.x, q.z-me.position.z)
func aim3() -> Vector3: return tgt3 if tgt3 != null else Vector3(aim.x,gy(aim.x,aim.z)+.35,aim.z)
func _find_tgt(o: Vector3, dir: Vector3) -> void: # цель, которой касается луч из камеры: так можно бить и по летящей птице
	tgt3 = null; var w: Dictionary = me.eqd("r"); if not w.get("t","") in ["bow","missile"] and me.hold_i < 0: return
	var bd := 1e9
	for id in mobs:
		var m: Mob = mobs[id]; if m.dead: continue
		var c: Vector3 = m.position+Vector3(0,.3 if m.def.ai == "bird" else .7+m.def.r*.6,0); var k := (c-o).dot(dir); var ds: float = (o+dir*k).distance_to(c)-m.def.r-(.55 if m.def.ai == "bird" else .25)
		if ds < 0 and ds < bd: bd = ds; tgt3 = c+(m.vel*Vector3(1,0,1)*0.0)
var kickv := Vector3.ZERO
func kick(dir: Vector3, a: float) -> void: kickv += dir*a # камера чуть подаётся вслед за попаданием
func cam_shake(p: Vector3, a: float) -> void: if me: shake = minf(.9, shake+a*clampf(1-p.distance_to(me.position)/40,0,1))
func cam_snap() -> void: cam.position = me.position+_co(); cam.look_at(me.position+Vector3(0,.8,0))
var bz := 0.0
var bwait := false
var rip: Ripple # живая вода
var cyaw := 0.0            # поворот камеры
var cpit := 0.0            # наклон: добавка к обычному углу
var orbit := false
var mpos := Vector2.ZERO
var occ := 0.0             # насколько камеру поднял обрыв, чтобы не терять героя в ущелье
func _occ(d: float) -> void:
	var o := me.position+Vector3(0,1.0,0); var u := Vector2(sin(cyaw),cos(cyaw)); var sd := Vector2(u.y,-u.x)*.7; var need := 0.0
	for k in range(1,16):
		var t := k*1.1; var x := o.x+u.x*t; var z := o.z+u.y*t; var g: float = maxf(world.h(x,z),minf(world.h(x+sd.x,z+sd.y),world.h(x-sd.x,z-sd.y)))
		var a := atan2(g+.5-o.y,t)
		if a > need and t < cos(a)*(zoom+bz): need = a # дальше самой камеры земля не мешает
	var w := clampf(need+.05-(.8868+cpit),0.0,.62) if need > 0 else 0.0
	occ = lerpf(occ,w,minf(1,d*(3.5 if w > occ else 1.6))); if occ < .002 and w == 0.0: occ = 0.0
func _co() -> Vector3:
	if cyaw == 0.0 and cpit == 0.0 and occ < .002: return Vector3(0, .775, .632)*(zoom+bz)
	var P := clampf(.8868+cpit+occ,.56,1.5); return Vector3(sin(cyaw)*cos(P),sin(P),cos(cyaw)*cos(P))*(zoom+bz)
func _orbit(d: float) -> void: # держишь Alt и ведёшь мышь: осматриваешься; вне стройки камера сама вернётся
	var on: bool = Input.is_physical_key_pressed(KEY_ALT) and not ui.modal() and not get_tree().paused
	if on and not orbit: orbit = true; mpos = get_viewport().get_mouse_position(); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif orbit and not on: orbit = false; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN if Main.G.cur else Input.MOUSE_MODE_VISIBLE; get_viewport().warp_mouse(mpos)
	if not orbit and not building: # отпустил Alt: сначала мягко трогается, потом мягко встаёт на место
		oback = minf(1.0,oback+d*1.6); var k := 1.0-exp(-d*3.2*oback); tyaw = lerpf(wrapf(tyaw,-PI,PI),0.0,k); tpit = lerpf(tpit,0.0,k); if absf(tyaw) < .0015 and absf(tpit) < .0015: tyaw = 0.0; tpit = 0.0
	else: oback = 0.0
	var q := 1.0-exp(-d*9.0); cyaw = wrapf(cyaw+wrapf(tyaw-cyaw,-PI,PI)*q,-PI,PI); cpit = lerpf(cpit,tpit,q)
	if tyaw == 0.0 and tpit == 0.0 and absf(cyaw) < .0015 and absf(cpit) < .0015: cyaw = 0.0; cpit = 0.0
var tyaw := 0.0 # куда просит мышь; камера догоняет это плавно
var tpit := 0.0
var oback := 0.0
func hitstop(t: float) -> void:
	if multiplayer.get_peers().size(): return
	Engine.time_scale = .12; get_tree().create_timer(t, true, false, true).timeout.connect(func(): Engine.time_scale = tscale)
func near_fire(p: Vector3, r: float) -> bool:
	for id in _bnear(p, r): if DB.B[S.builds[id].t].has("fire") and not S.builds[id].get("out",false): return true
	for i in 3: if S.flags.has("beac%d" % i): for q in world.info.st: if q[0] == "beacon" and q[5] == str(i) and Vector2(p.x-q[1],p.z-q[2]).length() < r+2: return true
	if life and life.warm_at(p,r): return true
	return Vector2(p.x+2, p.z-599).length() < r or false
func safe(p: Vector3) -> bool:
	if world.biome(p.x,p.z) == 7: return true
	if near_fire(p, 6.5): return true
	for id in _bnear(p, 22): if DB.B[S.builds[id].t].has("safe"): return true
	return Vector2(p.x+64, p.z-593).length() < 22
func _bnear(p: Vector3, r: float) -> Array:
	var o := []
	for gx in range(floori((p.x-r)/4), floori((p.x+r)/4)+1):
		for gz in range(floori((p.z-r)/4), floori((p.z+r)/4)+1):
			for id in bcell.get(Vector2i(gx,gz), []): if Vector2(S.builds[id].x-p.x, S.builds[id].z-p.z).length() <= r: o.append(id)
	return o
func build_near(p: Vector3, r: float) -> int:
	var b := 0; var bd := r
	for id in _bnear(p, r+.6):
		var q: Dictionary = S.builds[id]; var d := Vector2(q.x-p.x, q.z-p.z).length()+(.5 if DB.B[q.t].snap == "cell" else 0.0)
		if d < bd: bd = d; b = id
	return b
var yard := {}; var yard_n := -1; var yard_t := 0.0 # клетки 4 на 4 м, что считаются двором
func calm() -> bool: # первые часы: пока не пройдено обучение и нет костра с верстаком, хищники держатся вдали от лагеря
	if S.get("calm",0): return false
	var fire_ := false; var bench := false
	for id in S.builds: var t: String = S.builds[id].t; fire_ = fire_ or t == "b_campfire"; bench = bench or t == "b_workbench"
	if S.t > DAY*1.7 or S.stage > 3 or fire_ and bench and not ui.tut.on(): S["calm"] = 1; return false
	return true
func in_base(p: Vector3) -> bool: # обжитое место: здесь никто не появляется, сколько бы двор ни занимал
	if yard_n != S.builds.size() and Time.get_ticks_msec() > yard_t: _yard()
	return yard.has(Vector2i(floori(p.x/4),floori(p.z/4))) or _bnear(p,13).size() >= 3
func _yard() -> void: # всё рядом с постройками и всё, что ими окружено
	yard_n = S.builds.size(); yard_t = Time.get_ticks_msec()+4000; yard.clear(); var near := {}
	for id in S.builds: var b: Dictionary = S.builds[id]; if (b.t in ["b_boat","b_boat4","b_snare","b_campfire"] or b.has("on")): continue; near[Vector2i(floori(b.x/4),floori(b.z/4))] = near.get(Vector2i(floori(b.x/4),floori(b.z/4)),0)+1
	for c in near: # одинокий факел в лесу двором не считается
		var k := 0; for x in range(-3,4): for y in range(-3,4): k += near.get(c+Vector2i(x,y),0)
		if k >= 3: for x in range(-3,4): for y in range(-3,4): if x*x+y*y <= 10: yard[c+Vector2i(x,y)] = 1
	if yard.is_empty(): return
	var lo := Vector2i(1<<20,1<<20); var hi := -lo; for c in yard: lo = Vector2i(mini(lo.x,c.x),mini(lo.y,c.y)); hi = Vector2i(maxi(hi.x,c.x),maxi(hi.y,c.y))
	lo -= Vector2i.ONE; hi += Vector2i.ONE; if (hi.x-lo.x)*(hi.y-lo.y) > 40000: return # лагеря в разных концах острова: хватит и окрестностей
	var out := {lo:1}; var st := [lo] # заливаем снаружи; куда не затекло, то внутри
	while st.size():
		var c: Vector2i = st.pop_back()
		for q in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
			var e: Vector2i = c+q; if e.x < lo.x or e.y < lo.y or e.x > hi.x or e.y > hi.y or out.has(e) or yard.has(e): continue
			out[e] = 1; st.append(e)
	var ins := []; for x in range(lo.x,hi.x+1): for y in range(lo.y,hi.y+1): var c := Vector2i(x,y); if not out.has(c) and not yard.has(c): ins.append(c)
	if ins.size() < 1500: for c in ins: yard[c] = 1
func under_roof(p: Vector3) -> bool:
	if world.indoor(p): return true
	if not roofs.has(Vector2i(floori(p.x/2), floori(p.z/2))): return false
	var po := 0; for id in _bnear(p,4.6): if S.builds[id].t in ["b_pillar","b_pillar2"]: po += 1
	if po >= 2: return true # навес на столбах тоже укрывает
	var n := 0
	for d in [Vector3(1,0,0),Vector3(-1,0,0),Vector3(0,0,1),Vector3(0,0,-1)]:
		for i in 7: 
			var c := Vector2i(floori(p.x/2)+int(d.x)*i, floori(p.z/2)+int(d.z)*i); var k: Vector3i
			if d.x > 0: k = Vector3i(c.x+1,c.y,1)
			elif d.x < 0: k = Vector3i(c.x,c.y,1)
			elif d.z > 0: k = Vector3i(c.x,c.y+1,0)
			else: k = Vector3i(c.x,c.y,0)
			if walls.has(k): n += 1; break
	return n >= 3
func comfort(p: Vector3) -> int:
	var k := {}
	for id in _bnear(p, 9): if DB.B[S.builds[id].t].has("comfort"): k[DB.B[S.builds[id].t].comfort] = 1
	return k.size()+(2 if under_roof(p) else 0)
func _seg(b: Dictionary) -> Array: # концы стены
	var v := Vector2(1,0) if int(b.r)%2 == 0 else Vector2(0,1)
	return [Vector2(b.x,b.z)-v, Vector2(b.x,b.z)+v]
func push_builds(p: Vector3, r: float) -> Vector3:
	for gx in range(floori((p.x-2.6)/4), floori((p.x+2.6)/4)+1):
		for gz in range(floori((p.z-2.6)/4), floori((p.z+2.6)/4)+1):
			for id in bcell.get(Vector2i(gx,gz), []):
				var b: Dictionary = S.builds[id]; var D: Dictionary = DB.B[b.t]; if b.has("on"): continue
				if D.snap == "edge":
					if DB.B[b.t].has("door") and b.get("open",false) or DB.B[b.t].has("pass"): 
						for e in _seg(b): var c: Vector2 = e.lerp(Vector2(b.x,b.z), .2); p = _pc(p, c.x, c.y, r+.2)
						continue
					var s := _seg(b); var q := Vector2(p.x,p.z); var c := Geometry2D.get_closest_point_to_segment(q, s[0], s[1]); p = _pc(p, c.x, c.y, r+.12)
				elif D.has("bx"): # прямоугольная мебель и загоны
					var a: float = b.r*PI/4; var ux := Vector2(cos(a),-sin(a)); var uz := Vector2(sin(a),cos(a)); var v := Vector2(p.x-b.x,p.z-b.z); var l := Vector2(v.dot(ux),v.dot(uz)); var hx: float = D.bx[0]; var hz: float = D.bx[1]
					if absf(l.x) < hx+r and absf(l.y) < hz+r:
						var c := Vector2(clampf(l.x,-hx,hx),clampf(l.y,-hz,hz)); var e := l-c; var el := e.length()
						if el > .0001: 
							if el < r: l = c+e/el*r
						elif hx-absf(l.x) < hz-absf(l.y): l.x = (hx+r)*(1 if l.x > 0 else -1)
						else: l.y = (hz+r)*(1 if l.y > 0 else -1)
						v = ux*l.x+uz*l.y; p.x = b.x+v.x; p.z = b.z+v.y
				elif D.rad > 0: p = _pc(p, b.x, b.z, r+D.rad)
	return p
func _pc(p: Vector3, x: float, z: float, R: float) -> Vector3:
	var dx := p.x-x; var dz := p.z-z; var d2 := dx*dx+dz*dz
	if d2 < R*R and d2 > .00001: var d := sqrt(d2); p.x += dx/d*(R-d); p.z += dz/d*(R-d)
	return p
func wall_at(p: Vector3) -> bool:
	for gx in range(floori((p.x-1)/4), floori((p.x+1)/4)+1):
		for gz in range(floori((p.z-1)/4), floori((p.z+1)/4)+1):
			for id in bcell.get(Vector2i(gx,gz), []):
				var b: Dictionary = S.builds[id]
				if DB.B[b.t].snap == "edge" and not b.t in ["b_half","b_rail","b_fence","b_hedge","b_gate2"] and not DB.B[b.t].has("pass") and not b.get("open",false): var s := _seg(b); if Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z), s[0], s[1]).distance_to(Vector2(p.x,p.z)) < .2: return true
	return false

# ================= стройка =================
func build_mode(on: bool) -> void:
	if on == building: return
	building = on; stop_move(); brot = roundf(brot)
	if ghost: ghost.queue_free(); ghost = null
	ui.show_build(on); btype = ""; bok = {"ok":false}
	if on and not ui.modal(): ui.open_build.call_deferred()
const B_ROOF := {"b_roof":1,"b_roof2":1,"b_roof3":1}
const B_FLOOR := {"b_floor":1,"b_floor2":1}
func set_btype(t: String) -> void:
	stop_move(); btype = t; bwait = true
	if ghost: ghost.queue_free()
	ghost = Lib.inst(DB.B[t].m, "ghost"); ghost.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(ghost)
	if DB.B[t].has("ramp"): ghost.add_child(_arrow())
func _arrow() -> MeshInstance3D: # стрелка над лестницей: куда поднимается
	var m := MeshInstance3D.new(); var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := Vector3(0,1.2,1.84)/1.84
	for q in [[Vector3(-.09,0,-.6),Vector3(.09,0,-.6),Vector3(.09,0,.25)],[Vector3(-.09,0,-.6),Vector3(.09,0,.25),Vector3(-.09,0,.25)],[Vector3(-.28,0,.25),Vector3(.28,0,.25),Vector3(0,0,.72)]]: for v in q: st.set_normal(Vector3.UP); st.add_vertex(Vector3(v.x,1.35+v.z*k.y,v.z))
	m.mesh = st.commit(); var mt := StandardMaterial3D.new(); mt.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; mt.albedo_color = Color(1,.86,.45,.95); mt.cull_mode = BaseMaterial3D.CULL_DISABLED; mt.no_depth_test = true; mt.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.material_override = mt; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; return m
func can_pay(c: Dictionary) -> bool:
	if ui.dev.free: return true
	for k in c: if total(k) < c[k]: return false
	return true
const BOXR := 18.0   # из сундуков на таком расстоянии берутся материалы для крафта, стройки и починки
const CAMPR := 45.0
func camp_lv(p: Vector3) -> int: # ступень лучшего верстака, в чей лагерь попадает точка
	var lv := 0
	for id in S.builds: var b: Dictionary = S.builds[id]; if b.t == "b_workbench" and Vector2(b.x-p.x,b.z-p.z).length() < CAMPR: lv = maxi(lv,int(b.get("lv",1)))
	return lv
var bxc := []; var bxt := -1.0
func _boxes_() -> Array: # сундуки, из которых берутся материалы: рядом, а с бронзовым верстаком во всём лагере
	if absf(tms-bxt) < .25: return bxc.filter(func(id): return S.builds.has(id))
	bxt = tms; bxc = _bnear(me.position,BOXR)
	for id in S.builds:
		var b: Dictionary = S.builds[id]; if b.t != "b_workbench" or b.get("lv",1) < 2 or Vector2(b.x-me.position.x,b.z-me.position.z).length() > CAMPR: continue
		for k in _bnear(Vector3(b.x,0,b.z),CAMPR): if not k in bxc: bxc.append(k)
	return bxc
func sort_tile() -> void: # плитка раскладывает сумку по сундукам, где такая вещь уже есть. Быстрый доступ, оружие и снаряжение не трогает
	var L := _boxes_().filter(func(k): return S.boxes.has(str(k)) and S.boxes[str(k)] is Array); var n := 0; var free := {}
	for i in range(8,32):
		var s = me.inv[i]; if s == null or s.get("e",false) or not DB.I[s.id].t in ["mat","food","potion","ammo","offer","kit","throw","live"]: continue
		for k in L:
			var b: Array = S.boxes[str(k)]; if not b.any(func(q): return q and q.id == s.id): continue
			var room := 0; for q in b: room += DB.I[s.id].st if q == null else (DB.I[s.id].st-int(q.n) if q.id == s.id else 0)
			room -= free.get([k,s.id],0); if room < s.n: continue
			free[[k,s.id]] = free.get([k,s.id],0)+s.n; me.inv[i] = null; n += s.n; Net.ask("box_put",[str(k),{"id":s.id,"n":s.n,"q":s.get("q",1)}]); break
	if n > 0: ui.dirty = true; ui.toast("Разложено по сундукам: %d" % n); Snd.play("chest",me.position,-4); fx.burst(me.position+Vector3(0,.2,0),Color("6ff0e0"),10,.04,1.8,.5,1,true)
func in_boxes(id: String) -> int: return total(id)-me.count(id)
func box_n() -> int:
	var n := 0; for b in _boxes_(): if DB.B[S.builds[b].t].has("box"): n += 1
	return n
func total(id: String) -> int:
	var n := me.count(id)
	for b in _boxes_(): if S.boxes.has(str(b)): for s in S.boxes[str(b)]: if s and s.id == id: n += s.n
	return n
func pay(c: Dictionary) -> void:
	if ui.dev.free: return
	for k in c:
		var n: int = me.remove(k, c[k])
		for b in _boxes_():
			if n <= 0: break
			if S.boxes.has(str(b)): 
				var have := 0
				for s in S.boxes[str(b)]: if s and s.id == k: have += s.n
				var u := mini(have, n); if u > 0: Net.ask("box_use", [str(b), k, u]); n -= u
func _place_calc() -> void:
	var own = S.builds.get(moving) if moving > 0 else null; var pil := false
	if moving > 0 and own == null: stop_move()
	var D: Dictionary = DB.B[btype]; var p := aim; var r := 0.0; var y := 0.0; var ok := true; var why := ""; var c := Vector2i(floori(p.x/2), floori(p.z/2))
	if D.snap == "cell":
		p = Vector3(c.x*2+1, 0, c.y*2+1); y = _cell_y(c); r = roundf(brot)
		var occ := roofs.has(c) if B_ROOF.has(btype) else (ramps.has(c) if D.has("ramp") else lifts.has(c) or floors.has(c) and not D.has("lift")); if D.has("lift") or D.has("ramp"): y = _lift_y(c,D,r)
		if (D.has("lift") and ramps.has(c) or D.has("ramp") and lifts.has(c)): ok = false
		if occ and not (own and floori(own.x/2) == c.x and floori(own.z/2) == c.y): ok = false
	elif D.snap == "edge":
		var fx_ := p.x/2-c.x; var fz := p.z/2-c.y; var m := minf(minf(fx_,1-fx_), minf(fz,1-fz)); var k: Vector3i
		if m == fx_: k = Vector3i(c.x,c.y,1)
		elif m == 1-fx_: k = Vector3i(c.x+1,c.y,1)
		elif m == fz: k = Vector3i(c.x,c.y,0)
		else: k = Vector3i(c.x,c.y+1,0)
		if k.z == 1: p = Vector3(k.x*2,0,k.y*2+1); r = 1; y = maxf(_cell_y(Vector2i(k.x,k.y),true), _cell_y(Vector2i(k.x-1,k.y),true))
		else: p = Vector3(k.x*2+1,0,k.y*2); r = 0; y = maxf(_cell_y(Vector2i(k.x,k.y),true), _cell_y(Vector2i(k.x,k.y-1),true))
		if y < -50: y = world.h(p.x,p.z)
		if walls.has(k) and walls[k] != moving: ok = false
	else:
		r = brot; y = gy(p.x,p.z)
		if btype in ["b_torch","b_banner","b_lamp"]:
			for id in _bnear(p,1.1): if S.builds[id].t in ["b_pillar","b_pillar2"]: var pq: Dictionary = S.builds[id]; var dr2 := Vector2(p.x-pq.x,p.z-pq.z); dr2 = dr2.normalized()*.24 if dr2.length() > .05 else Vector2(0,.24); p.x = pq.x+dr2.x; p.z = pq.z+dr2.y; y = pq.y; pil = true; break # факел и знамя крепятся к столбу
		if D.has("wall"): # картины и полки вешаются на ближайшую стену лицом к герою
			var bd := 1.25; var hit := false
			for id in _bnear(p,2.4):
				var q: Dictionary = S.builds[id]; var W: Dictionary = DB.B[q.t]; if W.snap != "edge" or W.has("pass") or W.has("door") or q.t in ["b_half","b_rail","b_fence","b_hedge"]: continue
				var s := _seg(q); var cp := Geometry2D.get_closest_point_to_segment(Vector2(p.x,p.z),s[0],s[1]); var dd := cp.distance_to(Vector2(p.x,p.z)); if dd > bd: continue
				bd = dd; hit = true; var h: bool = int(q.r)%2 == 0; var sd: float = signf(me.position.z-q.z) if h else signf(me.position.x-q.x); var th := .27 if "stone" in q.t else (.20 if q.t == "b_log" else .13)
				bok = {"x":cp.x if h else q.x+sd*th,"z":q.z+sd*th if h else cp.y,"y":q.y,"r":(0.0 if sd > 0 else 4.0) if h else (2.0 if sd > 0 else 6.0)}
			if hit: p = Vector3(bok.x,p.y,bok.z); y = bok.y; r = bok.r; pil = true
			else: ok = false
		if D.has("under") and not under_roof(p): ok = false
		for id in _bnear(p, 3.4): var q: Dictionary = S.builds[id]; if id != moving and not pil and DB.B[q.t].rad > 0 and D.rad > 0 and Vector2(q.x-p.x,q.z-p.z).length() < DB.B[q.t].rad+D.rad-.1: ok = false; why = "Тесно: рядом уже что-то стоит."
	if D.has("box") and D.rad < .66 and moving == 0: # сундук на корму лодки
		var bt := boat_slot(p); if bt > 0: var q: Dictionary = S.builds[bt]; var a_: float = q.r*PI/4; var cz: float = DB.B[q.t].cargo; bok = {"x":q.x+sin(a_)*cz,"y":.14,"z":q.z+cos(a_)*cz,"r":q.r,"ok":p.distance_to(me.position) < 11,"on":bt}; if ghost: ghost.position = Vector3(bok.x,.16,bok.z); ghost.rotation = Vector3(0,a_,0); ghost.material_override = Lib.pmat("ghost") if bok.ok and can_pay(D.in) else Lib.pmat("bad")
		if bt > 0: return
	if ok and taken(btype,p.x,y,p.z,r,moving): ok = false; why = "Здесь такое уже стоит."
	if ok and B_ROOF.has(btype) and not roof_ok(c,moving): ok = false; why = "Кровле нужна опора: стена, столб или закреплённая кровля рядом (не дальше двух клеток)."
	if ok and D.has("ramp") and y-world.h(p.x,p.z) > 7.3: ok = false; why = "Выше уже не удержится."
	if D.has("boat"):
		y = .0; ok = ok and world.biome(p.x,p.z) != 7; var a2 := r*PI/4; for k in [-.42,0.0,.42]: if world.h(p.x+sin(a2)*D.L*k,p.z+cos(a2)*D.L*k) > -.50: ok = false; why = "Лодке нужна вода поглубже."
	elif y < -.2: ok = false
	if world.biome(p.x,p.z) == 7: ok = false
	elif p.distance_to(me.position) > 11: ok = false; why = "Подойди ближе."
	for k in world.info.poi: var q: Dictionary = world.info.poi[k]; if k.begins_with("circle") and Vector2(q.x-p.x,q.z-p.z).length() < q.r: ok = false
	for i in world.near_props(p, 1.3 if D.snap != "edge" else .7): if DB.P.has(world.ptype(i)) and DB.P[world.ptype(i)][3] > 0: ok = false; why = "Мешает: сначала убери %s." % ("дерево" if world.ptype(i).begins_with("tree") else "камень" if world.ptype(i).begins_with("rock") or world.ptype(i).begins_with("ore") else "то, что здесь растёт")
	bok = {"x":p.x,"y":y,"z":p.z,"r":r,"ok":ok,"why":why}
	if ghost: ghost.position = Vector3(p.x,y+.02,p.z); ghost.rotation = Vector3(0,r*PI/2 if D.snap != "free" else r*PI/4,0); _tilt(ghost,D); ghost.material_override = Lib.pmat("ghost") if ok and (moving > 0 or can_pay(D.in)) else Lib.pmat("bad")
func _tilt(n: Node3D, D: Dictionary) -> void: # дорожка ложится по склону
	if not D.has("flat"): return
	var p := n.position; if lifts.has(Vector2i(floori(p.x/2),floori(p.z/2))): return
	var u := Vector3(world.h(p.x-.7,p.z)-world.h(p.x+.7,p.z),1.4,world.h(p.x,p.z-.7)-world.h(p.x,p.z+.7)).normalized(); n.basis = Basis(Quaternion(Vector3.UP,u))*n.basis
func _lift_y(c: Vector2i, D: Dictionary, r: float) -> float: # помост равняется на соседей и лестницы, лестница ищет, куда ей вести
	if D.has("ramp"):
		var f := _rf(r)
		if ramps.has(c-f) and _rf(ramps[c-f][1]) == f: return ramps[c-f][0]+1.2 # продолжаем марш вверх
		if ramps.has(c+f) and _rf(ramps[c+f][1]) == f: return ramps[c+f][0]-1.2 # или вниз
		if floors.has(c): return floors[c]
		if lifts.has(c+f): return lifts[c+f]-1.2
		if lifts.has(c-f): return lifts[c-f]
		if ramps.has(c+Vector2i(f.y,-f.x)): return ramps[c+Vector2i(f.y,-f.x)][0]
		if ramps.has(c-Vector2i(f.y,-f.x)): return ramps[c-Vector2i(f.y,-f.x)][0]
		if floors.has(c-f): return floors[c-f]
		return _cell_y(c)
	for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: if ramps.has(c+d) and _rf(ramps[c+d][1]) == -d: return ramps[c+d][0]
	for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: if lifts.has(c+d): return lifts[c+d]-1.2
	return _cell_y(c)
func _cell_y(c: Vector2i, soft := false) -> float:
	if lifts.has(c): return lifts[c]
	if soft and ramps.has(c): return ramps[c][0]
	if floors.has(c): return floors[c]
	for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: if floors.has(c+d): return floors[c+d]
	for k in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1),Vector3i(c.x,c.y+1,0)]: if walls.has(k): return S.builds[walls[k]].y
	var m := -99.0
	for a in 3: for b in 3: m = maxf(m, world.h(c.x*2+a, c.y*2+b))
	return ceilf(m*4)/4+.06
func taken(t: String, x: float, y: float, z: float, r: float, but := 0) -> bool: # место уже занято такой же или похожей постройкой. Проверяют и игрок, и хост
	var D: Dictionary = DB.B[t]; var p := Vector3(x,0,z); var c := Vector2i(floori(x/2),floori(z/2))
	if D.snap == "cell":
		for id in _bnear(Vector3(c.x*2+1,0,c.y*2+1),.5):
			if id == but: continue
			var q: Dictionary = S.builds[id]; var W: Dictionary = DB.B[q.t]; if W.snap != "cell" or Vector2i(floori(q.x/2),floori(q.z/2)) != c: continue
			if B_ROOF.has(t) == B_ROOF.has(q.t) and (B_FLOOR.has(t) == B_FLOOR.has(q.t) or D.has("ramp") and W.has("ramp") or W.has("ramp")): return true
		return false
	if D.snap == "edge": var k := _wkey({"x":x,"z":z,"r":r}); return walls.has(k) and walls[k] != but
	var o: Array = D.get("occ",[]); var R: float = o[1] if o.size() else D.rad; var K: String = o[0] if o.size() else "solid"
	for id in _bnear(p,R+2.6):
		if id == but: continue
		var q: Dictionary = S.builds[id]; var W: Dictionary = DB.B[q.t]; if W.snap != "free" or q.has("on"): continue
		var oo: Array = W.get("occ",[]); var RR: float = oo[1] if oo.size() else W.rad; var KK: String = oo[0] if oo.size() else "solid"; var d := Vector2(q.x-x,q.z-z).length()
		if K != KK and not (K in ["solid","low"] and KK in ["solid","low"]): continue
		if K == "hang":
			if d < (R+RR)*.92 and (d < .35 or absf(angle_difference(q.r*PI/4,r*PI/4)) < .5): return true
		elif d < (R+RR)*(.80 if K in ["rug","path"] else 1.0)-.1 and (R > 0 and RR > 0): return true
		elif d < .22: return true # факел в факел
	return false
func try_place() -> void:
	if btype == "": ui.open_build(); return
	var D: Dictionary = DB.B[btype]
	if not bok.get("ok",false): ui.toast(bok.get("why","") if bok.get("why","") != "" else "Здесь не встанет."); Snd.play("ui_fail",null,-6); return
	if moving > 0: Net.ask("move",[moving,bok.x,bok.y,bok.z,bok.r]); me._act("build",.42); me.lock = .28; stop_move(); return
	if not can_pay(D.in): ui.toast("Не хватает материалов."); Snd.play("ui_fail",null,-6); return
	pay(D.in); Net.ask("place", [btype, bok.x, bok.y, bok.z, bok.r, me.info.trait == "eng", bok.get("on",0)]); me._act("build",.42); me.lock = .28; me.xp("craft", .6)
var moving := 0            # id постройки, которую переносим молотом
func start_move() -> void:
	if moving > 0: stop_move(); return
	var b := build_near(aim,1.6)
	if b <= 0: ui.toast("Наведи молот на постройку, которую хочешь передвинуть."); Snd.play("ui_fail",null,-8); return
	set_btype(S.builds[b].t); moving = b; brot = S.builds[b].r; if bnodes.has(b): bnodes[b].visible = false
	Snd.play("ui_pick",null,-3); ui.toast("Переносим: %s. [ЛКМ] поставить, колесо крутит, [C] отмена" % DB.nm(S.builds[b].t))
func stop_move() -> void:
	if moving > 0 and bnodes.has(moving): bnodes[moving].visible = true
	moving = 0
func try_unbuild() -> void:
	var b := build_near(aim, 1.6)
	if b > 0: Net.ask("unbuild", [b]); me.xp("craft",-.6)
	else: raid.pull(aim)
func crew_of(id: int) -> Array:
	var n: int = DB.B[S.builds[id].t].seats.size(); var c: Array = S.builds[id].get("crew",[]).duplicate(); c.resize(n); for i in n: if c[i] == null or not players.has(c[i]): c[i] = 0
	return c
func crew_out(pid: int) -> void:
	for id in S.builds:
		if not DB.B[S.builds[id].t].has("boat"): continue
		var c := crew_of(id); var i := c.find(pid); if i < 0: continue
		c[i] = 0; if c[0] == 0: for j in range(1,c.size()): if c[j] != 0: c[0] = c[j]; c[j] = 0; break
		Net.all("crew",[id,c])
func boat_slot(p: Vector3) -> int: # лодка рядом с прицелом, у которой корма свободна
	for id in _bnear(p,2.9):
		var q: Dictionary = S.builds[id]; if not DB.B[q.t].has("boat"): continue
		var fr := true; for k in S.builds: if S.builds[k].get("on",0) == id: fr = false
		if fr: return id
	return 0
const NOSUP := ["b_half","b_rail","b_fence","b_hedge","b_barr","b_gate2","b_arbor"]
func _roof_base(c: Vector2i, but := 0) -> bool: # стена по краю клетки или столб в ней
	for k in [Vector3i(c.x,c.y,0),Vector3i(c.x,c.y,1),Vector3i(c.x+1,c.y,1),Vector3i(c.x,c.y+1,0)]: if walls.has(k) and walls[k] != but and S.builds.has(walls[k]) and not S.builds[walls[k]].t in NOSUP: return true
	for id in _bnear(Vector3(c.x*2+1,0,c.y*2+1),1.6): if id != but and S.builds[id].t in ["b_pillar","b_pillar2","b_fireplace"]: return true
	return false
func roof_ok(c: Vector2i, but := 0) -> bool: # держится сама или через соседнюю кровлю, вылет до двух клеток
	var lay := [c]; var seen := {c:1}
	for depth in 3:
		var nx := []
		for q in lay:
			if _roof_base(q,but): return true
			for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: var e: Vector2i = q+d; if not seen.has(e) and roofs.has(e) and roofs[e] != but: seen[e] = 1; nx.append(e)
		lay = nx
	return false
func _roofs_fall(x: float, z: float) -> void: # убрали опору: кровля без поддержки рушится. Кровли из старых версий не трогаем
	for tr in 24:
		var bad := 0
		for id in _bnear(Vector3(x,0,z),9.0): var q: Dictionary = S.builds[id]; if B_ROOF.has(q.t) and q.has("s") and not roof_ok(Vector2i(floori(q.x/2),floori(q.z/2))): bad = id; break
		if bad == 0: return
		var q: Dictionary = S.builds[bad]; for k in DB.B[q.t].in: _drop(k,DB.B[q.t].in[k],Vector3(q.x,0,q.z))
		Net.all("unbuild",[bad,1])
func _wkey(b: Dictionary) -> Vector3i: return Vector3i(roundi(b.x/2), floori(b.z/2), 1) if int(b.r)%2 == 1 else Vector3i(floori(b.x/2), roundi(b.z/2), 0)
func _bnode(id: int) -> void:
	var b: Dictionary = S.builds[id]; var D: Dictionary = DB.B[b.t]; var n := Lib.inst(D.m if b.get("lv",1) < 2 else D.m+str(int(b.lv))); add_child(n); n.position = Vector3(b.x,b.y,b.z); n.rotation.y = b.r*PI/2 if D.snap != "free" else b.r*PI/4; bnodes[id] = n; var k := Vector2i(floori(b.x/4), floori(b.z/4))
	if not bcell.has(k): bcell[k] = []
	bcell[k].append(id)
	if B_FLOOR.has(b.t): floors[Vector2i(floori(b.x/2),floori(b.z/2))] = b.y
	if B_ROOF.has(b.t): roofs[Vector2i(floori(b.x/2),floori(b.z/2))] = id
	if D.has("lift"): lifts[Vector2i(floori(b.x/2),floori(b.z/2))] = b.y+D.lift
	if D.has("ramp"): ramps[Vector2i(floori(b.x/2),floori(b.z/2))] = [b.y,b.r,id]
	_tilt(n,D); if D.has("pen"): farm.on_node(id,n)
	if D.has("drape"): _drape(n,b)
	if D.has("ramp"): _stair(id); for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: var e: Vector2i = Vector2i(floori(b.x/2),floori(b.z/2))+d; if ramps.has(e): _stair(ramps[e][2])
	if D.has("lift"): _legs(n,b,[[-.9,-.9],[.9,-.9],[-.9,.9],[.9,.9]],-1.35)
	if b.t == "b_boat4": _light(n,"ffcf8a",1.4,6,1.35); n.get_child(n.get_child_count()-1).position.z = 2.9
	if D.has("boat"): for s in [-1,1]: var ob := Lib.inst("oar"); ob.name = "oarL" if s > 0 else "oarR"; n.add_child(ob); ob.top_level = false
	if D.snap == "edge": walls[_wkey(b)] = id
	if DB.B[b.t].has("door"): var dr := Lib.inst({"b_doorway":"b_door","b_gate2":"b_gate2door"}.get(b.t,"b_gatedoor")); dr.name = "door"; dr.position.x = {"b_doorway":-.54,"b_gate2":-.90}.get(b.t,-.8); n.add_child(dr); dr.rotation.y = 1.7 if b.get("open",false) else 0.0
	if b.t == "b_campfire": var f := Lib.inst("fx_fire"); f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; fcamps[id] = 1; var fh := Node3D.new(); fh.name = "fire"; f.set_script(load("res://scripts/flick.gd")); fh.add_child(f); n.add_child(fh); _light(fh, "ff9440", 3.4, 11, 1.1); _loopsnd(fh,"fire"); _sparks(fh); if b.get("out",false): fh.queue_free()
	raid.on_node(id,n)
	if b.t == "b_torch": _light(n,"ff9a4a",2.4,8,1.8)
	if b.t == "b_lamp": _light(n,"ffc67a",2.2,9,1.5); n.get_child(n.get_child_count()-1).position.z = .44
	if b.t == "b_brazier": _light(n,"ff8f3c",3.0,10,1.35); _loopsnd(n,"fire"); _sparks(n); n.get_child(n.get_child_count()-1).position.y = 1.0
	if b.t == "b_fireplace": _light(n,"ff8f3c",3.0,10,.75); n.get_child(n.get_child_count()-1).position.z = .62; _loopsnd(n,"fire"); _sparks(n); n.get_child(n.get_child_count()-1).position = Vector3(0,.5,.12)
	if b.t == "b_candles": _light(n,"ffc67a",1.6,6,1.45)
	if b.t == "b_chandelier": _light(n,"ffc67a",2.4,8,2.0)
	if b.t == "b_lampost": _light(n,"ffc67a",2.8,11,1.95); n.get_child(n.get_child_count()-1).position.x = .48
	if b.t in ["b_forge","b_cauldron"]: _light(n,"ff8a3a",1.8,6,.9); _loopsnd(n,"fire")
	if b.t == "b_lab": _light(n,"7ff5d0",1.4,5,1.5)
	if b.t == "b_waystone": _light(n,"7fd8ff",1.8,5,1.6)
const OWN := 1 << 18
static func own_light(l: Light3D, m) -> void: # очаг не заслоняет собственный огонь: иначе тени камней бьют прямо в лицо
	if m is GeometryInstance3D: m.layers = OWN; l.shadow_caster_mask = 0xFFFFFFFF & ~OWN
func _oars(id: int, d: float) -> void: # вёсла идут за руками гребца; без гребца лежат в лодке
	var n: Node3D = bnodes[id]; var b: Dictionary = S.builds[id]; var D: Dictionary = DB.B[b.t]; var cr: Array = b.get("crew",[]); var p: Player = players.get(cr[0]) if cr.size() and cr[0] else null
	for s in [1,-1]:
		var o: Node3D = n.get_node_or_null("oarL" if s > 0 else "oarR"); if o == null: continue
		if p == null or not p.pstate & 128 or p.pstate & 4096: o.position = o.position.lerp(Vector3(s*(D.lock[0]*.55),.30,D.lock[1]+1.1),minf(1,d*6)); o.basis = o.basis.slerp(Basis(Vector3.UP,s*.05),minf(1,d*6)).orthonormalized(); continue
		var hb: Node3D = p.hand["hand.R" if s > 0 else "hand.L"] # гребец сидит спиной к носу: правая рука у левого борта
		var fi: int = p.skel.find_bone(p._bn("fing.R" if s > 0 else "fing.L")); var h: Vector3 = n.to_local(hb.global_transform*(p.skel.get_bone_rest(fi).origin*.9 if fi >= 0 else Vector3.ZERO)); var L := Vector3(s*(D.lock[0]+.02),D.lock[2],D.lock[1]); var v := L-h
		if v.length() < .1: continue
		var z := -v.normalized(); var x := Vector3.UP.cross(z).normalized(); var y := z.cross(x); o.position = h; o.basis = Basis(x,y,z)*Basis(Vector3.BACK,PI/2) # лопасть стоит ребром к ходу
		var tip: Vector3 = n.to_global(h+v.normalized()*2.15); var dn: bool = tip.y < .06; if dn and not o.get_meta("dn",false) and absf(p.rowv) > .6: rip.push(tip,.24,-.05); Snd.play("oar",tip,-13,.12,24)
		elif dn and absf(p.rowv) > .6: rip.push(tip,.17,-.012)
		o.set_meta("dn",dn)
func _light(n: Node3D, c: String, e: float, r: float, y: float) -> void:
	var l := OmniLight3D.new(); l.light_color = Color(c); l.light_energy = e; l.omni_range = r; l.position.y = y; l.omni_attenuation = 1.3; l.light_volumetric_fog_energy = 1.5; l.set_script(load("res://scripts/flick.gd")); n.add_child(l); l.add_to_group("fire"); own_light(l,n if n is MeshInstance3D else n.get_parent())
func _loopsnd(n: Node3D, s: String) -> void: var a := AudioStreamPlayer3D.new(); a.stream = Snd.st("sfx/"+s,true); a.bus = "Sfx"; a.max_distance = 16; a.unit_size = 4; n.add_child(a); a.play(randf()*5)
func _sparks(n: Node3D) -> void: Lib.sparks(n,Main.G.part > 0)
func _legs(n: Node3D, b: Dictionary, L: Array, top: float) -> void: # опоры от постройки до земли
	for q in L:
		var v := Vector2(q[0],q[1]).rotated(-n.rotation.y); var gh: float = world.h(b.x+v.x,b.z+v.y); var t: float = q[2] if q.size() > 2 else top; var len_: float = b.y+t-gh+.35
		if len_ < .4: continue
		var p := Lib.inst("b_post"); p.name = "post"; n.add_child(p); p.position = Vector3(q[0],t,q[1]); p.scale = Vector3(1,len_,1)
func _stair(id: int) -> void: # перила только по краям марша, посередине широкой лестницы их нет; столбы до земли
	var n: Node3D = bnodes.get(id); if n == null or not S.builds.has(id): return
	var b: Dictionary = S.builds[id]; for c in n.get_children(): if String(c.name).begins_with("rl") or String(c.name).begins_with("post"): c.name = "x"; c.queue_free()
	var c := Vector2i(floori(b.x/2),floori(b.z/2)); var f := _rf(b.r); var s := Vector2i(f.y,-f.x)
	for k in [1,-1]:
		var o: Vector2i = c+s*k; if ramps.has(o) and _rf(ramps[o][1]) == f and absf(ramps[o][0]-b.y) < .1: continue
		var r := Lib.inst("b_stairrail"); r.name = "rl%d" % (k+1); n.add_child(r); r.rotation.y = 0.0; r.scale.x = k
	_legs(n,b,[[-.88,.93,1.12],[.88,.93,1.12],[-.88,-.93,-.05],[.88,-.93,-.05]],0.0)
	if b.y-world.h(b.x,b.z) > .9: var br := Lib.inst("b_brace"); br.name = "post_b"; n.add_child(br); br.position = Vector3(0,1.0,.93)
func _drape(n: MeshInstance3D, b: Dictionary) -> void: # шкура и ковёр ложатся по земле: каждая точка сетки знает высоту под собой
	var src := Lib.mesh(DB.B[b.t].m); var out := ArrayMesh.new(); var bs := n.basis
	for i in src.get_surface_count():
		var a := src.surface_get_arrays(i); var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for k in v.size(): var w := bs*v[k]; v[k].y += gy(b.x+w.x,b.z+w.z)-b.y+.022
		a[Mesh.ARRAY_VERTEX] = v; out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a,[],{},src.surface_get_format(i)&~Mesh.ARRAY_FLAG_COMPRESS_ATTRIBUTES); out.surface_set_material(i,src.surface_get_material(i))
	n.mesh = out
func _bidx_del(id: int, b: Dictionary) -> void: # убрать постройку из сеток поиска
	bcell[Vector2i(floori(b.x/4),floori(b.z/4))].erase(id); fcamps.erase(id)
	if B_FLOOR.has(b.t): floors.erase(Vector2i(floori(b.x/2),floori(b.z/2)))
	if B_ROOF.has(b.t): roofs.erase(Vector2i(floori(b.x/2),floori(b.z/2)))
	if DB.B[b.t].has("lift"): lifts.erase(Vector2i(floori(b.x/2),floori(b.z/2)))
	if DB.B[b.t].has("ramp"): var rc := Vector2i(floori(b.x/2),floori(b.z/2)); ramps.erase(rc); for d in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]: if ramps.has(rc+d): _stair.call_deferred(ramps[rc+d][2])
	if DB.B[b.t].snap == "edge": walls.erase(_wkey(b))
func _bdel(id: int) -> void:
	if not S.builds.has(id): return
	var b: Dictionary = S.builds[id]; _bidx_del(id,b); S.builds.erase(id); S.boxes.erase(str(id)); if B_FLOOR.has(b.t): land.floor_changed(b)
	land.dirty = true
	if bnodes.has(id): bnodes[id].queue_free(); bnodes.erase(id)
	fx.burst(Vector3(b.x,b.y+.8,b.z), Color("8a6a48"), 14, .14, 3.5); Snd.play("break_wood", Vector3(b.x,b.y,b.z))
func hit_build(p: Vector3, dmg: float, r := .9) -> void:
	if camp_lv(p) >= 4: dmg /= 1.15
	for id in _bnear(p, r+.7):
		var b: Dictionary = S.builds[id]; b.hp -= dmg; Snd.play("chop", Vector3(b.x,b.y,b.z)); fx.burst(Vector3(b.x,b.y+1,b.z), Color("8a6a48"), 6, .1, 3); if bnodes.has(id): var tw := create_tween(); var n3: Node3D = bnodes[id]; tw.tween_property(n3,"rotation:x",.05,.05); tw.tween_property(n3,"rotation:x",0.0,.12)
		if b.hp <= 0: Net.all("unbuild", [id])

# ================= крафт и опыты =================
func stations() -> Dictionary:
	var o := {}
	for id in _bnear(me.position, 6.5): var D: Dictionary = DB.B[S.builds[id].t]; if D.has("st") and not S.builds[id].get("out",false): o[D.st] = 1
	if o.size() and camp_lv(me.position) >= 2:
		for id in S.builds:
			var b: Dictionary = S.builds[id]; if b.t != "b_workbench" or b.get("lv",1) < 2 or Vector2(b.x-me.position.x,b.z-me.position.z).length() > CAMPR: continue
			for k in _bnear(Vector3(b.x,0,b.z),CAMPR): var D: Dictionary = DB.B[S.builds[k].t]; if D.has("st") and not S.builds[k].get("out",false): o[D.st] = 1
	if o.has("forge") or o.has("cauldron"): o["fire"] = 1
	return o
const STN := {"":"в руках","bench":"верстак","forge":"горн","fire":"костёр","cauldron":"котёл","lab":"лабораторный стол"}
func craft(id: String) -> bool:
	var r: Dictionary = DB.R[id]
	if r.at != "" and not stations().has(r.at) and not ui.dev.free: ui.toast("Нужен %s рядом." % STN[r.at]); return false
	if not can_pay(r.in): ui.toast("Не хватает материалов."); return false
	if not me.has_room(id): ui.toast("Нет места."); return false
	me.fresh[id] = Time.get_ticks_msec(); pay(r.in); var gear: bool = DB.I[id].t in ["weapon","bow","shield","armor"]; var lucky: bool = randf() < minf(.45,me.skill("craft")*.02)+(.20 if gear and camp_lv(me.position) >= 5 else 0.0); me.add(id, r.n+(maxi(1,r.n/4) if lucky and not gear and DB.I[id].st > 1 else 0), 2 if lucky and gear else 1); me.stats.crafted += 1
	if lucky: ui.toast("Ловкие руки: вещь вышла качеством 2!" if gear else "Ловкие руки: вышло больше обычного.","skill")
	me.xp("craft", 2.0); Snd.play("craft", me.position); Net.ask("ev", ["craft", id]); me._act("build",.5); me.lock = .3; return true
func unmake(i: int, dry := false) -> Dictionary: # разобрать своё изделие: первую минуту возвращается всё, потом половина
	var s = me.inv[i] if i >= 0 else null
	if s == null or not DB.R.has(s.id) or DB.I[s.id].t in ["food","potion","offer"]: return {}
	var r: Dictionary = DB.R[s.id]; var n: int = s.n/int(r.n); if n < 1: return {}
	var full: bool = Time.get_ticks_msec()-me.fresh.get(s.id,-1e9) < 60000; var o := {"n":n*int(r.n),"full":full,"back":{}}
	for k in r.in: var c := int(floor(r.in[k]*n*(1.0 if full else .5))); if c > 0: o.back[k] = c
	if o.back.is_empty(): var k0: String = r.in.keys()[0]; o.back[k0] = 1
	if dry: return o
	s.n -= o.n; if s.n <= 0: me.inv[i] = null
	for k in o.back: var l: int = me.add(k,o.back[k]); if l > 0: Net.ask("drop",[k,l,me.position.x,me.position.z,1])
	me.upd_eq(); ui.dirty = true; Snd.play("break_wood",me.position,-6); me._act("build",.5); var tx := []; for k in o.back: tx.append("%s ×%d" % [DB.nm(k),o.back[k]])
	ui.toast("Разобрано: "+", ".join(tx)+("" if full else ". Вернулась половина.")); return o
func fix_at(s) -> bool: var a: String = DB.R[s.id].at if DB.R.has(s.id) else ""; var st := stations(); return st.has(a if a != "" else "bench") or a == "bench" and st.has("forge")
func repair(i: int, quiet := false) -> bool:
	var s = me.inv[i]; var c := DB.fix_cost(s) if s else {}
	if c.is_empty(): return false
	if not fix_at(s) and not quiet: ui.toast("Нужен %s рядом." % STN[DB.R[s.id].at if DB.R[s.id].at != "" else "bench"])
	if not fix_at(s): return false
	if not can_pay(c) and not quiet: ui.toast("Не хватает материалов.")
	if not can_pay(c): return false
	pay(c); s.erase("d"); ui.dirty = true
	if not quiet: Snd.play("repair", me.position); me._act("build",.9); me.xp("craft",1.5); ui.toast("%s: как новое" % DB.nm(s.id),"skill")
	return true
func repair_all() -> void:
	var n := 0
	for i in 36: if me.inv[i] and repair(i,true): n += 1
	if n > 0: Snd.play("repair", me.position); me._act("build",.9); me.xp("craft",2.0*n); ui.toast("Починено вещей: %d" % n, "skill")
	else: ui.toast("Здесь чинить нечего или не хватает материалов.")
func upgrade(i: int) -> void:
	var s: Dictionary = me.inv[i]; var c := up_cost(s)
	if c.is_empty(): return
	if not stations().has(DB.R[s.id].at) and DB.R[s.id].at != "": ui.toast("Нужен %s рядом." % STN[DB.R[s.id].at]); return
	if not can_pay(c): ui.toast("Не хватает материалов."); return
	pay(c); s.q += 1; s.erase("d"); Snd.play("craft"); Snd.play("skill"); me.xp("craft",4); ui.dirty = true; ui.toast("%s: качество %d" % [DB.nm(s.id), s.q], "skill")
func up_cost(s) -> Dictionary:
	if s == null or s.q >= 4 or not DB.R.has(s.id) or not DB.I[s.id].t in ["weapon","bow","shield","armor"]: return {}
	var c := {}
	for k in DB.R[s.id].in: if not k.begins_with("i_tok"): c[k] = maxi(1, int(ceil(DB.R[s.id].in[k]*(.35+.2*s.q))))
	return c
func experiment(ids: Array) -> Dictionary:
	# возвращает {ok, msg, id}
	var set_ := {}; for i in ids: set_[i] = 1
	if set_.is_empty(): return {"ok":false,"msg":"Положи что-нибудь на стол."}
	var st := stations(); var near := ""
	for bd in [false,true]:
		var T: Dictionary = DB.B if bd else DB.R
		for id in T:
			var r: Dictionary = T[id]
			if r.how in ["start","bench","set"] or (S.kb if bd else S.recipes).has(id): continue
			var m := 0; for k in r.in: if set_.has(k): m += 1
			if m == r.in.size() and m == set_.size():
				if r.how == "scroll": near = "scroll"; continue
				if not bd and r.at != "" and not st.has(r.at): return {"ok":false,"msg":"Мысль верная. Но для этого нужен %s." % STN[r.at],"c":"warm"}
				if not bd: for k in r.in: if total(k) < r.in[k]: return {"ok":false,"msg":"Почти получилось! Нужно больше: %s." % DB.nm(k).to_lower(),"c":"warm"}
				if not bd and not me.has_room(id): return {"ok":false,"msg":"Некуда положить результат."}
				Net.ask("learn", [id, bd])
				if not bd:
					if me.info.trait == "eng" and randf() < .5: ui.toast("Инженерная сноровка: материалы целы.","skill")
					else: pay(r.in)
					me.add(id, r.n); me.xp("craft", 6); Net.ask("ev", ["craft", id])
				return {"ok":true,"msg":("Идея! Теперь можно построить: %s." if bd else "Получилось: %s! Рецепт записан.") % DB.nm(id),"id":id}
			if m == set_.size() and m < r.in.size() and r.how == "guess" and S.seen.has(r.in.keys()[0]): near = "less"
			elif m == r.in.size() and m < set_.size() and near == "" and r.how == "guess": near = "more"
	return {"ok":false,"msg":{"":"Не складывается. Эти вещи не хотят дружить.","less":"В этом есть смысл, но чего-то не хватает.","more":"Тут что-то лишнее.","scroll":"Что-то в этом есть… но без записей не разобрать. Кто-то точно знал секрет."}[near],"c":"warm" if near != "" else ""}
func hints() -> Array: # догадки: всё нужное уже видели
	var o := []
	for T in [DB.R, DB.B]:
		for id in T:
			var r: Dictionary = T[id]
			if r.how != "guess" or S.recipes.has(id) or S.kb.has(id): continue
			var ok := true; for k in r.in: if not S.seen.has(k): ok = false
			if ok: o.append(r)
	return o
func saw(id: String) -> void: if not S.seen.has(id): S.seen[id] = 1; Net.ask("seen", [id])

# ================= взаимодействие =================
func interact_target() -> Dictionary:
	var p := me.position; var b := {}; var bd := 2.6
	var rs := rite.near(p); if rs >= 0: return {"k":"rt","i":rs,"t":"Ударить по камню"}
	var s := world.near_static(p, 2.7)
	if s >= 0: var q: Array = world.statics[s]; b = {"k":"s","i":s,"t":_sname(q)}; bd = Vector2(q[1]-p.x,q[2]-p.z).length()-(1.6 if q[4] in ["altar","bell","gate","cave"] else .5); if b.t == "": b = {}; bd = 2.6
	var nk := life.npc_near(p); if nk != "": return {"k":"n","i":nk,"t":"Поговорить: "+DB.story.npc[nk].n}
	var co := life.corpse_near(p,1.9); if co > 0: var fr := life.corpse_age(S.corpses[co]); b = {"k":"c","i":co,"t":"Разделать тушу" if fr < .9 else "Собрать кости"}; bd = 1.4
	for k in mobs: # кабан в капкане: угостить и связать
		var mb: Mob = mobs[k]; if mb.type != "boar" or mb.dead or mb.position.distance_to(p) > 2.6: continue
		for id in _bnear(mb.position,1.3): if S.builds[id].t == "b_trap" and S.builds[id].get("sp",false): b = {"k":"m","i":k,"t":"Угостить и связать кабана (4 ягоды или гриба)"}; bd = .2
	var bs := 1e9
	for id in _bnear(p, 4.4):
		var q: Dictionary = S.builds[id]; var d := Vector2(q.x-p.x,q.z-p.z).length(); if d > (4.4 if q.t == "b_boat4" else 3.4 if q.t == "b_boat" else 2.6): continue
		var t: String = {"b_chest":"Открыть сундук","b_chest2":"Открыть сундук","b_barrel":"Открыть бочку","b_shelf":"Осмотреть полки","b_woodpile":"Открыть поленницу","b_well":"Наполнить флягу","b_bench":"Сесть","b_armchair":"Сесть","b_bed":"Лечь спать","b_doorway":"Дверь","b_gate":"Ворота","b_chair":"Сесть","b_waystone":"Камень-путь","b_garden":"Собрать урожай","b_drill":"Забрать добычу бура","b_campfire":"Посидеть у огня","b_workbench":"Верстак: работать","b_forge":"Горн: работать","b_cauldron":"Котёл: готовить","b_lab":"Лаборатория: работать","b_boat":"Сесть в лодку"}.get(q.t,"")
		if q.get("out",false): t = "Разжечь снова (2 древесины)"
		var rt2 := raid.label(id,q); if rt2 != "": t = rt2
		if Farm.K.has(q.t): t = farm.label(q)
		elif t == "": t = NEWT.get(q.t,"")
		if building and q.hp < DB.B[q.t].hp*.97: t = "Починить (%d%%)" % int(100.0*q.hp/DB.B[q.t].hp)
		if t == "": continue
		var sc := d*.45+minf(3.0,Vector2(aim.x-q.x,aim.z-q.z).length()) # из соседних сундуков выбирает мышь
		if (b.get("k","") == "b" and sc < bs) or (b.get("k","") != "b" and d < bd): bd = minf(bd,d); bs = sc; b = {"k":"b","i":id,"t":t}
	for i in world.near_props(p, 2.1): var t := world.ptype(i); if DB.TAKE.has(t): var d := Vector2(world.px[i*2]-p.x, world.px[i*2+1]-p.z).length(); if d < bd: bd = d; b = {"k":"p","i":i,"t":DB.TAKE_N[t]}
	var dd := 1.9; var dk_ := -1
	for k in drops: var q: Dictionary = drops[k]; var d := Vector2(q.p.x-p.x,q.p.z-p.z).length(); if d < dd and (q.get("away",false) or not me.has_room(q.id)): dd = d; dk_ = k
	if dk_ >= 0 and (b.is_empty() or dd < bd): var q: Dictionary = drops[dk_]; return {"k":"d","i":dk_,"t":"Подобрать: "+DB.nm(q.id)+("" if q.n < 2 else " ×%d" % q.n)}
	if b.is_empty() and ui.soc: var fr2: int = ui.soc.friend(); if fr2 > 0: return {"k":"pl","i":fr2,"t":"Передать вещь: "+players[fr2].info.name}
	return b
const NEWT := {"b_boat4":"Сесть в лодку","b_rug":"Прилечь","b_bearrug":"Прилечь","b_wardrobe":"Открыть шкаф","b_dresser":"Открыть комод","b_bookcase":"Открыть книжный шкаф","b_basket":"Заглянуть в корзину","b_fountain":"Наполнить флягу","b_stool":"Сесть","b_swing":"Сесть на качели","b_bed2":"Лечь спать","b_gate2":"Калитка","b_beehive":"Забрать мёд"}
func _sname(q: Array) -> String:
	match q[4]:
		"note": return "Прочесть" if not q[5].begins_with("t0") else "Включить плёнку"
		"chest": return "Открыть"
		"scroll": return "Взять рецепт"
		"radio": return "Взять рацию"
		"tape4": return "Включить плёнку"
		"way": return "Камень-путь" if S.ways.has(q[5]) else "Разбудить камень-путь"
		"relay": return "Починить (4 меди, 2 олова)" if S.stage == 6 else "Терминал"
		"gen": return "" if S.flags.has("gen"+q[5]) else "Вставить батарею"
		"altar": return "" if boss else "Алтарь"
		"gate": return "" if S.flags.has("gate") else "Повесить знак"
		"cave": return ("Выйти наружу" if q[5].begins_with("out_") else ("Войти: "+DB.story.caves[q[5]] if q[5] != "c7" or cave_open() else "Завал. Камни сложены изнутри"))
		"beacon": return "" if S.flags.has("beac"+q[5]) else "Зажечь огонь (5 дерева, 2 смолы)"
		"gift": return "Взять: "+DB.nm(q[5])
		"bell": return "Большой колокол" if S.flags.has("boss6") else ""
	return ""
const OFF := {"circle1":["o_1","boss1"],"circle2":["o_2","boss2"],"circle3":["o_3","boss3"],"circle4":["o_4","boss4"],"circle5":["o_5","boss5"],"circle6":["o_6","boss6"]}
func cave_open() -> bool:
	for k in ["c1","c2","c3","c5","c6"]: if not k in S.notes: return false
	return true
func enter(k: String) -> void:
	var out := k.begins_with("out_"); var c: Dictionary = world.info.caves[k.trim_prefix("out_")]; var to: Array = c.at if out else c.to
	if not out and k == "c7" and not cave_open(): ui.toast("Камни не поддаются. Тот, кто их сложил, просил собрать его записки."); Snd.play("break_stone",me.position,-6); return
	me.lock = 1.2; me.vel = Vector3.ZERO; var tw := create_tween(); tw.tween_property(ui.over,"color",Color(0,0,0,1),.45)
	tw.tween_callback(func(): me.position = Vector3(to[0],gy(to[0],to[1]),to[1]); me.yaw = PI if not out else 0.0; cam_snap(); world.update_view(me.position); world.update_view(me.position); world.update_view(me.position); env.tick(0,true); ui.banner(DB.story.caves[k] if not out else World.BN[world.biome(to[0],to[1])]); Snd.play("step_stone",me.position))
	tw.tween_interval(.25); tw.tween_property(ui.over,"color",Color(0,0,0,0),.7)
	if not out and not S.flags.has("cv_"+k): Net.ask("flagq",["cv_"+k])
func interact() -> void:
	if me.lock > 0 or me.roll_t > 0: return
	if me.sleeping:
		if sl_all() and night() > .5: Net.ask("sleepgo",[])
		else: me.sleeping = false; Net.ask("sleep",[false])
		return
	if me.boat != 0: me.leave_boat(); return
	var b := interact_target()
	if b.is_empty(): return
	if b.k == "n": ui.talk(b.i); return
	if b.k == "rt": var sp := rite.stone(b.i); me.yaw = atan2(sp.x-me.position.x,sp.z-me.position.z); me._act("gather",.45); me.lock = .35; Net.ask("rnote",[b.i]); return
	if b.k == "d":
		if not drops.has(b.i): return
		if not me.has_room(drops[b.i].id): ui.toast("Сумка полна."); return
		var dp: Vector3 = drops[b.i].p; me.yaw = atan2(dp.x-me.position.x,dp.z-me.position.z); me.pick_anim(); Net.ask("pick",[b.i]); return
	if b.k == "m":
		var fd := "i_berry" if can_pay({"i_berry":4}) else "i_mushroom"
		if can_pay({fd:4}): pay({fd:4}); me._act("gather",1.2); me.lock = 1.0; Net.ask("tame",[b.i])
		else: ui.toast("Нужно 4 ягоды или 4 гриба.")
		return
	if b.k == "pl": ui.soc.gift(b.i); return
	if b.k == "c": var cp: Array = S.corpses[b.i]; me.yaw = atan2(cp[1]-me.position.x,cp[2]-me.position.z); me._act("gather",.8); Snd.play("hit_flesh",me.position,-4); Net.ask("butcher",[b.i]); return
	if b.k == "p":
		me.pick_anim(); me.yaw = atan2(world.px[b.i*2]-me.position.x, world.px[b.i*2+1]-me.position.z); Net.ask("take", [b.i]); Snd.play("step_grass", me.position); return
	if b.k == "b":
		var q: Dictionary = S.builds[b.i]
		if building and q.hp < DB.B[q.t].hp*.97:
			var one: String = DB.B[q.t].in.keys()[0]
			if can_pay({one:1}): pay({one:1}); me._act("build",.6); Snd.play("repair",me.position); Net.ask("bfix",[b.i])
			else: ui.toast("Для починки нужно: %s." % DB.nm(one))
			return
		if q.get("out",false):
			if can_pay({"i_wood":2}): pay({"i_wood":2}); me._act("build",.7); Net.ask("campfire",[b.i,true])
			else: ui.toast("Нужно 2 древесины.")
			return
		if raid.use(b.i,q): return
		match q.t:
			"b_chest","b_chest2","b_barrel","b_shelf","b_woodpile","b_wardrobe","b_dresser","b_bookcase","b_basket": ui.open_box(str(b.i)); Snd.play("chest", me.position)
			"b_hutch","b_coop","b_sty": me.yaw = atan2(q.x-me.position.x,q.z-me.position.z); farm.open(b.i)
			"b_well","b_fountain":
				if me.flask >= me.flask_max(): ui.toast("Фляга и так полна.")
				else: me._act("gather",.9); me.lock = .7; Snd.play("drink",me.position,-2); Snd.play("splash",Vector3(q.x,q.y,q.z),-12); me.flask_fill()
			"b_workbench","b_forge","b_cauldron","b_lab": me.yaw = atan2(q.x-me.position.x, q.z-me.position.z); ui.open_station(DB.B[q.t].st,b.i)
			"b_boat","b_boat4": me.enter_boat(b.i)
			"b_rug","b_bearrug":
				if boss: ui.toast("Не сейчас.")
				elif me.lie_on(b.i): Net.ask("sleep",[true])
			"b_doorway","b_gate","b_gate2": Net.ask("door", [b.i])
			"b_campfire":
				var fd := Vector3(me.position.x-q.x,0,me.position.z-q.z); var fl := fd.length(); fd = fd/fl if fl > .05 else Vector3(0,0,1)
				if fl < 1.45: var np := push_builds(world.push(Vector3(q.x,me.position.y,q.z)+fd*1.45,.34),.34); np.y = gy(np.x,np.z); if absf(np.y-me.position.y) < .5: me.position = np
				me.yaw = atan2(q.x-me.position.x,q.z-me.position.z); me.vel = Vector3.ZERO; me.sit = true
			"b_chair","b_bench","b_armchair","b_stool","b_swing": me.seat_in(b.i,false)
			"b_waystone": ui.open_ways()
			"b_garden","b_drill","b_beehive": Net.ask("grow", [b.i])
			"b_bed","b_bed2":
				me.spawn = Vector3(q.x+1.2,0,q.z); ui.toast("Теперь ты просыпаешься здесь.")
				if boss: ui.toast("Не сейчас.")
				elif me.seat_in(b.i,true): Net.ask("sleep",[true])
		return
	var q: Array = world.statics[b.i]
	match q[4]:
		"note": read_note(q[5]); if q[5] == "relay": pass
		"chest": ui.open_box("s%d" % b.i); Net.ask("box_open", ["s%d" % b.i, q[5]]); Snd.play("chest", me.position)
		"scroll": Net.ask("learn", [q[5], DB.B.has(q[5])]); Snd.play("pickup")
		"radio": Net.ask("ev", ["radio",""])
		"tape4": Net.ask("ev", ["tape",""]); read_note("t04")
		"way":
			if S.ways.has(q[5]): ui.open_ways()
			else: Net.ask("ev", ["way", q[5]]); Snd.play("bell_mid", me.position)
		"relay":
			if S.stage == 6:
				var c := {"i_copper":4,"i_tin":2}
				if can_pay(c): pay(c); Net.ask("ev", ["relay",""])
				else: ui.toast("Нужно 4 слитка меди и 2 олова.")
			else: read_note("relay")
		"gen":
			if S.stage < 10: ui.toast("Пока незачем."); return
			if can_pay({"i_battery":1}): pay({"i_battery":1}); Net.ask("ev", ["gen", q[5]])
			else: ui.toast("Нужна батарея.")
		"gate": Net.ask("ev", ["gate",""])
		"altar": ui.altar(q[5])
		"cave": enter(q[5])
		"gift": Net.ask("gift",[q[5],b.i])
		"beacon":
			if S.flags.has("beac"+q[5]): return
			if can_pay({"i_wood":5,"i_resin":2}): pay({"i_wood":5,"i_resin":2}); me._act("build",.8); Net.ask("ev",["beacon",q[5]])
			else: ui.toast("Нужно 5 древесины и 2 смолы.")
		"bell": ui.choice()
func read_note(id: String) -> void:
	ui.note(id); if not id in S.notes: Net.ask("ev", ["note", id])

# ================= ХОСТ =================
func on_host(m: String, a: Array, from: int) -> void:
	match m:
		"hello":
			if a[3] != DB.VER: Net.to(from, "bye", ["Разные версии игры."]); return
			var pl := {}; for k in players: pl[k] = players[k].info
			Net.h2c.rpc_id(from, "welcome", [S, pl]); Net.all("pjoin", [from, {"name":a[0],"col":a[1],"trait":a[2],"sex":a[4] if a.size() > 4 else "m"}])
		"devdo": ui.dev.on_do(a,from)
		"ready":
			if ui.dev.on: Net.to(from,"dev",[true])
			for k in players: Net.to(from, "eq", [k]+players[k].eqv)
			for k in drops: var d: Dictionary = drops[k]; Net.to(from, "drop+", [k, d.id, d.n, d.p.x, d.p.z, d.p.x, d.p.z, d.q])
			Net.to(from, "hush", [hush_on])
		"eq": Net.all("eq", [from]+a)
		"phit":
			var i: int = a[0]; if S.dead.has(i): return
			var P: Array = DB.P[world.ptype(i)]; var k := "h%d" % i; var h: float = get_meta(k, P[0]*(1.0+.25*(players.size()-1)*0)) - a[1]; set_meta(k, h); Net.all("pshake", [i])
			if h <= 0:
				remove_meta(k); var mul := 1.0; if players.has(from): mul += players[from].get_meta("loot",0.0); if players.has(from) and players[from].info.trait == "wood" and P[1] == "axe": mul += .25
				S.dead[i] = S.t+DAY*(5.0 if P[1] != "any" else 2.5); Net.all("pdie", [i, players[from].position.x if players.has(from) else 0.0, players[from].position.z if players.has(from) else 0.0]); var pp := world.ppos(i)
				for d in DB.roll(P[4], mul, .85): _drop(d[0], d[1], pp+(Vector3(0,0,0) if P[1] != "axe" else Vector3(randf_range(-1.5,1.5),0,randf_range(-1.5,1.5))))
		"take":
			if S.dead.has(a[0]): return
			S.dead[a[0]] = S.t+DAY*2; Net.all("pdie", [a[0],0.0,0.0]); for d in DB.roll(DB.TAKE[world.ptype(a[0])],1.0,.88): Net.to(from, "give", [d[0], d[1], 1])
		"mhit":
			if not mobs.has(a[0]): return
			var mb: Mob = mobs[a[0]]; if mb.dead: return
			mb.hp -= a[1]; mb.enr = 14; if players.has(from): mb.lost = 0.0; mb.lastp = players[from].position; mb.lastv = Vector3.ZERO
			var knd: String = a[6] if a.size() > 6 else "melee"; mb.set_meta("kk",knd); var kb: float = .55/(.6+mb.def.r*1.6) if not mb.def.has("boss") else 0.0; mb.position += Vector3(a[2],0,a[3])*kb
			Net.all("mhurt", [a[0], a[1], a[4], clampf(mb.hp/mb.mhp,0,1), a[5] if a.size() > 5 else 0])
			for k in mobs: if (mobs[k].type == mb.type or mobs[k].hum_ and mb.hum_) and mobs[k].position.distance_to(mb.position) < 9: mobs[k].enr = maxf(mobs[k].enr, 6)
			if mb.hp <= 0: _kill(mb, from)
		"stun":
			if a.size() > 1: # тяжёлый удар
				if mobs.has(a[0]) and not mobs[a[0]].dead and not mobs[a[0]].def.has("boss") and S.t > mobs[a[0]].get_meta("scd",0.0): mobs[a[0]].set_meta("scd",S.t+4.0); Net.all("stun",[a[0],1.0 if not mobs[a[0]].def.has("elite") else .5])
				return
			if mobs.has(a[0]) and not mobs[a[0]].dead: var mb: Mob = mobs[a[0]]; mb.set_meta("pr", mb.get_meta("pr",0)+1); if not mb.def.has("boss") or mb.get_meta("pr") >= 3: mb.set_meta("pr",0); Net.all("stun", [a[0], 1.6 if not mb.def.has("boss") else 3.0])
		"arrow": for k in multiplayer.get_peers(): if k != from: Net.to(k, "arrow", a)
		"bleed": if mobs.has(a[0]): mobs[a[0]].bleed = [5.0,a[1]/5.0]
		"noise":
			for k in mobs:
				var mn: Mob = mobs[k]; if mn.dead or mn.position.distance_to(Vector3(a[0],mn.position.y,a[1])) > a[2]: continue
				if mn.def.ai == "bird": mn.flush(Vector3(a[0],0,a[1]))
				elif mn.st != "chase" and not mn.def.has("boss"): mn.aware = maxf(mn.aware,.7 if mn.def.ai != "flee" else 1.0); mn.lastp = Vector3(a[0],0,a[1])
		"campfire": Net.all("campfire",a)
		"bset": if S.builds.has(a[0]): Net.all("bset",a)
		"farm": farm.host_use(from,a)
		"port": Net.all("port",[from]+a)
		"tame":
			if mobs.has(a[0]) and not mobs[a[0]].dead and mobs[a[0]].type == "boar" and mobs[a[0]].held_t > 0: gone(mobs[a[0]]); Net.to(from,"give",["i_live_boar",1,1])
			else: Net.to(from,"toast",["Кабан вырвался."])
		"dism": raid.host_dism(a[0],a[1])
		"snare":
			if S.builds.has(a[0]) and S.builds[a[0]].get("got","") != "":
				var sb: Dictionary = S.builds[a[0]]; Net.to(from,"give",["i_live_hare" if sb.got == "hare" else "i_live_bird",1,1])
				Net.all("bset",[a[0],"got",""])
		"bfix": if S.builds.has(a[0]): Net.all("bhp",[a[0],DB.B[S.builds[a[0]].t].hp*1.0])
		"flagq": _flag(a[0])
		"gift": if not S.flags.has("gift_"+a[0]): _flag("gift_"+a[0]); Net.to(from,"give",[a[0],1,1]); Net.all("rst",[a[1]])
		"butcher":
			if S.corpses.has(a[0]) and S.corpses[a[0]][5] > 0:
				var c: Array = S.corpses[a[0]]; var ag: float = (S.t-c[4])/DAY; var L := DB.roll(DB.M[c[0]].drop,1.0,.85)
				if ag >= .9: L = [["i_bone",randi_range(1,3)]]
				elif ag > .3: L = L.filter(func(e): return e[0] != "i_meat"); L.append(["i_bone",1])
				for e in L: _drop(e[0],e[1],Vector3(c[1],0,c[2]))
				if ag >= .9: Net.all("corpse-",a)
				else: Net.all("corpse0",a)
		"boat": if S.builds.has(a[0]): Net.all("boat",a+[from])
		"crew": # сесть на свободное место или выйти; ушёл гребец — вёсла берёт следующий
			if a[1]:
				if not S.builds.has(a[0]): return
				var cr: Array = crew_of(a[0]); if cr.has(from): return
				var fr := cr.find(0); if fr < 0: Net.to(from,"nocrew",[]); return
				cr[fr] = from; Net.all("crew",[a[0],cr])
			else: crew_out(from)
		"bomb":
			Net.all("bombfx", a); var tp := Vector3(a[2],0,a[3])
			get_tree().create_timer(.6).timeout.connect(func():
				for k in mobs.keys():
					var mb: Mob = mobs[k]
					if not mb.dead and Vector2(mb.position.x-tp.x,mb.position.z-tp.z).length() < 4.2+mb.def.r: var v = (mb.position-tp); v.y = 0; v = v.normalized(); on_host("mhit", [k, 120.0*mb.def.get("res",{}).get("sonic",1.0), v.x, v.z, false], from))
		"pick":
			if drops.has(a[0]): var d: Dictionary = drops[a[0]]; Net.to(from, "give", [d.id, d.n, d.q]); Net.all("drop-", [a[0], from])
		"drop": _drop(a[0], a[1], Vector3(a[2],0,a[3]), a[4], 2.0)
		"place":
			var on: int = a[6] if a.size() > 6 else 0
			if on == 0 and taken(a[0],a[1],a[2],a[3],a[4]) or on > 0 and boat_slot(Vector3(a[1],0,a[3])) != on or B_ROOF.has(a[0]) and not roof_ok(Vector2i(floori(a[1]/2),floori(a[3]/2))): # двое ставили разом: второму возвращаем материалы
				for k in DB.B[a[0]].in: Net.to(from,"give",[k,DB.B[a[0]].in[k],1])
				return
			var id: int = S.nid; S.nid += 1; var b := {"t":a[0],"x":a[1],"y":a[2],"z":a[3],"r":a[4],"hp":DB.B[a[0]].hp*(1.4 if a[5] else 1.0)}; if on > 0: b["on"] = on
			if B_ROOF.has(a[0]): b["s"] = 1
			Net.all("build", [id, b]); if DB.B[a[0]].has("box"): var e := []; e.resize(DB.B[a[0]].box); Net.all("box", [str(id), e])
			on_host("ev", ["build", a[0]], from)
		"unbuild":
			if S.builds.has(a[0]):
				var b: Dictionary = S.builds[a[0]]
				if DB.B[b.t].has("boat"): for k in S.builds.keys(): if S.builds.has(k) and S.builds[k].get("on",0) == a[0]: on_host("unbuild",[k],from) # груз с лодки не теряется
				for k in DB.B[b.t].in: _drop(k, DB.B[b.t].in[k], Vector3(b.x,0,b.z))
				for lv in range(2,int(b.get("lv",1))+1): for k in DB.BENCH[lv].in: _drop(k,DB.BENCH[lv].in[k],Vector3(b.x,0,b.z))
				if S.boxes.has(str(a[0])): for s in S.boxes[str(a[0])]: if s: _drop(s.id, s.n, Vector3(b.x,0,b.z), DB.enc(s))
				Net.all("unbuild", a)
		"move":
			if S.builds.has(a[0]) and S.builds[a[0]].get("on",0) == 0 and not taken(S.builds[a[0]].t,a[1],a[2],a[3],a[4],a[0]):
				var ox: float = S.builds[a[0]].x; var oz: float = S.builds[a[0]].z; if B_ROOF.has(S.builds[a[0]].t): S.builds[a[0]]["s"] = 1
				Net.all("moved",a); _roofs_fall.call_deferred(ox,oz)
		"bup":
			if S.builds.has(a[0]) and S.builds[a[0]].t == "b_workbench" and int(S.builds[a[0]].get("lv",1))+1 == int(a[1]):
				Net.all("blv",a); if int(a[1]) >= 3 and not S.kb.has("b_sorter"): S.kb["b_sorter"] = 1; Net.all("kb",["b_sorter"])
			else: for k in DB.BENCH[int(a[1])].in: Net.to(from,"give",[k,DB.BENCH[int(a[1])].in[k],1])
		"mow": Net.all("mow",a)
		"dig": if land.can_dig(Vector3(a[0],0,a[1])) == "": Net.all("terr",a)
		"door": if S.builds.has(a[0]): Net.all("door", [a[0], not S.builds[a[0]].get("open",false)])
		"box_open":
			if not S.boxes.has(a[0]):
				var b := []; b.resize(12); var i := 0; var mul := 1.0+.6*(players.size()-1)
				for d in DB.roll(DB.LOOT[a[1]], mul, .88 if not a[1].begins_with("camp") else 1.0): b[i] = {"id":d[0],"n":d[1],"q":1}; i += 1
				S.boxes[a[0]] = b; Net.all("box", [a[0], b])
			else: Net.to(from, "box", [a[0], S.boxes[a[0]]])
		"box_put":
			var b: Array = S.boxes.get(a[0], []); var s: Dictionary = a[1]
			if DB.I[s.id].st > 1:
				for q in b: if q and q.id == s.id and q.n < DB.I[s.id].st and s.n > 0: var k := mini(s.n, DB.I[s.id].st-q.n); q.n += k; s.n -= k
			var at: int = a[2] if a.size() > 2 else -1
			while s.n > 0 and b.find(null) >= 0:
				var k := mini(s.n, DB.I[s.id].st); var c := {"id":s.id,"n":k,"q":s.q}
				if s.has("d"): c["d"] = s.d
				if s.has("ch"): c["ch"] = s.ch
				b[at if at >= 0 and at < b.size() and b[at] == null else b.find(null)] = c; s.n -= k
			if s.n > 0: Net.to(from, "give", [s.id, s.n, DB.enc(s)])
			Net.all("box", [a[0], b])
		"box_take":
			var b: Array = S.boxes.get(a[0], []); if a[1] < b.size() and b[a[1]]: var s: Dictionary = b[a[1]]; b[a[1]] = null; Net.to(from, "give", [s.id, s.n, DB.enc(s)]); Net.all("box", [a[0], b])
		"box_move":
			var b: Array = S.boxes.get(a[0], []); if a[1] < b.size() and a[2] < b.size(): var t = b[a[1]]; b[a[1]] = b[a[2]]; b[a[2]] = t; Net.all("box", [a[0], b])
		"box_sort": var b: Array = S.boxes.get(a[0], []); UI.sort_cells(b, 0); Net.all("box", [a[0], b])
		"box_use":
			var b: Array = S.boxes.get(a[0], []); var n: int = a[2]
			for i in b.size(): if b[i] and b[i].id == a[1] and n > 0: var k := mini(n, b[i].n); b[i].n -= k; n -= k; if b[i].n <= 0: b[i] = null
			Net.all("box", [a[0], b])
		"grave":
			S.deaths += 1; if players.has(from): players[from].set_meta("dead", true)
			if a[2].size(): a[2].resize(maxi(a[2].size(),12)); Net.all("grave+", [a[0], a[1], a[2], a[3]])
			if S.stage > 0 and S.stage < 13: Net.all("say", [["a1","a2","a3"][S.deaths%3]])
		"reborn": if players.has(from): players[from].set_meta("dead", false)
		"learn":
			var T: Dictionary = S.kb if a[1] else S.recipes
			if not T.has(a[0]): Net.all("learn", a+[players[from].info.name if players.has(from) else ""])
			if a[0].length() == 3 and a[0].begins_with("b_") and not a[1]:
				for p in "hl":
					var h: String = p+a[0].substr(1)
					if not T.has(h): Net.all("learn", [h, false, ""])
		"seen": S.seen[a[0]] = 1; Net.all("seen", a)
		"power": Net.all("power", [from]+a)
		"sleep":
			if a[0]: sleepers[from] = true
			else: sleepers.erase(from); slgo = false
			var up := 0; for k in players: if not (players[k].has_meta("dead") and players[k].get_meta("dead")): up += 1
			Net.all("sl",[sleepers.size(),up,""])
		"sleepgo":
			var up2 := 0; for k in players: if not (players[k].has_meta("dead") and players[k].get_meta("dead")): up2 += 1
			if sleepers.size() >= up2 and night() > .5 and not slgo: slgo = true; tz = 0; Net.all("sl",[sleepers.size(),up2,players[from].info.name if players.has(from) else ""])
		"grow":
			var b: Dictionary = S.builds.get(a[0], {}); if b.is_empty(): return
			if S.t-b.get("g",-DAY) < DAY*.8: Net.to(from, "toast", ["Ещё не готово. Загляни через день."]); return
			b["g"] = S.t; var mul := 1.0
			for id in _bnear(Vector3(b.x,0,b.z),12):
				var t2: String = S.builds[id].t
				if b.t == "b_garden" and t2 == "b_scarecrow": mul = 1.5
				elif b.t == "b_beehive" and t2 in ["b_flowerbed","b_flowers"]: mul = 2.0
			for d in DB.roll([["i_herb",3,5,1.0],["i_berry",5,8,1.0],["i_mushroom",2,4,.8]] if b.t == "b_garden" else [["i_honey",1,2,1.0]] if b.t == "b_beehive" else [["i_coal",6,10,1.0],["i_copper_ore",4,8,.7],["i_tin_ore",3,6,.7],["i_iron_ore",6,10,1.0],["i_star_ore",3,6,.6]]): _drop(d[0], roundi(d[1]*mul), Vector3(b.x,0,b.z))
		"chat": Net.all("chat", [players[from].info.name, a[0], from])
		"mark": Net.all("mark",[from,clampi(a[0],0,3),a[1],a[2],String(a[3]).left(40)])
		"phr": Net.all("phr",[from,clampi(a[0],0,Social.SAY.size()-1)])
		"hand":
			if players.has(a[0]) and DB.I.has(a[1]): Net.to(a[0],"give",[a[1],a[2],a[3]]); Net.all("handed",[from,a[0],a[1],a[2]])
			else: Net.to(from,"give",[a[1],a[2],a[3]])
		"ping": Net.all("ping", [a[0], a[1], players[from].info.name, players[from].info.col])
		"altar":
			if not boss and not rite.on(): Net.all("snd",["bell_mid",world.info.poi[a[0]].x,world.info.poi[a[0]].z,4,90]); rite.begin(a[0])
		"rnote": rite.hit(int(a[0]))
		"ev": _event(a[0], a[1], from)
		"choice": if S.stage == 15: S.flags["end"] = a[0]; Net.all("flag", ["end", a[0]]); _stage(16); Net.all("ending", [a[0]])
func call_boss(k: String) -> void: # напев сыгран верно: страж идёт
	var o: Array = OFF[k]; if boss: return
	var q: Dictionary = world.info.poi[k]; Net.all("snd", ["bell_big", q.x, q.z, 6, 200]); if o[1] == "boss5": Net.all("say", ["k1"])
	if o[1] == "boss6": Net.all("say", ["l1"])
	get_tree().create_timer(3.0 if o[1] != "boss5" else 9.0).timeout.connect(func(): var b = spawn(o[1], Vector3(q.x, 0, q.z-6)); b.mhp *= 1+.7*(players.size()-1); b.hp = b.mhp; b.enr = 30; Net.all("boss", [b.id, o[1]]))
func _drop(id: String, n: int, p: Vector3, q := 1, wait := 0.0) -> void:
	var k := S.nid as int; S.nid += 1; var o := p; p += Vector3(randf_range(-.9,.9),0,randf_range(-.9,.9)); Net.all("drop+", [k, id, n, p.x, p.z, o.x, o.z, q, wait])
func prey_die(mb: Mob) -> void:
	var dv := _fallv(mb,0); _corpse(mb,1); Net.all("mdie",[mb.id,0,"",dv.x,dv.z])
	if mb.zone >= 0: zones[mb.zone].ids.erase(mb.id); if zones[mb.zone].ids.is_empty(): zones[mb.zone].next = S.t+DAY*1.2
func _fallv(mb: Mob, from: int) -> Vector3: # с какой скоростью тело валится: свой разбег и толчок удара
	var v := mb.vel*Vector3(.85,0,.85); if players.has(from): var o: Vector3 = mb.position-players[from].position; o.y = 0; if o.length() < 6: v += o.normalized()*(1.6 if mb.def.r < .7 else .6)
	v = v.limit_length(6.0) if mb.type in Life.CORP else Vector3.ZERO; mb.set_meta("dv",v); return v
func _corpse(mb: Mob, loot: int) -> void:
	if not mb.type in Life.CORP or gy(mb.position.x,mb.position.z) < -.3: return
	if S.corpses.size() > 24: Net.all("corpse-",[S.corpses.keys()[0]])
	S.nid += 1; Net.all("corpse+",[int(S.nid),mb.type,mb.position.x+mb.get_meta("dv",Vector3.ZERO).x*.25,mb.position.z+mb.get_meta("dv",Vector3.ZERO).z*.25,mb.yaw,S.t,loot,mb.id])
func gone(mb: Mob) -> void: # ушёл из мира без добычи
	if mb.zone >= 0: zones[mb.zone].ids.erase(mb.id); if zones[mb.zone].ids.is_empty(): zones[mb.zone].next = S.t+DAY*.6
	mobs.erase(mb.id); mb.queue_free()
func _kill(mb: Mob, from: int) -> void:
	if mb.dead or not mobs.has(mb.id): return
	var dv := _fallv(mb,from); _corpse(mb,0)
	if mb.def.has("elite"): _flag(mb.type); Net.all("elite",[mb.type])
	var mul := 1.0+(.5*(players.size()-1) if mb.def.has("boss") else 0.0); if players.has(from): mul += players[from].get_meta("loot",0.0)
	S.kills[mb.type] = S.kills.get(mb.type,0)+1; Net.all("mdie", [mb.id, from, mb.get_meta("kk","melee"),dv.x,dv.z]); for d in DB.roll(mb.def.drop, mul, .85 if not mb.def.has("boss") and not mb.def.has("elite") else 1.0): _drop(d[0], d[1], mb.position)
	if mb.def.has("boss") and int(mb.def.boss) in [1,2,3,4] and not S.flags.has("tro%d" % mb.def.boss): _flag("tro%d" % mb.def.boss); _drop("i_tro%d" % mb.def.boss,1,mb.position)
	raid.on_kill(mb)
	if mb.zone >= 0: zones[mb.zone].ids.erase(mb.id); if zones[mb.zone].ids.is_empty(): zones[mb.zone].next = S.t+DAY*1.7
	if mb.def.has("boss"):
		for k in mobs.keys(): if mobs[k].get_meta("add",0) == mb.id and not mobs[k].dead: Net.all("mdie", [k, from])
		_event("boss", mb.type, from)
func spawn(t: String, p: Vector3, z := -1) -> Mob:
	t = Pack.kind(self,t,p); var m = Mob.new(); var id := nid; nid += 1; p.y = gy(p.x,p.z); add_child(m); m.setup(self, id, t, p); m.zone = z; if m.hum_: m.mhp *= [1,1.0,1.9,3.1,4.6][m.tr]; m.def = m.def.duplicate(); m.def.dmg = m.def.dmg*[1,1.0,1.7,2.5,3.2][m.tr]
	m.mhp *= (1+.25*(players.size()-1))*df("boss" if m.def.has("boss") or m.def.has("elite") else "mob"); m.hp = m.mhp; mobs[id] = m; return m

# --- сюжетная машина ---
const ST := ["radio","axe","fire","bench","village","boss1","relay","boss2","boss3","tape","power","boss4","boss5","gate","boss6","choice","end"]
func _event(n: String, v: String, from: int) -> void:
	match n:
		"radio": if S.stage == 0: _flag("radio"); for i in world.statics.size(): if world.statics[i][4] == "radio": Net.all("rst", [i])
		"craft": if v == "w_axe_stone" or v == "w_axe_flint": _flag("axe")
		"build":
			if v == "b_campfire": _flag("fire")
			if v == "b_workbench": _flag("bench"); for k in DB.B: if DB.B[k].how == "bench" and not S.kb.has(k): S.kb[k] = 1; Net.all("kb", [k])
			if B_ROOF.has(v) and not S.flags.has("b1"): _flag("b1"); if S.stage > 0 and S.stage < 13: Net.all("say", ["b1"])
			if v == "b_forge" and not S.flags.has("b2"): _flag("b2"); if S.stage > 0 and S.stage < 13: Net.all("say", ["b2"])
		"note": if not v in S.notes: S.notes.append(v); Net.all("noted", [v])
		"tape": _flag("tape"); if not "t04" in S.notes: S.notes.append("t04"); Net.all("noted", ["t04"])
		"way": S.ways[v] = 1; Net.all("way", [v])
		"relay": if S.stage == 6: _flag("relay")
		"beacon": _flag("beac"+v); for i in world.statics.size(): if world.statics[i][4] == "beacon" and world.statics[i][5] == v: Net.all("rst",[i]); Net.all("snd",["fire_start",world.statics[i][1],world.statics[i][2],6,80])
		"gen": _flag("gen"+v); Net.all("snd", ["drill", players[from].position.x, players[from].position.z, 4, 60]); if S.flags.has("gen0") and S.flags.has("gen1") and S.flags.has("gen2"): _flag("power")
		"gate":
			var c := 0; for i in 5: if S.flags.has("boss%d" % (i+1)): c += 1
			if c == 5: _flag("gate"); Net.all("snd", ["bell_big", 20.0, -690.0, 8, 300])
			else: Net.to(from, "toast", ["Крючьев пять. Знаков у вас: %d." % c])
		"boss":
			var nw: bool = not S.flags.has(v); _flag(v); Net.all("bosswin", [v, nw])
	_advance()
func _flag(k: String) -> void: if not S.flags.has(k): S.flags[k] = 1; Net.all("flag", [k, 1])
func _advance() -> void:
	while S.stage < ST.size()-2 and S.flags.has(ST[S.stage]): _stage(S.stage+1)
const SAY := {1:["v01","v02","v03"],3:["v04"],4:["v05"],5:["v06","v07"],6:["v08","v09"],7:["v10"],8:["v11"],9:["v13"],10:["v14"],11:["v15"],12:["v16","v17","v18"],14:["v19"]}
func _stage(n: int) -> void:
	S.stage = n; Net.all("stage", [n]); for l in SAY.get(n, []): Net.all("say", [l])
func _host_tick(d: float) -> void:
	# сон
	if slgo and sleepers.size() > 0:
		tz += d
		if tz > 2.5: tz = 0; var f := fposmod(S.t/DAY,1.0); S.t += DAY*(fposmod(.29-f,1.0)); sleepers.clear(); slgo = false; S.wt = minf(S.wt,S.t-1); S.plan = []; S.hush = maxf(S.hush, S.t+DAY*.3); Net.all("wake", [S.t])
	else: tz = 0
	# деревня
	if S.stage == 4: for k in players: var q: Dictionary = world.info.poi.village; if Vector2(players[k].position.x-q.x, players[k].position.z-q.z).length() < 24: _flag("village"); _advance(); break
	# погода
	if S.t > S.wt: _forecast()
	while S.plan.size() and S.t >= S.plan[0][0]:
		var pw: Array = S.plan.pop_front(); Net.all("weather",[pw[1],pw[2]])
		if S.stage > 1 and S.stage < 12: if pw[1] == "rain" and randf() < .6: Net.all("say", ["r1"])
		if pw[1] == "storm" and S.stage in [2,3,4,5,6,7] and randf() < .6: Net.all("say", ["r2"])
	raid.host_tick(d); farm.host_tick(d)
	var f := night(); if f > .5 and get_meta("nt",0.0) <= .5 and S.stage in [2,3,4,5,6,7,8]: if day() == 1: Net.all("say", ["n1"]) 
	if f > .5 and get_meta("nt",0.0) <= .5 and day() == 3 and S.stage < 12: Net.all("say", ["n2"])
	set_meta("nt", f)
	# Тишь
	if S.t > S.hush and S.stage >= 5 and boss == null and not hush_on and not ended:
		S.hush_n += 1; Net.all("hush", [true]); set_meta("he", S.t+55+9*S.flags.size()*.3); set_meta("hs", 6.0); if S.stage < 13: Net.all("say", ["h1" if S.hush_n%2 else "h2"])
	if hush_on and (S.t > get_meta("he",0.0) or boss): Net.all("hush", [false])
	if not hush_on and S.t > S.hush and S.stage >= 5: S.hush = S.t+DAY*randf_range(1.0,1.7)*(1.0 if S.stage < 9 else .75)
	for i in S.dead.keys():
		if randf() < .02 and S.t > S.dead[i]:
			var p := world.ppos(i); var ok := true
			for k in players: if players[k].position.distance_to(p) < 45: ok = false
			if ok and _bnear(p,7).is_empty(): S.dead.erase(i); Net.all("prop+", [i])
# один характер на день: ясный, облачный или дождливый. Дождь приходит раз в 2–4 дня, но не чаще двух дней подряд
func _forecast() -> void:
	var D0: float = floorf(S.t/DAY)*DAY; S.wt = D0+DAY; var L := []; var f: float = (S.t-D0)/DAY; var p: float = [.12,.30,.55,.8,1.0][clampi(int(S.dry),0,4)]
	if S.wrow >= 2: p = 0.0
	if day() <= 1: L = [[0,"clear",0.0]]; S.dry = 1
	elif randf() < p:
		var a := randf_range(.12,.55); var ln := randf_range(.30,.48); var wi := randf_range(.22,1.0); L = [[0,"cloud",0.0],[a,"rain",wi]]
		if wi > .62 and randf() < .55: L.append([a+ln*.35,"storm",1.0]); L.append([a+ln*.72,"rain",wi*.6])
		L.append([a+ln,"cloud",0.0]); if a+ln < .86: L.append([a+ln+randf_range(.08,.14),"clear",0.0])
		S.dry = 0; S.wrow += 1
	else:
		var wetd: bool = S.dry == 0; S.wrow = 0; S.dry += 1
		if randf() < (.55 if wetd else .22): L.append([0,"fog",0.0]); L.append([randf_range(.34,.44),"cloud" if randf() < .5 else "clear",0.0]) # утренний туман
		elif randf() < .4: L.append([0,"cloud",0.0]); L.append([randf_range(.4,.6),"clear",0.0])
		else: L.append([0,"clear",0.0]); if randf() < .45: L.append([randf_range(.45,.7),"cloud",0.0])
		if S.dry >= 2 and day() > 4 and randf() < .12: L.append([randf_range(.6,.75),"storm",.08]); L.append([.93,"cloud",0.0]) # сухая гроза
	var pl := []; var last = null
	for q in L:
		if q[0] <= f: last = q
		else: pl.append([D0+q[0]*DAY,q[1],q[2]])
	if last != null: pl.push_front([S.t,last[1],last[2]])
	S.plan = pl
var ztick := 0.0
func _hush_spawn() -> void:
	for k in players:
		var p: Player = players[k]; var near := 0
		for m in mobs: if mobs[m].type in ["husk","echo"] and not mobs[m].dead and mobs[m].position.distance_to(p.position) < 26: near += 1
		if safe(p.position) or near > 4: continue
		var t := "husk" if S.stage < 11 else ("echo" if randf() < .45 else "husk"); var a := randf()*TAU; var q := p.position+Vector3(cos(a),0,sin(a))*13
		if gy(q.x,q.z) > .1 and not in_base(q): var m = spawn(t, q); m.enr = 25; if t == "husk": m.mhp *= 1+.5*maxi(0,S.stage-6); m.hp = m.mhp; m.def = m.def.duplicate(); m.def.dmg = m.def.dmg*(1+.25*maxi(0,S.stage-6))
func _zones() -> void:
	var cl := calm()
	for i in zones.size():
		var z: Dictionary = zones[i]; var bd := 1e9
		for k in players: bd = minf(bd, Vector2(players[k].position.x-z.p.x, players[k].position.z-z.p.z).length())
		if z.ids.is_empty() and bd < 62 and (bd > 24 or bd > 9 and world.biome(z.p.x,z.p.z) == 7) and S.t > z.next:
			var base: bool = _bnear(z.p, 22).size() > 2 or in_base(z.p)
			if base: z.next = S.t+DAY; continue
			if cl and not DB.M[z.t].ai in ["flee","bird"] and Vector2(z.p.x-2,z.p.z-806).length() < 240: continue
			if DB.M[z.t].has("elite") and S.flags.has(z.t): z.next = 1e12; continue
			for j in z.n+(1 if players.size() > 2 and not DB.M[z.t].has("elite") else 0):
				var a := randf()*TAU; var p: Vector3 = z.p+Vector3(cos(a),0,sin(a))*randf()*z.r*.7; p = world.push(p, .8)
				for tr in 6: if in_base(p): a = randf()*TAU; p = world.push(z.p+Vector3(cos(a),0,sin(a))*randf_range(.4,1.3)*z.r,.8)
				if in_base(p): continue
				if gy(p.x,p.z) > -.8: var m = spawn(z.t, p, i); m.home = p; z.ids.append(m.id)
		elif not z.ids.is_empty() and bd > 105:
			for id in z.ids: if mobs.has(id): mobs[id].queue_free(); mobs.erase(id)
			z.ids.clear()
	# ночные гости
	if night() > .7 and randf() < .055 and not cl:
		for k in players:
			var p: Player = players[k]; var b := world.biome(p.position.x,p.position.z)
			if near_fire(p.position,14) or _bnear(p.position,16).size() > 6 or b in [0,7]: continue
			var c := 0; for m in mobs: if not mobs[m].dead and mobs[m].position.distance_to(p.position) < 40: c += 1
			if c < 4: var a := randf()*TAU; var q := p.position+Vector3(cos(a),0,sin(a))*24; if gy(q.x,q.z) > .2 and not in_base(q): spawn(["","husk","husk","drowned","hazmat","wolf2","echo"][b], q)
	for id in mobs.keys():
		var m: Mob = mobs[id]; if m.dead or m.zone >= 0 or m.def.has("boss"): continue
		var bd := 1e9; for k in players: bd = minf(bd, players[k].position.distance_to(m.position))
		if bd > (150 if m.has_meta("raid") else 60 if m.st != "hunt" and m.panic <= 0 else 85) or (m.type == "husk" and night() < .1 and not hush_on and bd > 18): m.queue_free(); mobs.erase(id)
	if boss and is_instance_valid(boss) and not boss.dead:
		var far := true; for k in players: if players[k].position.distance_to(boss.position) < 75 and not (players[k].has_meta("dead") and players[k].get_meta("dead")): far = false
		if far: set_meta("bf", get_meta("bf",0.0)+.5)
		else: set_meta("bf", 0.0)
		if get_meta("bf",0.0) > 14: var id = boss.id; mobs[id].queue_free(); mobs.erase(id); Net.all("bossgone", [id])

# ================= КЛИЕНТ =================
func on_pstate(id: int, a: Array) -> void:
	if not players.has(id): return
	var p: Player = players[id]; p.tpos = Vector3(a[0], gy(a[0],a[1]), a[1]); p.yaw = a[2]; p.hp = a[5]
	if p.position.distance_to(p.tpos) > 8: p.position = p.tpos
	p.pstate = int(a[6]); if p.pstate & 128: p.tpos.y = .09
	if p.pstate & 8192: p.yaw = a[2]; p.rowv = 1.0 if p.tpos.distance_to(p.position) > .05 else 0.0
	if a[3] >= 0 and Player.ANIMS[a[3]] == "block_w_hit": p.pose.kick = 1.0
	elif a[3] >= 0: p.ax.play(Player.ANIMS[a[3]], a[4], Player.ANIMS[a[3]] in Animx.WHOLE and (Player.ANIMS[a[3]] == "roll" or p.vel.length() < 1.0)); if not Player.ANIMS[a[3]].begins_with("em_") and not Player.ANIMS[a[3]] in ["cheer","gather"]: p.fight_t = 6.0
	if a[3] >= 0 and Player.ANIMS[a[3]] == "roll": p.roll_snd()
	if a[3] >= 0 and Player.ANIMS[a[3]] in ["dig","fill"]: p._soil(a[4],Player.ANIMS[a[3]] == "dig")
	elif a[3] >= 0 and Player.ANIMS[a[3]] == "mow": Snd.play("mow",p.position,-3,.08)
	elif a[3] >= 0 and Player.ANIMS[a[3]] in ["rs1","rs4"]: fx.sonic(p,a[4]*.47,Player.ANIMS[a[3]] == "rs4")
	if a[3] >= 0 and Player.ANIMS[a[3]].left(2) in ["sw","ax","mc","dg","du","gs","ga","sp","ss"]: p.trail.start(a[4]*.2, a[4]*.62, Color(1,.95,.85))
	p.fight_t = maxf(0, p.fight_t-.05)
func on_mobs(b: PackedFloat32Array) -> void:
	for i in range(0, b.size(), 7):
		var id := int(b[i]); var t: String = DB.MOB_IDS[int(b[i+1])]
		if not mobs.has(id): var m = Mob.new(); add_child(m); m.setup(self, id, t, Vector3(b[i+2], gy(b[i+2],b[i+3]), b[i+3])); mobs[id] = m
		var q: Mob = mobs[id]
		if q.dead: continue
		q.tpos = Vector3(b[i+2], q.position.y, b[i+3]); q.tyaw = b[i+4]; q.frac = b[i+5]; q.seen = 0; q.st = ["","graze","sleep","chase","fly","stalk"][int(b[i+6])%10]; if q.st == "fly" and q.alt == 0: q.alt = q.def.get("alt_h",0.0); q.aware = int(b[i+6]/10)/10.0
func on_client(m: String, a: Array) -> void:
	match m:
		"pjoin": if a[0] != multiplayer.get_unique_id(): add_player(a[0], a[1]); Snd.play("quest", null, -8)
		"eq": if players.has(a[0]) and a[0] != me.pid: players[a[0]].set_eq(a.slice(1))
		"pshake": world.shake(a[0])
		"pdie": _prop_die(a)
		"prop+": S.dead.erase(a[0]); world.set_prop(a[0], true)
		"mhurt":
			if mobs.has(a[0]): mobs[a[0]].hurt(a[1], a[2], a[3], a[4] if a.size() > 4 else 0)
		"mdie":
			if mobs.has(a[0]):
				var mb: Mob = mobs[a[0]]; if a.size() > 4: mb.set_meta("dv",Vector3(a[3],0,a[4]))
				mb.kill(); mobs.erase(a[0]); Snd.play(mb.def.snd if mb.def.snd != "" else "hit_flesh", mb.position, 0, .2)
				if a[1] == me.pid: me.stats.kills += 1; me.xp("bow" if a.size() > 2 and a[2] == "bow" else "melee", 2)
				if mb == boss: boss = null
		"manim": if mobs.has(a[0]) and not Net.is_host(): mobs[a[0]].do_anim(a[1], a[2])
		"corpse+": S.corpses[a[0]] = a.slice(1)
		"corpse~": if S.corpses.has(a[0]): S.corpses[a[0]][1] = a[1]; S.corpses[a[0]][2] = a[2]; S.corpses[a[0]][3] = a[3]
		"diff": diff = clampi(int(a[0]),0,2); S.diff = diff; ui.toast("Сложность: "+Main.DIFF[diff][0].to_lower())
		"corpse-": S.corpses.erase(a[0])
		"corpse0": if S.corpses.has(a[0]): S.corpses[a[0]][5] = 0
		"elite": Snd.sting("st_win"); ui.banner(DB.story.elites[a[0]][0].to_upper()+" ПОВЕРЖЕН" if a[0] != "e_weaver" and a[0] != "e_mother" else DB.story.elites[a[0]][0].to_upper()+" ПОВЕРЖЕНА","Во фляге стало больше места"); me.flask_fill()
		"blv":
			if S.builds.has(a[0]):
				var wb: Dictionary = S.builds[a[0]]; _bidx_del(a[0],wb); if bnodes.has(a[0]): bnodes[a[0]].queue_free(); bnodes.erase(a[0])
				wb["lv"] = a[1]; _bnode(a[0]); bxt = -1.0; ui.banner(DB.BENCH[a[1]].n,DB.BENCH[a[1]].d); Snd.sting("st_place"); fx.smoke(Vector3(wb.x,wb.y+.6,wb.z),Color(.7,.62,.5),1.0,12); fx.burst(Vector3(wb.x,wb.y+1.1,wb.z),Color("ffd27a"),26,.05,4,.8,3,true)
		"nocrew": ui.toast("В лодке нет свободных мест.")
		"crew":
			if S.builds.has(a[0]): S.builds[a[0]]["crew"] = a[1]; if a[1].has(me.pid) and me.boat != a[0]: me.sit_boat(a[0])
			if me.boat == a[0] and S.builds.has(a[0]): me.on_crew(a[1])
		"boat":
			if not S.builds.has(a[0]): return
			for k in S.builds: # груз едет вместе с лодкой
				var cg: Dictionary = S.builds[k]; if cg.get("on",0) != a[0]: continue
				var cz: float = DB.B[S.builds[a[0]].t].cargo; bcell[Vector2i(floori(cg.x/4),floori(cg.z/4))].erase(k); cg.x = a[1]+sin(a[3]*PI/4)*cz; cg.z = a[2]+cos(a[3]*PI/4)*cz; cg.r = a[3]; var cc := Vector2i(floori(cg.x/4),floori(cg.z/4)); if not bcell.has(cc): bcell[cc] = []
				bcell[cc].append(k)
			var bo: Dictionary = S.builds[a[0]]; bcell[Vector2i(floori(bo.x/4),floori(bo.z/4))].erase(a[0]); bo.x = a[1]; bo.z = a[2]; bo.r = a[3]; bo["drv"] = a[4]; var ck := Vector2i(floori(a[1]/4),floori(a[2]/4))
			if not bcell.has(ck): bcell[ck] = []
			bcell[ck].append(a[0])
		"stun": if mobs.has(a[0]): var mb: Mob = mobs[a[0]]; mb.stun = a[1]; mb.do_anim("hurt", a[1]*.5); mb.st = "chase"; fx.num(mb.position+Vector3(0,2.4,0), "ОГЛУШЁН", Color("ffe2a0"), .8)
		"tele": for q in a: fx.tele(q)
		"proj": for q in a: fx.proj(q)
		"bfx": bfx.run(a)
		"rite": rite.on_rite(a)
		"rnote": rite.on_note(a)
		"arrow": fx.proj(a)
		"strike": life.strike(a[0])
		"snd": Snd.play(a[0], Vector3(a[1], gy(a[1],a[2]), a[2]), a[3], .05, a[4])
		"bphase": if mobs.has(a[0]): Snd.sting("st_boss"); cam_shake(me.position, .5); if mobs[a[0]].type == "boss6": Snd.say(["l2","l3"][clampi(a[1]-1,0,1)])
		"boss":
			if not Net.is_host() and not mobs.has(a[0]): var mb = Mob.new(); add_child(mb); var q: Dictionary = world.info.poi["circle"+a[1].right(1)]; mb.setup(self, a[0], a[1], Vector3(q.x,0,q.z-6)); mobs[a[0]] = mb
			boss = mobs[a[0]]; ui.boss_intro(a[1]); Snd.sting("st_boss"); Snd.play("boom", boss.position, 0, 0, 120); fx.smoke(boss.position, Color(.6,.6,.6), 4, 24); cam_shake(me.position, .7)
		"bossgone":
			if not Net.is_host() and mobs.has(a[0]): mobs[a[0]].queue_free(); mobs.erase(a[0])
			boss = null; ui.toast("Он ушёл обратно. Пока.")
		"bosswin": _boss_win(a[0], a[1])
		"drop+": _drop_node(a)
		"drop-":
			if drops.has(a[0]):
				var d: Dictionary = drops[a[0]]; drops.erase(a[0]); var n: Node3D = d.node; var tgt: Player = players.get(a[1]); var tw := create_tween(); tw.tween_property(n, "position", (tgt.position if tgt else n.position)+Vector3(0,1,0), .16); tw.tween_callback(n.queue_free)
		"give": var l: int = me.add(a[0], a[1], a[2]); Snd.play("pickup", null, -4); if l > 0: Net.ask("drop", [a[0], l, me.position.x, me.position.z, a[2]])
		"mow":
			land.mow(Vector3(a[0],0,a[1]),a[2]); var mf := Vector3(sin(a[2]),0,cos(a[2])); for k in 5: var mp := Vector3(a[0],0,a[1])+mf.rotated(Vector3.UP,(k-2)*.45)*1.7; mp.y = world.h(mp.x,mp.z)+.12; fx.clods(mp,mf.rotated(Vector3.UP,1.2)*1.4+Vector3(0,1.2,0),7,Color("7f9446"),.028)
		"terr": land.dig(Vector3(a[0],0,a[1]),a[2],a[3] if a.size() > 3 and a[3] < 9000.0 else INF); fx.smoke(Vector3(a[0],world.h(a[0],a[1])+.1,a[1]),Color(.42,.34,.26),.28,4)
		"moved":
			if S.builds.has(a[0]):
				var mb2: Dictionary = S.builds[a[0]]; _bidx_del(a[0],mb2); if bnodes.has(a[0]): bnodes[a[0]].queue_free(); bnodes.erase(a[0])
				if B_FLOOR.has(mb2.t): land.floor_changed(mb2)
				mb2.x = a[1]; mb2.y = a[2]; mb2.z = a[3]; mb2.r = a[4]; _bnode(a[0]); fire._repaint(); land.dirty = true; if B_FLOOR.has(mb2.t): land.floor_changed(mb2)
				Snd.play("build",Vector3(a[1],a[2],a[3])); fx.smoke(Vector3(a[1],a[2]+.2,a[3]),Color(.6,.52,.42),.6,6)
		"build":
			S.builds[a[0]] = a[1]; _bnode(a[0]); land.dirty = true; if B_FLOOR.has(a[1].t): land.floor_changed(a[1])
			fire.trample(a[1]); Snd.play("build" if a[1].t != "b_campfire" else "fire_start", Vector3(a[1].x,a[1].y,a[1].z)); fx.smoke(Vector3(a[1].x,a[1].y+.2,a[1].z), Color(.6,.52,.42), .7, 7); bnodes[a[0]].scale = Vector3.ONE*.8; create_tween().tween_property(bnodes[a[0]], "scale", Vector3.ONE, .22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		"unbuild":
			if not S.builds.has(a[0]): return
			var ub: Dictionary = S.builds[a[0]]; var tb: bool = Fire.TR.has(ub.t)
			if a.size() > 1 and bnodes.has(a[0]): # кровля рушится вниз
				var fl: Node3D = bnodes[a[0]].duplicate(0); add_child(fl); var yy: float = world.h(ub.x,ub.z)-bnodes[a[0]].position.y-1.6; var tw := create_tween().set_parallel(); tw.tween_property(fl,"position:y",fl.position.y+yy,.55).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD); tw.tween_property(fl,"rotation",fl.rotation+Vector3(randf_range(-.5,.5),0,randf_range(-.5,.5)),.55); tw.chain().tween_callback(func(): fx.smoke(Vector3(ub.x,world.h(ub.x,ub.z)+.3,ub.z),Color(.5,.44,.36),1.1,10); Snd.play("break_wood",Vector3(ub.x,ub.y,ub.z),2); fl.queue_free())
			_bdel(a[0]); if tb: fire._repaint()
			if Net.is_host() and (DB.B[ub.t].snap == "edge" or B_ROOF.has(ub.t) or ub.t in ["b_pillar","b_pillar2","b_fireplace"]): _roofs_fall.call_deferred(ub.x,ub.z)
		"door": if S.builds.has(a[0]): S.builds[a[0]]["open"] = a[1]; create_tween().tween_property(bnodes[a[0]].get_node("door"), "rotation:y", 1.7 if a[1] else 0.0, .3); Snd.play("door", bnodes[a[0]].position)
		"box":
			S.boxes[a[0]] = a[1]; ui.dirty = true
			if a[0].begins_with("s") and world.statics[int(a[0].substr(1))][0] == "bag" and a[1].all(func(x): return x == null): world.refresh_static(int(a[0].substr(1))); pings = pings.filter(func(p): return p[4] < 5000)
		"grave+":
			S.graves.append([a[0], a[1], a[3]]); add_bag(a[0], a[1]); S.boxes["s%d" % (world.statics.size()-1)] = a[2]; pings.append([a[0], a[1], "Вещи: "+a[3], Color("ffb0a0"), 9999.0])
		"learn":
			(S.kb if a[1] else S.recipes)[a[0]] = 1; ui.learned(a[0], a[1], a[2]); Snd.play("learn"); for i in world.statics.size(): if world.statics[i][4] == "scroll" and world.statics[i][5] == a[0]: world.refresh_static(i)
			ui.dirty = true
		"kb": S.kb[a[0]] = 1; ui.dirty = true
		"seen": S.seen[a[0]] = 1
		"dev": ui.dev.on_dev(a[0])
		"devlearn": ui.dev.on_learn()
		"flag": S.flags[a[0]] = a[1]; if a[0] in ["boss3","tape"]: for i in world.statics.size(): if world.statics[i][4] == "tape4": world.refresh_static(i)
		"rst": world.refresh_static(a[0])
		"stage": S.stage = a[0]; ui.quest(true); Snd.play("quest"); if a[0] == 14: ui.toast("Врата открыты.","quest")
		"say": Snd.say(a[0])
		"noted": if not a[0] in S.notes: S.notes.append(a[0])
		"way": S.ways[a[0]] = 1; ui.toast("Камень-путь отозвался: %s" % DB.story.places.get(a[0],"бункер"), "quest")
		"begin": S.erase("lob"); ui.begin()
		"weather": S.weather = a[0]; weather = a[0]; S["wi"] = a[1] if a.size() > 1 else .7
		"burn": fire.on_burn(a[0])
		"swarn": fire.strike_risk(a[1],a[0])
		"campfire":
			if S.builds.has(a[0]):
				var cb: Dictionary = S.builds[a[0]]; cb["out"] = not a[1]; cb["wt"] = 0.0; var cp := Vector3(cb.x,cb.y,cb.z); var cn: Node3D = bnodes.get(a[0]); var cf = cn.get_node_or_null("fire") if cn else null
				if not a[1]:
					fx.smoke(cp+Vector3(0,.5,0),Color(.75,.77,.8),1.3,14); Snd.play("sizzle",cp,0,.05,30); if cf: cf.name = "x"; cf.queue_free()
				elif cn: cn.queue_free(); bnodes.erase(a[0]); bcell[Vector2i(floori(cb.x/4),floori(cb.z/4))].erase(a[0]); cb.erase("out"); _bnode(a[0]); Snd.play("fire_start",cp)
		"bhp": if S.builds.has(a[0]): S.builds[a[0]].hp = a[1]; fx.burst(Vector3(S.builds[a[0]].x,S.builds[a[0]].y+1,S.builds[a[0]].z),Color("c9a878"),8,.08,2.4)
		"bset": if S.builds.has(a[0]): S.builds[a[0]][a[1]] = a[2]; raid.on_set(a[0],a[1],a[2]); if DB.B[S.builds[a[0]].t].has("pen") and bnodes.has(a[0]): farm.on_node(a[0],bnodes[a[0]])
		"port": home.on(a[0],a.slice(1))
		"gone+": raid.on_gone(a[0])
		"raid": raid.on_raid(a)
		"sl":
			slc = [a[0],a[1]]; if a[2] != "":
				if players.size() > 1: ui.toast("%s: спим до утра." % a[2])
				if me.sleeping: var tw := create_tween(); tw.tween_property(ui.over,"color",Color(0,0,0,1),1.8)
		"wake": me.flask_fill(); S.t = a[0]; env.tick.call_deferred(0.0,true); fire._repaint(); me.sleeping = false; me.fx["rested"] = 720.0; me.hp = me.max_hp(); ui.fade_wake()
		"time": if not Net.is_host(): S.t = a[0]
		"hush":
			hush_on = a[0]; if hush_on: Snd.play("hush_in"); ui.banner("ТИШЬ", "Держись у огня или там, где звенит")
			elif S.stage > 0: Snd.play("hush_out")
		"power": _power(a)
		"bombfx": var n := Lib.inst("i_bomb"); add_child(n); n.position = Vector3(a[0], gy(a[0],a[1])+1.3, a[1]); var e := Vector3(a[2], gy(a[2],a[3])+.2, a[3]); var tw := create_tween(); var o := n.position; tw.tween_method(func(t): n.position = o.lerp(e,t)+Vector3(0,sin(t*PI)*2.4,0); n.rotation.x = t*9, 0.0, 1.0, .6); tw.tween_callback(func(): n.queue_free(); Snd.play("boom", e, 0, .1, 70); Snd.play("reson", e); fx.ring(e, 4.4, Color("6ff0e0"), .45); fx.burst(e, Color("6ff0e0"), 30, .1, 9, .6, 8, true); fx.smoke(e, Color(.7,.9,.9), 1.8, 10); cam_shake(e, .5))
		"chat": ui.chat_line(a[0], a[1]); if a.size() > 2 and players.has(a[2]): ui.soc.bubble(players[a[2]],String(a[1]).left(60),Color("fff2d8"))
		"mark": ui.soc.on_mark(a[0],a[1],a[2],a[3],a[4])
		"phr": ui.soc.on_say(a[0],a[1])
		"handed": var pf = players.get(a[0]); var pt = players.get(a[1]); if pf and pt and me in [pf,pt]: ui.toast(("%s даёт тебе: %s ×%d" % [pf.info.name,DB.nm(a[2]),a[3]]) if pt == me else ("Отдано: %s ×%d" % [DB.nm(a[2]),a[3]]),"skill"); Snd.play("pickup",pt.position,-6)
		"ping": pings.append([a[0], a[1], a[2], a[3], 25.0]); Snd.play("think"); fx.ring(Vector3(a[0], gy(a[0],a[1]), a[1]), 2.5, a[3], 1.2)
		"toast": ui.toast(a[0])
		"ending": ui.ending(a[0])
		"bye": get_parent().to_menu(a[0])
func _prop_die(a: Array) -> void:
	var i: int = a[0]; S.dead[i] = S.dead.get(i, S.t+DAY*3); world.set_prop(i, false); land.dirty = true; var t := world.ptype(i); var p := world.ppos(i)
	if p.distance_to(me.position) > 70: return
	if t.begins_with("tree"):
		var n := Lib.inst(world.kindv(t,i), "low"); add_child(n); n.transform = world.xf(i); var dir := p-Vector3(a[1],p.y,a[2]); dir.y = 0; dir = dir.normalized() if dir.length() > .1 else Vector3.RIGHT; var ax := Vector3.UP.cross(dir).normalized(); var b0 := n.transform.basis; Snd.play("tree_fall", p, 2, .06, 60)
		var tw := create_tween(); tw.tween_method(func(k: float): n.transform = Transform3D(Basis(ax, k*k*1.5)*b0, p), 0.0, 1.0, 1.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var bf = fire.trees.get(i); if bf and is_instance_valid(bf): bf.reparent(n); bf.set_meta("t",maxf(bf.get_meta("t"),11.0))
		tw.tween_callback(func():
			cam_shake(p, .3)
			for k in 5: fx.burst(p+dir*(1+k*1.1)+Vector3(0,.3,0), Color("5f7a3a") if k > 1 else Color("8a6a48"), 10, .14, 3.5)
			if bf and is_instance_valid(bf): # лежит и догорает
				if Net.is_host(): fire.ignite(p+dir*3.0,3)
				bf.tree_exited.connect(func(): if is_instance_valid(n): n.queue_free())
			else: n.queue_free())
	elif DB.P.has(t) and DB.P[t][1] == "pick": Snd.play("break_stone", p, 0, .1, 50); fx.burst(p+Vector3(0,.6,0), Color("8a8c89"), 26, .22, 5.5); fx.smoke(p+Vector3(0,.4,0), Color(.6,.6,.58), 1.2, 9)
	else: fx.burst(p+Vector3(0,.3,0), Color("6f8a3e") if not t.begins_with("s_") else Color("8a7a6a"), 8, .08, 2.5)
var thrown_t := -9.0
func _drop_node(a: Array) -> void:
	var n := Lib.inst(DB.I[a[1]].m, "low"); add_child(n); var p := Vector3(a[3], maxf(gy(a[3],a[4]),-.05), a[4]); n.position = Vector3(a[5], p.y+.8, a[6]); n.scale = Vector3.ONE*(1.4 if DB.I[a[1]].t in ["mat","food","potion"] else 1.05); var up := .1+.30*world.grass_at(p.x,p.z); n.rotation.y = randf()*TAU
	var tw := create_tween(); tw.tween_method(func(t: float): n.position = Vector3(lerpf(a[5],p.x,t), p.y+up+sin(t*PI)*1.1, lerpf(a[6],p.z,t)), 0.0, 1.0, .45); if DB.I[a[1]].t in ["weapon","missile"]: n.rotation.x = PI/2
	var gl := Label3D.new(); gl.name = "lb"; gl.text = DB.nm(a[1])+("" if a[2] < 2 else " ×%d" % a[2]); gl.font_size = 30; gl.pixel_size = .0062; gl.outline_size = 9; gl.billboard = BaseMaterial3D.BILLBOARD_ENABLED; gl.no_depth_test = true; gl.top_level = true; gl.visible = false; gl.modulate = Color(1,.95,.85); n.add_child(gl)
	drops[a[0]] = {"id":a[1],"n":a[2],"p":p,"q":a[7],"node":n,"w":.5+(a[8] if a.size() > 8 else 0.0),"away":a.size() > 8 and a[8] >= 2.0 and tms-thrown_t < 1.0} # своё брошенное не липнет обратно, пока не отойдёшь
func _power(a: Array) -> void:
	var p: Player = players.get(a[0]); if p == null: return
	Snd.play("bell_mid", p.position, 2, .05, 70); fx.ring(p.position, 6, Color("ffd27a"), .8); fx.burst(p.position+Vector3(0,1,0), Color("ffd27a"), 26, .07, 6, .8, 3, true)
	if a[0] == me.pid or a[1] == 3 and p.position.distance_to(me.position) < 14: me.fx["p%d" % a[1]] = DB.POWERS[a[1]][2]; ui.toast(DB.POWERS[a[1]][0]+": "+DB.POWERS[a[1]][1], "skill")
func _boss_win(t: String, nw: bool) -> void:
	Snd.sting("st_win"); boss = null; ui.banner(DB.story.bosses[t][0].to_upper()+" ПАЛ", "" if t != "boss6" else "Наступила настоящая тишина"); cam_shake(me.position, .8); var n := int(t.right(1))
	if t == "boss5": Snd.say("k2")
	if n <= 5: me.power = n; ui.toast("Новая сила [Q]: %s" % DB.POWERS[n][0], "skill")

# ================= такт =================
func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion and orbit: tyaw -= clampf(e.relative.x,-90,90)*.0032; tpit = clampf(tpit+clampf(e.relative.y,-90,90)*.0026,-.33,.59)
	if e is InputEventMouseButton and e.pressed and not ui.modal():
		var wh := int(e.button_index == MOUSE_BUTTON_WHEEL_UP)-int(e.button_index == MOUSE_BUTTON_WHEEL_DOWN)
		if wh != 0 and building and btype != "" and not orbit and not e.ctrl_pressed: # колесо крутит всё, что крутится, с Ctrl приближает
			var sn_: String = DB.B[btype].snap; if sn_ == "free": brot = fposmod(brot+wh/3.0,8)
			elif sn_ == "cell": brot = fposmod(roundf(brot)+wh,4)
			Snd.play("ui_click",null,-14)
		elif wh != 0: zoom = clampf(zoom-1.2*wh,8.0 if orbit or building else 11.0,25.0)
		if building:
			if e.button_index == MOUSE_BUTTON_LEFT and me.lock <= 0 and not ui.soc.on: try_place()
			if e.button_index == MOUSE_BUTTON_RIGHT: ui.open_build()
func _process(d: float) -> void:
	if me == null: return
	if not S.get("lob",0) and not ui.dev.still: S.t += d
	tms += d
	# камера и прицел
	bz = lerpf(bz, (7.0 if boss.def.r < 2.4 else 10.0) if boss and is_instance_valid(boss) and boss.position.distance_to(me.position) < 40 else 0.0, minf(1,d*1.2))
	var tgt := me.position+Vector3(0,.8,0)+((aim-me.position)*Vector3(.09,0,.09)).limit_length(2.0)
	if bz > 1 and boss and is_instance_valid(boss): tgt += ((boss.position-me.position)*Vector3(.42,0,.42)).limit_length(7.0)*minf(1,bz/6)
	_occ(d); var want := tgt+_co(); cam.position = cam.position.lerp(want, minf(1,d*7)); shake = move_toward(shake, 0, d*1.6)
	cam.look_at(cam.position-_co()); kickv = kickv.lerp(Vector3.ZERO,minf(1,d*9)); cam.position += kickv*d*22.0*.35; if shake > 0: cam.position += Vector3(randf_range(-1,1),randf_range(-1,1),randf_range(-1,1))*shake*shake*.35
	_orbit(d); var mp := get_viewport().get_mouse_position() if not orbit else mpos; var o := cam.project_ray_origin(mp); var dir := cam.project_ray_normal(mp); var y := me.position.y
	if not bot:
		for i in 3: var k := (y+.0-o.y)/dir.y; aim = o+dir*k; if building: y = lerpf(y, gy(aim.x,aim.z), .7)
	if not bot: _find_tgt(o,dir)
	RenderingServer.global_shader_parameter_set("ppos", me.position); world.update_view(me.position); env.tick(d)
	if building and btype != "" and not ui.modal():
		_place_calc()
		if not Input.is_action_pressed("atk"): bwait = false
		if Input.is_action_pressed("atk") and moving == 0 and not bwait and DB.B[btype].snap != "free" and me.lock <= 0 and bok.get("ok",false) and can_pay(DB.B[btype].in) and get_meta("lp",Vector3.ZERO) != Vector3(bok.x,bok.y,bok.z): set_meta("lp", Vector3(bok.x,bok.y,bok.z)); try_place()
	# лодки качаются на воде
	for id in bnodes:
		if S.builds[id].has("on") and S.builds.has(S.builds[id].on): # груз качается вместе с лодкой
			var bb: Node3D = bnodes.get(S.builds[id].on); if bb: bnodes[id].transform = bb.transform*Transform3D(Basis(),Vector3(0,.13,DB.B[S.builds[S.builds[id].on].t].cargo))
			continue
		if not DB.B[S.builds[id].t].has("boat"): continue
		_oars(id,d); var bo: Dictionary = S.builds[id]; var bn: Node3D = bnodes[id]; var tt = tms+S.t*1.1+id; var by := Vector3(bo.x,sin(tt)*.04+.07,bo.z)
		if me.boat == id and not me.pas: bn.position = Vector3(me.hullp.x,by.y,me.hullp.z); bn.rotation = Vector3(sin(tt*.9)*.012-me.bv*.0028-sin(me.rowp*TAU)*.006*clampf(me.bv,0,3),me.byaw,cos(tt*.7)*.022+me.blean*.6)
		else: bn.position = bn.position.lerp(by,minf(1,d*8)); bn.rotation = Vector3(sin(tt*.9)*.012,lerp_angle(bn.rotation.y,bo.r*PI/4,minf(1,d*6)),cos(tt*.7)*.022)
	for id in bnodes: # люди сидят в лодке, а не догоняют её
		var bq: Dictionary = S.builds[id]; if not bq.has("crew"): continue
		var st_: Array = DB.B[bq.t].seats
		for i in bq.crew.size():
			var pl = players.get(bq.crew[i]) if bq.crew[i] else null
			if pl and pl.pstate & 128 and (pl != me or me.pas): pl.position = bnodes[id].transform*Vector3(st_[i][0],.02,st_[i][1]); pl.tpos = pl.position
	# крыши
	var in_ := roofs.has(Vector2i(floori(me.position.x/2), floori(me.position.z/2)))
	for k in roofs: var n: Node3D = bnodes.get(roofs[k]); if n: n.visible = not (in_ and n.position.distance_to(me.position) < 16) or false
	# подбор
	for k in drops:
		var q: Dictionary = drops[k]; q.w -= d; q.node.rotation.y += d*.8; var pdx: float = Vector2(q.p.x-me.position.x, q.p.z-me.position.z).length(); var lb = q.node.get_node_or_null("lb")
		if lb: lb.visible = pdx < 7.5; lb.global_position = q.node.global_position+Vector3(0,.75,0)
		if pdx < 16 and fmod(tms+S.t*.7+k*.37,2.6) < d: fx.burst(q.node.position+Vector3(0,.25,0),Color(1,.95,.75),3,.03,.9,.7,-.6,true)
		if q.get("away",false):
			if pdx > 2.8: q.away = false
			continue
		if q.w <= 0 and me.dead_t <= 0 and Vector2(q.p.x-me.position.x, q.p.z-me.position.z).length() < 1.7 and me.has_room(q.id): q.w = 1.5; Net.ask("pick", [k])
	if not Net.is_host():
		for id in mobs.keys(): if mobs[id].seen > 1.6 and mobs[id] != boss: mobs[id].queue_free(); mobs.erase(id)
	else:
		tsave += d; ztick += d
		if ztick > .5: _host_tick(ztick); _zones(); ztick = 0; if hush_on: set_meta("hq", get_meta("hq",0.0)+.5); if get_meta("hq") > 6: set_meta("hq",0.0); _hush_spawn()
		if tms > .08 and multiplayer.get_peers().size():
			tms = 0
			for pid in multiplayer.get_peers():
				if not players.has(pid): continue
				var pp: Vector3 = players[pid].position; var b := PackedFloat32Array()
				for id in mobs: var m: Mob = mobs[id]; if not m.dead and m.position.distance_to(pp) < 62: b.append_array([id, DB.MOB_IDS.find(m.type), m.position.x, m.position.z, m.yaw, m.frac, {"graze":1.0,"eat":1.0,"sleep":2.0,"chase":3.0,"fly":4.0,"stalk":5.0}.get(m.st,0.0)+10*int(m.aware*10)])
				for q in range(0, maxi(1,b.size()), 175): if b.size(): Net.ms.rpc_id(pid, b.slice(q, q+175))
			if randf() < .02: Net.all("time", [S.t])
		if tsave > 60: tsave = 0; save()
	for p in pings: p[4] -= d
	pings = pings.filter(func(p): return p[4] > 0)
	ex_t += d
	if ex_t > .4: ex_t = 0; _explore(); me.set_meta("loot", me.eqd("t").get("loot",0.0))
	RenderingServer.global_shader_parameter_set("ghush", 1.0 if hush_on else 0.0)
func _explore() -> void:
	var c := Vector2i(int((me.position.x+1024)/16), int((me.position.z+1024)/16)); var r := 6 if me.info.trait == "scout" else 4
	for x in range(-r,r+1): for y in range(-r,r+1): if x*x+y*y <= r*r+1: explored.set_pixel(clampi(c.x+x,0,127), clampi(c.y+y,0,127), Color.WHITE)
	for k in world.info.poi:
		var q: Dictionary = world.info.poi[k]
		if not seen_poi.has(k) and Vector2(q.x-me.position.x,q.z-me.position.z).length() < q.r+8:
			seen_poi[k] = 1; if not S.flags.has("p_"+k): S.flags["p_"+k] = 1; Snd.sting("st_place"); ui.banner(DB.story.places.get(k,"Бункер").to_upper(), World.BN[world.biome(q.x,q.z)])
func save_char() -> void:
	if me == null: return
	DirAccess.make_dir_recursive_absolute("user://chars"); var f := FileAccess.open("user://chars/%s_%s.json" % [S.wid, Net.pname.validate_filename()], FileAccess.WRITE); var q := me.pack(); q["ex"] = Marshalls.raw_to_base64(explored.get_data()); f.store_string(JSON.stringify(q))
func save() -> void:
	save_char(); if not Net.is_host(): return
	DirAccess.make_dir_recursive_absolute("user://saves"); var f := FileAccess.open("user://saves/%s.tmp" % slot, FileAccess.WRITE); var q := S.duplicate(); var bx := {}
	for k in S.boxes: bx[k] = S.boxes[k]
	q.boxes = bx; f.store_string(JSON.stringify(q)); f.close(); DirAccess.rename_absolute("user://saves/%s.tmp" % slot, "user://saves/%s.json" % slot); ui.saved()
static func norm(v): # JSON -> int там, где нужно
	if v is Dictionary: for k in v: v[k] = norm(v[k])
	elif v is Array: for i in v.size(): v[i] = norm(v[i])
	elif v is float and v == floorf(v) and absf(v) < 1e9: return int(v)
	return v

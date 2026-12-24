class_name Raid extends Node3D
# Чужие люди: лагеря и редкие набеги. Ловушки, сигналки, силки. Разбор старых построек.
var game
var on := {}               # идёт набег: {t, c, n, st, broke, took}
var tt := 0.0
var sthp := {}
const MATS := ["mat","food","ammo","potion"]

func setup(g) -> void: game = g
# ---------- где стоит база ----------
func bases() -> Array: # сундуки, вокруг которых есть хозяйство: [центр, построек, сундуки]
	var o := []
	for id in game.S.builds:
		var b: Dictionary = game.S.builds[id]; if not DB.B[b.t].has("box"): continue
		var p := Vector3(b.x,0,b.z); var hit := false
		for q in o: if q[0].distance_to(p) < 34: q[2].append(id); hit = true; break
		if not hit: o.append([p,game._bnear(p,24).size(),[id]])
	return o
func wealth(q: Array) -> int:
	var n := 0; for id in q[2]: for s in game.S.boxes.get(str(id),[]): if s and DB.I[s.id].t in MATS: n += int(s.n)
	return n
func host_tick(d: float) -> void:
	_traps(d)
	if on.size(): _run(d); return
	var S: Dictionary = game.S; if S.t < S.raid or S.stage < 4 or game.boss or game.hush_on or game.ended or game.day() < 4: return
	for q in bases():
		if q[1] < 9 or q[1] < 22 and wealth(q) < 50: continue # большое хозяйство видно и без набитых сундуков
		var c: Vector3 = q[0]; var near := false; for k in game.players: var pl: Player = game.players[k]; if Vector2(pl.position.x-c.x,pl.position.z-c.z).length() < 48 and not pl.sleeping: near = true
		if not near: continue
		if randf() > .02*d*2: return # приходят не минута в минуту
		start(q); return
func start(q: Array) -> void: # предупреждение, потом идут
	var c: Vector3 = q[0]; var a := randf()*TAU; var best := Vector3.INF
	for i in 72: var b := a+i*TAU/24; var p := c+Vector3(cos(b),0,sin(b))*(randf_range(40,46) if i < 24 else randf_range(30,60)); if game.gy(p.x,p.z) > .3 and game.world.slope(p.x,p.z) < (.9 if i < 48 else 1.4) and _way(p,c): best = p; break
	if best == Vector3.INF: game.S.raid = game.S.t+Game.DAY*.12; return
	var P: int = game.players.size(); var n := clampi(3+P/2+(1 if game.S.stage > 7 else 0)+(1 if game.S.rn > 2 else 0)+int(q[1]/35),3,9); if game.diff == 0: n = maxi(2,n-1)
	on = {"t":0.0,"c":c,"o":best,"n":n,"ids":[],"st":0,"broke":0,"took":0,"q":q}; Net.all("raid",["horn",best.x,best.z])
func _way(a: Vector3, b: Vector3) -> bool:
	for i in 12: var p := a.lerp(b,i/12.0); if game.world.h(p.x,p.z) < -.8: return false
	return true
func _run(d: float) -> void:
	on.t += d
	if on.st == 0:
		if on.t < 24: return
		on.st = 1; on.t = 0.0; var u: Vector3 = (on.c-on.o).normalized(); var s := Vector3(u.z,0,-u.x); var o2 := Vector3.INF
		if on.n >= 6: # большой отряд заходит с двух сторон
			for k in 12: var b2 := atan2(-u.z,-u.x)+PI*.6+k*PI*.07; var p2: Vector3 = on.c+Vector3(cos(b2),0,sin(b2))*42; if game.gy(p2.x,p2.z) > .3 and game.world.slope(p2.x,p2.z) < .9 and _way(p2,on.c): o2 = p2; break
		for i in on.n:
			var t: String = "bandit_l" if i == 0 and on.n > 3 else ("bandit_b" if i%3 == 2 else "bandit"); var m = game.spawn(t,game.world.push((o2 if o2 != Vector3.INF and i%2 == 1 else on.o)+s*(i-on.n/2.0)*1.7-u*randf()*2,.5)); m.job = "loot" if i%2 == 1 else "break"; if t != "bandit": m.job = "guard"
			m.home = on.c; m.set_meta("raid",1); m.aware = .0; m.yaw = atan2(u.x,u.z); on.ids.append(m.id)
		return
	var al := 0; var lead := false
	for id in on.ids:
		if game.mobs.has(id) and not game.mobs[id].dead:
			al += 1; if game.mobs[id].type == "bandit_l": lead = true
	if on.st == 1 and (al <= on.n*.34 or on.n > 3 and not lead and al <= on.n*.6 or on.t > 170): # хватит с них
		on.st = 2; on.t = 0.0
		for id in on.ids: if game.mobs.has(id): game.mobs[id].job = "run"
		if al > 0: Net.all("raid",["run",on.c.x,on.c.z])
	if al == 0 or on.st == 2 and on.t > 45:
		for id in on.ids: if game.mobs.has(id): game.gone(game.mobs[id])
		game.S.rn += 1; game.S.raid = game.S.t+Game.DAY*randf_range(3.0,5.0); Net.all("raid",["end",on.took,on.broke]); on = {}
# ---------- что делает разбойник ----------
func think(m, d: float) -> bool: # true: сам решил, обычный бой не нужен
	if m.st == "wind" or m.st == "charge": return false
	var n: Array = m._near(); var P = game.players.get(n[0]); var dist: float = n[1]
	if m.job == "run":
		var u: Vector3 = m.position-on.get("c",m.home); u.y = 0; m._move((u.normalized() if u.length() > .1 else Vector3.RIGHT),m.def.run*(1.0 if m.loot.is_empty() else .84),d); m.st = "run"
		if on.is_empty() or u.length() > 58: game.gone(m)
		return true
	if on.is_empty(): m.job = ""; return false
	if m.def.ai == "range":
		m.enr = 5.0 if dist < 26 else 0.0; if dist < 22: return false
	elif P and dist < (9.0 if m.job != "loot" else 3.4) or m.enr > 8 and dist < 16 and m.job != "loot": m.aware = 1.0; m.enr = maxf(m.enr,3.0); return false
	var tg := _target(m); if tg == 0: m.job = "run" if m.job == "loot" and m.loot.size() else "guard"
	var to: Vector3 = on.c if tg == 0 or not game.S.builds.has(tg) else Vector3(game.S.builds[tg].x,0,game.S.builds[tg].z); var v: Vector3 = to-m.position; v.y = 0; m.st = "march"
	if v.length() > (1.9 if tg else 7.0): _go(m,v.normalized(),d); return true
	m.yaw = lerp_angle(m.yaw,atan2(v.x,v.z),minf(1,d*8)); if tg == 0: m.st = "idle"; return true
	m.set_meta("wk",m.get_meta("wk",0.0)+d)
	if m.job == "loot":
		if m.get_meta("wk") > 1.0 and fmod(m.get_meta("wk"),1.3) < d: m.do_anim("attack1",.8); Net.all("manim",[m.id,"attack1",.8]); Net.all("snd",["chest",to.x,to.z,-2,40])
		if m.get_meta("wk") > 5.0: m.set_meta("wk",0.0); _steal(m,tg); m.job = "run"
	elif m.get_meta("wk") > 1.5:
		m.set_meta("wk",0.0); m.do_anim("attack1",.8); Net.all("manim",[m.id,"attack1",.8]); var h0: int = game.S.builds.size(); game.hit_build(to,m.def.dmg*2.2,.4); if game.S.builds.size() < h0: on.broke += 1
	return true
func _go(m, u: Vector3, d: float) -> void: # идёт к цели; упёрся в стену: рубит её или обходит
	var o: Vector3 = m.position; m._move(u.rotated(Vector3.UP,m.get_meta("sd",0.0)),m.def.run*.72,d); var w: float = m.get_meta("wl",0.0)
	if m.position.distance_to(o) < m.def.run*.72*d*.35: w += d
	else: w = maxf(0,w-d*.5)
	m.set_meta("sd",move_toward(m.get_meta("sd",0.0),0.0,d*.4))
	if w > .7:
		w = 0.0; var b: int = game.build_near(m.position+u*1.1,1.5)
		if b > 0 and not DB.B[game.S.builds[b].t].has("box"):
			m.do_anim("attack1",.8); Net.all("manim",[m.id,"attack1",.8]); m.st = "wind"; m.stt = .75; var h0: int = game.S.builds.size(); game.hit_build(Vector3(game.S.builds[b].x,0,game.S.builds[b].z),m.def.dmg*2.6,.3); if game.S.builds.size() < h0: on.broke += 1
		else: m.set_meta("sd",randf_range(.8,1.5)*(1 if randf() < .5 else -1))
	m.set_meta("wl",w)
const SOFT := ["b_torch","b_banner","b_chair","b_table","b_garden","b_workbench","b_window","b_half","b_alarm","b_rug"]
func _target(m) -> int:
	var t: int = m.get_meta("tg",0); if game.S.builds.has(t) and not (m.job == "break" and on.broke >= 4): return t
	var b := 0; var bd := 1e9
	if m.job == "loot": for id in on.q[2]: if game.S.builds.has(id): var q: Dictionary = game.S.builds[id]; var l := Vector2(q.x-m.position.x,q.z-m.position.z).length(); if l < bd and game.S.boxes.get(str(id),[]).any(func(s): return s != null): bd = l; b = id
	if m.job == "break" and on.broke < 4: for id in game._bnear(on.c,22): var q: Dictionary = game.S.builds[id]; var l: float = Vector2(q.x-m.position.x,q.z-m.position.z).length()+float((id*7+m.id*13)%9); if q.t in SOFT and l < bd: bd = l; b = id
	if b == 0 and m.job == "break" and on.broke < 4: # мелочи нет, ломает то, что под рукой
		for id in game._bnear(on.c,22): var q2: Dictionary = game.S.builds[id]; var l2: float = Vector2(q2.x-m.position.x,q2.z-m.position.z).length(); if not DB.B[q2.t].has("box") and not q2.t in ["b_bed","b_waystone"] and l2 < bd: bd = l2; b = id
	m.set_meta("tg",b); return b
func _steal(m, id: int) -> void: # уносит примерно десятую часть, только припасы: оружие и броню не трогает
	var b: Array = game.S.boxes.get(str(id),[]); var k := 0
	for i in b.size():
		var s = b[i]; if s == null or not DB.I[s.id].t in MATS or s.id.begins_with("i_tok"): continue
		var n := int(floorf(s.n*randf_range(.07,.13)+randf())); if n <= 0 or k > 45: continue
		s.n -= n; k += n; m.loot.append([s.id,n]); if s.n <= 0: b[i] = null
	on.took += k; Net.all("box",[str(id),b]); if k > 0: Net.all("raid",["took",m.position.x,m.position.z])
func on_kill(m) -> void: # украденное возвращается
	for q in m.loot: game._drop(q[0],q[1],m.position)
	if m.def.ai == "bird" or m.has_meta("amb"): game.life.killed(m)
	if m.zone >= 0 and m.hum_ and game.zones[m.zone].ids.size() <= 1: # лагерь зачищен: надолго тихо
		game.zones[m.zone].next = game.S.t+Game.DAY*9; game.S.raid = maxf(game.S.raid,game.S.t+Game.DAY*6); Net.all("raid",["camp",0,0])
func on_raid(a: Array) -> void: # у всех на экране
	match a[0]:
		"horn": Snd.play("horn",Vector3(a[1],game.gy(a[1],a[2]),a[2]),4,0,160); game.ui.toast("Рог за деревьями. Кто-то идёт к лагерю.","quest"); game.pings.append([a[1],a[2],"Рог",Color("ff8a5a"),40.0])
		"run": game.ui.toast("Разбойники отступают!","quest"); Snd.play("horn",Vector3(a[1],0,a[2]),-6,0,120)
		"took": game.ui.toast("Вор у сундука! Догони его, и добро вернётся."); game.pings.append([a[1],a[2],"Вор",Color("ff6a4a"),14.0])
		"end": Snd.sting("st_win"); game.ui.banner("ЛАГЕРЬ ВЫСТОЯЛ",("Ничего не унесли. " if a[1] == 0 else "Набрали чужого: %d шт. " % a[1])+("" if a[2] == 0 else "Сломано построек: %d" % a[2]))
		"camp": game.ui.toast("Лагерь разбойников пуст. Какое-то время они сюда не сунутся.","quest")
# ---------- ловушки ----------
var trt := 0.0
func _traps(d: float) -> void:
	trt += d; var al := []
	for id in game.S.builds.keys():
		if not game.S.builds.has(id): continue
		var b: Dictionary = game.S.builds[id]; var D: Dictionary = DB.B[b.t]
		if D.has("snare"): _snare(id,b); continue
		if not (D.has("trap") or D.has("pit") or D.has("spike") or D.has("alarm")): continue
		var p := Vector3(b.x,b.y,b.z)
		for k in game.mobs.keys():
			var m = game.mobs.get(k); if m == null or m.dead or m.def.ai in ["flee","bird"] or m.def.has("fly"): continue
			var l := Vector2(m.position.x-b.x,m.position.z-b.z).length()
			if D.has("alarm"):
				if l < D.alarm and game.S.t > b.get("al",0.0) and (m.st in ["march","chase"] or m.job != ""): b["al"] = game.S.t+45.0; al.append([p,m.position])
			elif D.has("trap"):
				if not b.get("sp",false) and l < .75+m.def.r*.5: Net.all("bset",[id,"sp",true]); game.on_host("mhit",[k,65.0,0,0,true,0,"trap"],0); if not m.def.has("boss"): m.held_t = 4.5; m.aware = .7
			elif l < (1.15 if D.has("pit") else .95)+m.def.r*.6 and game.S.t > m.get_meta("spk",0.0):
				m.set_meta("spk",game.S.t+.9); game.on_host("mhit",[k,(26.0 if D.has("pit") else 15.0),0,0,false,0,"trap"],0); b.hp -= 13; Net.all("snd",["hit_flesh",b.x,b.z,-6,30]); if b.hp <= 0: Net.all("unbuild",[id]); break
	for q in al: Net.all("snd",["rattle",q[0].x,q[0].z,3,70]); Net.all("ping",[q[1].x,q[1].z,"Сигналка",Color("ffd27a")]); Net.all("toast",["Костяшки гремят: кто-то чужой рядом с лагерем."])
func _snare(id: int, b: Dictionary) -> void: # раз в несколько часов решается, попался ли кто
	if b.get("got","") != "": return
	if not b.has("nx"): b["nx"] = game.S.t+Game.DAY*randf_range(.28,.6); return
	if game.S.t < b.nx: return
	b["nx"] = game.S.t+Game.DAY*randf_range(.28,.6); var bio: int = game.world.biome(b.x,b.z); if not bio in [1,2,5] or game.world.grass_at(b.x,b.z) < .12 and bio != 5: return
	for k in game.players: if Vector2(game.players[k].position.x-b.x,game.players[k].position.z-b.z).length() < 9: return
	var c := .34+(.33 if b.get("bait",0) > 0 else 0.0); var fires := false; for q in game._bnear(Vector3(b.x,0,b.z),16): if game.S.builds[q].t != "b_snare": fires = true
	if fires: c *= .3
	if randf() < c: Net.all("bset",[id,"got","hare" if randf() < .72 else ("b_ptar" if bio == 5 else "b_part")]); b["bait"] = 0
func label(id: int, b: Dictionary) -> String:
	match b.t:
		"b_snare": return ("Забрать добычу: "+("кролик" if b.got == "hare" else "птица")) if b.get("got","") != "" else ("Положить приманку (2 ягоды)" if b.get("bait",0) == 0 else "Силок ждёт. С приманкой")
		"b_trap": return "Взвести капкан" if b.get("sp",false) else ""
	return ""
func use(id: int, b: Dictionary) -> bool:
	var me: Player = game.me
	if b.t == "b_snare":
		if b.get("got","") != "": me._act("gather",.7); Net.ask("snare",[id]); me.xp("gather",3); return true
		if b.get("bait",0) > 0: return true
		if game.can_pay({"i_berry":2}): game.pay({"i_berry":2}); me._act("gather",.6); Net.all("bset",[id,"bait",1]) if Net.is_host() else Net.ask("bset",[id,"bait",1])
		else: game.ui.toast("Для приманки нужно 2 ягоды.")
		return true
	if b.t == "b_trap" and b.get("sp",false): me._act("build",.9); Net.ask("bset",[id,"sp",false]); return true
	return false
func on_set(id: int, k: String, v) -> void:
	var b: Dictionary = game.S.builds[id]; var n: Node3D = game.bnodes.get(id); if n == null: return
	on_node(id,n); var p := Vector3(b.x,b.y,b.z)
	if k == "sp": Snd.play("snap" if v else "repair",p,4 if v else -2,.05,50); if v: game.fx.burst(p+Vector3(0,.3,0),Color("c9ced1"),10,.05,3.4)
func on_node(id: int, n: Node3D) -> void: # вид ловушки по её состоянию
	var b: Dictionary = game.S.builds[id]
	if b.t == "b_trap": n.mesh = Lib.mesh("b_trap" if not b.get("sp",false) else "b_trap2")
	if b.t == "b_snare":
		var o = n.get_node_or_null("got"); if o: o.name = "x"; o.queue_free()
		if b.get("got","") != "": var a := Lib.actor("hare" if b.got == "hare" else b.got); a.name = "got"; var ap: AnimationPlayer = a.get_meta("ap"); Lib.wings(a,false); ap.play("death"); ap.seek(ap.current_animation_length-.01,true); ap.pause(); a.position = Vector3(.1,.02,.15); n.add_child(a)
# ---------- старые постройки: разобрать ----------
func pull(p: Vector3) -> void: # молотом, аккуратно
	var i := _near_st(p,2.2); if i < 0: game.ui.toast("Здесь нечего разбирать."); return
	var me: Player = game.me; me._act("build",.6); me.lock = .5; _hit(i,46.0,true)
func _near_st(p: Vector3, r: float) -> int:
	var w = game.world; var b := -1; var bd := r; var c0 := Vector2i(floori(p.x/64),floori(p.z/64))
	for x in range(-1,2): for y in range(-1,2): for i in w.chunk_stat.get(c0+Vector2i(x,y),[]):
		var s: Array = w.statics[i]; if not DB.DISM.has(s[0]) or game.S.gone.has(i) or not s[4] in ["","chest"]: continue
		var l := 1e9; for q in w.COL.get(s[0],[[0,0,.3]]): var v := Vector2(q[0],q[1]).rotated(-s[3])*float(s[6]); l = minf(l,Vector2(s[1]+v.x-p.x,s[2]+v.y-p.z).length()-q[2])
		if l < bd: bd = l; b = i
	return b
func hit_static(p: Vector3, f: Vector3, w: Dictionary, dmg: float) -> void: # топором или киркой
	if w.get("axe",0)+w.get("pick",0) <= 0: return
	var i := _near_st(p+f*1.1,.9); if i < 0: return
	var D: Array = DB.DISM[game.world.statics[i][0]]; var q: Vector3 = p+f*1.3+Vector3(0,1,0)
	if w.get(D[0],0) <= 0: Snd.play("hit_metal" if D[0] == "pick" else "chop",q,-6); game.ui.toast("Это берёт %s." % ("топор" if D[0] == "axe" else "кирка")); return
	game.me.hurt_item(game.me.act.s,1); game.me.xp("gather",.5); _hit(i,dmg,false)
func _hit(i: int, dmg: float, ham: bool) -> void:
	var s: Array = game.world.statics[i]; var D: Array = DB.DISM[s[0]]; var p := Vector3(s[1],game.world.h(s[1],s[2])+1,s[2]); var wood: bool = D[0] == "axe"
	Snd.play("chop" if wood else "mine",p); game.fx.burst(p,Color("b8925e") if wood else Color("9a9c98"),12,.1,3.4); game.cam_shake(p,.08); Net.ask("noise",[p.x,p.z,15.0])
	var n = game.world.hide_st.get(i); if n and is_instance_valid(n): var tw := create_tween(); tw.tween_property(n,"rotation:z",.035,.05); tw.tween_property(n,"rotation:z",-.02,.07); tw.tween_property(n,"rotation:z",0.0,.08)
	sthp[i] = sthp.get(i,float(D[1]))-dmg; if sthp[i] <= 0: Net.ask("dism",[i,ham])
func host_dism(i: int, ham: bool) -> void:
	if game.S.gone.has(i): return
	var s: Array = game.world.statics[i]; var D: Array = DB.DISM[s[0]]; var p := Vector3(s[1],0,s[2])
	if s[4] == "chest":
		game.on_host("box_open",["s%d" % i,s[5]],1) if not game.S.boxes.has("s%d" % i) else null
		for q in game.S.boxes.get("s%d" % i,[]): if q: game._drop(q.id,q.n,p,DB.enc(q))
		game.S.boxes.erase("s%d" % i)
	for k in D[2]: var n := int(floorf(D[2][k]*(.5 if ham else .27)+randf())); if n > 0: game._drop(k,n,p)
	Net.all("gone+",[i])
func on_gone(i: int) -> void:
	game.S.gone[i] = 1; var s: Array = game.world.statics[i]; var p := Vector3(s[1],game.world.h(s[1],s[2])+.6,s[2]); game.world.refresh_static(i); var wood: bool = DB.DISM[s[0]][0] == "axe"
	Snd.play("break_wood" if wood else "break_stone",p,2,.06,60); game.fx.burst(p,Color("8a6a48") if wood else Color("6d7478"),34,.16,5.0,.9); game.fx.smoke(p,Color(.55,.5,.42),1.8,14); game.cam_shake(p,.25)

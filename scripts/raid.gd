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
const WARN := 180.0 # за сколько секунд слышен рог
const PLANS := {"front":"Идут толпой с одной стороны.","pincer":"Они разделились: ждите с нескольких сторон.","siege":"С ними много лучников: сначала обстрел, потом приступ.","decoy":"Часть отвлечёт у стены, воры полезут сзади."}
func _spot(c: Vector3, a: float, r0: float, r1: float) -> Vector3: # откуда подойти: сухо, не круто, есть дорога к лагерю
	for i in 40: var b := a+(i+1)/2*(.10 if i%2 else -.10); var p := c+Vector3(cos(b),0,sin(b))*randf_range(r0,r1); if game.gy(p.x,p.z) > .3 and game.world.slope(p.x,p.z) < (.9 if i < 24 else 1.4) and _way(p,c): return p
	return Vector3.INF
func radius(c: Vector3) -> float: # докуда тянется двор
	var r := 8.0; for id in game._bnear(c,44): var b: Dictionary = game.S.builds[id]; r = maxf(r,Vector2(b.x-c.x,b.z-c.z).length())
	return r
func power(q: Array) -> int: # сколько их придёт: чем дальше по истории и чем богаче двор, тем больше
	var st: int = game.S.stage; return clampi(roundi(2.6+.38*maxi(0,st-4)+.9*(game.players.size()-1)+minf(3.0,q[1]/38.0)+minf(1.5,game.S.rn*.22)-(1.0 if game.diff == 0 else 0.0)+(1.0 if game.diff > 1 else 0.0)),2,14)
func start(q: Array, warn := WARN) -> void: # рог, три минуты на подготовку, потом идут
	var c: Vector3 = q[0]; var R := radius(c); var a := randf()*TAU; var best := _spot(c,a,R+30,R+38)
	if best == Vector3.INF: for i in 6: best = _spot(c,a+i*1.05,R+16,R+34); if best != Vector3.INF: break
	if best == Vector3.INF: game.S.raid = game.S.t+Game.DAY*.12; return
	var n := power(q); var P: Array = ["front"]; if n >= 4: P.append_array(["pincer","pincer","decoy"]); if n >= 5 and game.S.stage >= 6: P.append_array(["siege","siege"])
	var pl: String = P[randi()%P.size()]; if pl == game.S.get("rplan","") and P.size() > 1: pl = P[randi()%P.size()]
	game.S["rplan"] = pl; on = {"t":0.0,"c":c,"o":best,"n":n,"ids":[],"st":0,"broke":0,"took":0,"q":q,"R":R,"plan":pl,"warn":warn,"grp":[],"go":false,"m1":false}; Net.all("raid",["horn",best.x,best.z,warn,side(best-c)])
static func side(v: Vector3) -> String: return ["востока","юго-востока","юга","юго-запада","запада","северо-запада","севера","северо-востока"][posmod(roundi(atan2(v.z,v.x)/(PI/4)),8)]
func _muster() -> void: # отряд делится на группы по плану; у каждой своё место сбора перед приступом
	var c: Vector3 = on.c; var R: float = on.R; var a0 := atan2(on.o.z-c.z,on.o.x-c.x); var n: int = on.n; var T := []
	for i in n: T.append("bandit_l" if i == 0 and n > 3 else ("bandit_b" if i%(2 if on.plan == "siege" else 3) == (1 if on.plan == "siege" else 2) else "bandit"))
	if n >= 9: T[1] = "bandit_l"
	var G := [] # [угол, роли]
	match on.plan:
		"pincer":
			var k := 3 if n >= 8 else 2; for g in k: G.append([a0+g*TAU/k+randf_range(-.25,.25),[]])
			for i in n: G[i%k][1].append([T[i],"guard" if T[i] == "bandit_l" else ("archer" if T[i] == "bandit_b" else ("loot" if i%4 == 1 else "break"))])
		"decoy":
			G = [[a0,[]],[a0+PI+randf_range(-.4,.4),[]]]; for i in n: var th: bool = T[i] == "bandit" and G[1][1].size() < maxi(1,n/3); G[1 if th else 0][1].append([T[i],"loot" if th else ("archer" if T[i] == "bandit_b" else ("guard" if T[i] == "bandit_l" else "break"))])
		_:
			G = [[a0,[]]]; for i in n: G[0][1].append([T[i],"guard" if T[i] == "bandit_l" else ("archer" if T[i] == "bandit_b" else ("loot" if i%4 == 3 else "break"))])
	for g in G:
		if g[1].is_empty(): continue
		var o := _spot(c,g[0],R+28,R+38); if o == Vector3.INF: o = on.o
		var u := (c-o).normalized(); var s_ := Vector3(u.z,0,-u.x); var rl: Vector3 = c-u*(R+(15.0 if on.plan == "siege" else 11.0)); var ids := []; var k := 0
		for q in g[1]:
			var m = game.spawn(q[0],game.world.push(o+s_*(k-g[1].size()/2.0)*1.7-u*randf()*2.5,.5)); m.mhp *= 1.0+.09*maxi(0,game.S.stage-5); m.hp = m.mhp; m.job = "rally"; m.home = c; m.aware = 0.0; m.yaw = atan2(u.x,u.z); m.set_meta("raid",1); m.set_meta("role",q[1]); m.set_meta("slot",rl+s_*(k-(g[1].size()-1)/2.0)*1.9-u*(2.2 if q[1] == "archer" else 0.0)); on.ids.append(m.id); ids.append(m.id); k += 1
		on.grp.append({"ids":ids,"late":on.plan == "decoy" and on.grp.size() == 1,"go":false})
	Net.all("raid",["come",on.o.x,on.o.z,PLANS[on.plan]])
func _way(a: Vector3, b: Vector3) -> bool:
	for i in 12: var p := a.lerp(b,i/12.0); if game.world.h(p.x,p.z) < -.8: return false
	return true
func _run(d: float) -> void:
	on.t += d
	if on.st == 0:
		if not on.m1 and on.t > on.warn-60 and on.warn > 70: on.m1 = true; Net.all("raid",["horn2",on.o.x,on.o.z,on.warn-on.t,side(on.o-on.c)])
		if on.t < on.warn: return
		on.st = 1; on.t = 0.0; _muster(); return
	if on.st == 1: # каждая группа ждёт своих, потом все идут разом
		var rdy := 0
		for g in on.grp:
			var here := 0; var live := 0
			for id in g.ids: if game.mobs.has(id) and not game.mobs[id].dead: live += 1; var m = game.mobs[id]; if m.job != "rally" or m.position.distance_to(m.get_meta("slot")) < 5.0: here += 1
			if live == 0 or here >= ceili(live*.7): rdy += 1
		var hold: float = 34.0 if on.plan == "siege" else 0.0
		if not on.go and (rdy == on.grp.size() or on.t > 32.0): on.go = true; on["gt"] = on.t; Net.all("raid",["go",on.o.x,on.o.z,on.plan])
		if on.go:
			for g in on.grp:
				if g.go or on.t-on.gt < hold+(9.0 if g.late else 0.0): continue
				g.go = true; for id in g.ids: if game.mobs.has(id): var m = game.mobs[id]; if m.job == "rally": m.job = m.get_meta("role")
	var al := 0; var lead := false
	for id in on.ids:
		if game.mobs.has(id) and not game.mobs[id].dead:
			al += 1; if game.mobs[id].type == "bandit_l": lead = true
	if on.st == 1 and (al <= on.n*.34 or on.n > 3 and not lead and al <= on.n*.6 or on.t > 210): # хватит с них
		on.st = 2; on.t = 0.0
		for id in on.ids: if game.mobs.has(id): game.mobs[id].job = "run"
		if al > 0: Net.all("raid",["run",on.c.x,on.c.z])
	if al == 0 or on.st == 2 and on.t > 45:
		for id in on.ids: if game.mobs.has(id): game.gone(game.mobs[id])
		game.S.rn += 1; game.S.raid = game.S.t+Game.DAY*randf_range(2.1,3.3)*game.df("raid"); _reward(); Net.all("raid",["end",on.took,on.broke,on.n]); on = {}
func _reward() -> void: # отбился: на поле остаётся их обоз. Чем крепче устоял лагерь, тем он богаче
	var st: int = game.S.stage; var k: float = on.n*(1.0 if on.broke == 0 else (.75 if on.broke < 4 else .5))*(1.15 if on.took == 0 else .8); var u: Vector3 = (on.o-on.c).normalized(); var p: Vector3 = game.world.push(on.c+u*(on.R+6.0),.6)
	var L := [["i_copper",.5],["i_tin",.35],["i_hide",.7],["i_coal",.6]] if st < 7 else ([["i_bronze",.5],["i_iron",.35],["i_hide",.6],["i_coal",.8]] if st < 9 else ([["i_iron",.7],["i_chain",.25],["i_core",.7],["m_heal",.25]] if st < 12 else [["i_iron",.8],["i_star",.35],["i_crystal",.35],["m_heal",.3]]))
	L.append(["i_bandage",.4]); L.append(["w_arrow_iron" if st >= 9 else "w_arrow_bronze",2.2])
	for q in L: var n := int(floorf(q[1]*k+randf())); if n > 0 and DB.I.has(q[0]): game._drop(q[0],n,p+Vector3(randf_range(-1.2,1.2),0,randf_range(-1.2,1.2)))
	Net.all("raid",["prize",p.x,p.z])
# ---------- что делает разбойник ----------
func think(m, d: float) -> bool: # true: сам решил, обычный бой не нужен
	if m.st == "wind" or m.st == "charge": return false
	var n: Array = m._near(); var P = game.players.get(n[0]); var dist: float = n[1]
	if m.job == "run":
		var u: Vector3 = m.position-on.get("c",m.home); u.y = 0; m._move((u.normalized() if u.length() > .1 else Vector3.RIGHT),m.def.run*(1.0 if m.loot.is_empty() else .84),d); m.st = "run"
		if on.is_empty() or u.length() > 58: game.gone(m)
		return true
	if on.is_empty(): m.job = ""; return false
	if m.job == "rally": # идёт к своей группе и ждёт знака; тронут раньше — дерётся
		if P and dist < 7.5 or m.hp < m.mhp*.8: m.job = m.get_meta("role"); m.aware = 1.0; m.enr = 8.0; return false
		var q: Vector3 = m.get_meta("slot")-m.position; q.y = 0; m.st = "march"
		if q.length() > 1.4: _go(m,q.normalized(),d); return true
		if m.def.ai == "range" and on.go: return _volley(m,P,dist,d)
		var v0: Vector3 = on.c-m.position; m.yaw = lerp_angle(m.yaw,atan2(v0.x,v0.z),minf(1,d*6)); m.st = "idle"; m.vel = Vector3.ZERO; return true
	if m.def.ai == "range":
		if dist < 17: m.enr = 5.0; return false
		if m.job == "archer" or m.job == "guard": return _volley(m,P,dist,d)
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
func _volley(m, P, dist: float, d: float) -> bool: # лучник держится за спинами и навешивает стрелы во двор
	var at: Vector3 = P.position if P and dist < 40 else on.c; var v: Vector3 = at-m.position; v.y = 0; var l: float = v.length()
	if m.cd <= 0 and l < 41.0 and l > 5.0: m.cd = randf_range(2.4,3.8); m.yaw = atan2(v.x,v.z); m.lob(at+Vector3(randf_range(-1.6,1.6),0,randf_range(-1.6,1.6))); return true
	if l > (40.0 if m.job == "rally" else 27.0): _go(m,v.normalized(),d); m.st = "march"; return true
	if l < 11.0: m._move(-v.normalized(),m.def.run*.7,d); return true
	m.yaw = lerp_angle(m.yaw,atan2(v.x,v.z),minf(1,d*7)); m.st = "idle"; return true
const SPIKY := ["spike","pit"]
func _danger(p: Vector3) -> int: # рогатки и волчья яма на пути: на них никто не прыгает
	for id in game._bnear(p,1.7): var D: Dictionary = DB.B[game.S.builds[id].t]; if D.has("spike"): return id
	return 0
func _go(m, u: Vector3, d: float) -> void: # идёт к цели; упёрся в стену: рубит её или обходит
	if _danger(m.position+u*1.9) > 0: # обходят колья, а если обойти негде, рубят
		var ok := 0.0
		for a in [.6,-.6,1.1,-1.1,1.6,-1.6]: var w2: float = a*(1 if m.id%2 else -1); if _danger(m.position+u.rotated(Vector3.UP,w2)*2.1) == 0 and not game.wall_at(m.position+u.rotated(Vector3.UP,w2)*1.4+Vector3(0,.8,0)): ok = w2; break
		if ok != 0.0: m.set_meta("sd",ok)
		else:
			var sp := _danger(m.position+u*1.9); m.set_meta("wl",m.get_meta("wl",0.0)+d); if m.get_meta("wl") > .8: m.set_meta("wl",0.0); m.do_anim("attack1",.8); Net.all("manim",[m.id,"attack1",.8]); m.st = "wind"; m.stt = .75; game.hit_build(Vector3(game.S.builds[sp].x,0,game.S.builds[sp].z),m.def.dmg*3.0,.5)
			return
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
const SOFT := ["b_fence","b_hedge","b_gate2","b_hutch","b_coop","b_sty","b_scarecrow","b_haystack","b_flowerbed","b_torch","b_banner","b_chair","b_table","b_garden","b_workbench","b_window","b_half","b_alarm","b_rug"]
func _target(m) -> int:
	var t: int = m.get_meta("tg",0); if game.S.builds.has(t) and not (m.job == "break" and on.broke >= 4): return t
	var b := 0; var bd := 1e9
	if m.job == "loot": for id in on.q[2]: if game.S.builds.has(id): var q: Dictionary = game.S.builds[id]; var l := Vector2(q.x-m.position.x,q.z-m.position.z).length(); if l < bd and game.S.boxes.get(str(id),[]).any(func(s): return s != null): bd = l; b = id
	if m.job == "break" and on.broke < 4: for id in game._bnear(on.c,22): var q: Dictionary = game.S.builds[id]; var l: float = Vector2(q.x-m.position.x,q.z-m.position.z).length()+float((id*7+m.id*13)%9); if q.t in SOFT and l < bd: bd = l; b = id
	if b == 0 and m.job == "break" and on.broke < 4: # мелочи нет, ломает то, что под рукой
		for id in game._bnear(on.c,22): var q2: Dictionary = game.S.builds[id]; var l2: float = Vector2(q2.x-m.position.x,q2.z-m.position.z).length(); if not DB.B[q2.t].has("box") and not q2.t in ["b_bed","b_bed2","b_waystone"] and l2 < bd: bd = l2; b = id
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
		"horn": Snd.play("horn",Vector3(a[1],game.gy(a[1],a[2]),a[2]),0,0,200); game.ui.raid_cd(float(a[3]),a[4]); game.ui.toast("Далёкий рог с %s. Разбойники собираются. До нападения около трёх минут." % a[4] if a[3] > 100 else "Рог с %s! Сейчас нападут." % a[4],"quest"); game.pings.append([a[1],a[2],"Рог",Color("ff8a5a"),40.0])
		"horn2": Snd.play("horn",Vector3(a[1],game.gy(a[1],a[2]),a[2]),3,0,200); game.ui.raid_cd(float(a[3]),a[4]); game.ui.toast("Рог ближе. Меньше минуты до нападения с %s." % a[4],"quest"); game.pings.append([a[1],a[2],"Рог",Color("ff8a5a"),30.0])
		"come": game.ui.raid_cd(0.0,""); game.ui.banner("НАБЕГ",a[3]); Snd.sting("st_boss")
		"go": Snd.play("horn",Vector3(a[1],game.gy(a[1],a[2]),a[2]),5,0,200); game.ui.toast("Лучники начинают обстрел! Укройся или бей первым." if a[3] == "siege" else "Пошли на приступ!","quest")
		"prize": game.pings.append([a[1],a[2],"Обоз разбойников",Color("ffd86a"),90.0])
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
				if not b.get("sp",false) and l < .75+m.def.r*.5: Net.all("bset",[id,"sp",true]); game.on_host("mhit",[k,65.0 if m.type != "boar" else minf(12.0,m.hp*.4),0,0,true,0,"trap"],0); if not m.def.has("boss"): m.held_t = 4.5 if m.type != "boar" else 60.0; m.aware = .7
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
		if b.get("got","") != "": var a := Lib.actor("hare" if b.got == "hare" else b.got); a.name = "got"; var ap: AnimationPlayer = a.get_meta("ap"); Lib.wings(a,false); ap.play("idle"); a.position = Vector3(.1,.02,.15); n.add_child(a)
# ---------- старые постройки: разобрать ----------
func pull(p: Vector3) -> void: # молотом, аккуратно
	var i := _near_st(p,2.2); if i < 0: game.ui.toast("Здесь нечего разбирать."); return
	var me: Player = game.me; me._act("build",.6); me.lock = .5; _hit(i,46.0,true)
func _near_st(p: Vector3, r: float) -> int:
	var w = game.world; var b := -1; var bd := r; var c0 := Vector2i(floori(p.x/World.CH),floori(p.z/World.CH))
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

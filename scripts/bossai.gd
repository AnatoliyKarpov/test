class_name BossAI
# Поведение хранителей. У каждого свой набор приёмов по фазам, ни один приём не повторяется у другого.
# Приём: [имя, вес, ближе чем, дальше чем, своя передышка]
const L := {
"boss1":[[["gore",4,0,5.5,3],["stomp",3,0,8,6],["blast",3,3,16,9],["rump",3,0,5,7]],
	[["gore",3,0,5.5,3],["stomp",2,0,8,7],["leap",4,4,30,11],["swarm",3,3,26,15],["note",3,0,18,20],["blast",2,4,16,10],["rump",2,0,5,8]]],
"boss2":[[["claw",4,0,6,3],["fan",4,3,16,8],["gust",2,0,12,12],["swoop",4,6,40,10]],
	[["claw",3,0,6,3],["fan",3,3,16,9],["swoop",3,6,40,9],["dark",3,0,40,34],["snatch",3,3,26,16],["pellet",3,4,24,12],["gust",1,0,12,14]]],
"boss3":[[["fists",4,0,7,4],["hook",4,5,15,9],["swing",3,0,8,9],["drown",1,0,30,30]],
	[["fists",3,0,7,4],["hook",3,5,15,10],["swing",3,0,8,9],["tide",4,0,28,14],["whirl",2,0,20,18],["dive",3,3,30,15],["drown",1,0,30,34]]],
"boss4":[[["stab",4,0,9,4],["lase",3,0,18,9],["grid",3,2,22,10]],
	[["stab",3,0,9,4],["lase",2,0,18,10],["grid",3,2,22,10],["links",3,0,24,24],["spokes",3,0,14,18],["orbit",3,3,24,13],["shards",1,0,30,30]]],
"boss5":[[["cleave",4,0,7.5,3],["rows",4,3,18,8],["boulder",4,7,26,9]],
	[["cleave",3,0,7.5,3],["rows",3,3,18,8],["boulder",4,6,26,10],["breath",4,0,17,14]],
	[["cleave",3,0,7.5,3],["rows",2,3,18,9],["boulder",3,6,26,12],["breath",3,0,17,15],["slide",4,0,30,16],["prison",3,3,24,17],["pack",1,0,30,40]]],
"boss6":[[["slams",4,0,12,4],["still",3,0,40,18],["steps",3,0,40,20]],
	[["slams",3,0,12,4],["spiral",4,0,24,12],["scream",4,0,18,16],["still",2,0,40,22]],
	[["slams",2,0,12,5],["rise",4,0,40,22],["cage",3,0,30,15],["halves",4,0,26,14],["spiral",2,0,24,15],["scream",2,0,18,18],["echo",1,0,40,40]]],
"e_elk":[[["sweep",4,0,5,2.5],["rush",4,5,24,8],["hind",4,0,5,6],["hoof",2,0,5,7]],
	[["sweep",3,0,5,2.5],["rush",3,5,24,8],["hind",3,0,5,6],["hoof",2,0,5,7],["herd",4,0,30,15]]],
"e_tree":[[["clap",4,0,6.5,3],["roots",4,2,18,7],["pods",3,4,20,11]],
	[["clap",3,0,6.5,3],["roots",3,2,18,7],["pods",3,4,20,11],["thorn",4,2,20,14]]]}
static func X(m, k: String, a: Array) -> void: Net.all("bfx",[k,m.id]+a)
static func A(m, clip: String, dur: float) -> void: m._wind(clip,dur); m.stt = dur
static func later(m, t: float, f: Callable) -> void: m.seq.append([m.born+t,f])
static func S(m, n: String, db := 0.0, far := 70.0) -> void: Net.all("snd",[n,m.position.x,m.position.z,db,far])
static func at(m, d: float, y := 0.0) -> Vector3: return m.position+Vector3(sin(m.yaw+y),0,cos(m.yaw+y))*d
static func alive(m) -> Array: return m.game.players.values().filter(func(p): return not (p.has_meta("dead") and p.get_meta("dead")) and p.position.distance_to(m.position) < 60)
static func stop(m) -> void: m.seq.clear(); m.drive = Callable()
static func tick(m, d: float) -> void: # расписание приёма: что и когда случится
	for i in range(m.seq.size()-1,-1,-1): pass
	var i = 0
	while i < m.seq.size():
		if m.born >= m.seq[i][0]: var f: Callable = m.seq[i][1]; m.seq.remove_at(i); f.call()
		else: i += 1
	if m.drive.is_valid(): if m.drive.call(d) == true: m.drive = Callable()
static func think(m, d: float, P, u: Vector3, dist: float, face: float, ad: float) -> void:
	var def: Dictionary = m.def; var K: Array = L[m.type]; var f: float = m.hp/m.mhp; var ph = mini(K.size()-1,int((1-f)*K.size()))
	if ph > m.phase:
		m.phase = ph; stop(m); m.last = ""; m.mcd.clear(); Net.all("bphase",[m.id,ph]); S(m,def.snd,5,120); S(m,"b_boom",0,140); A(m,{"boss1":"cast","boss2":"slam","boss5":"roar","boss3":"roar","boss6":"cast","e_elk":"roar","e_tree":"roar","boss4":"cast"}[m.type],2.2); m.cd = 3.4
		X(m,"cone",[BossFx.WIND,face,0.0,3.2,9.0,.7,.5,def.dmg*.25,"",14.0]); return
	var want: float = def.reach*.75; var fast = 1.0-.08*m.phase
	if m.cd > 0 or ad > .9 and dist < 14: # между приёмами кружит, держит дистанцию, а не бодает
		var side: float = 1.0 if fmod(m.born+m.id,9.0) < 4.5 else -1.0
		if dist > want+2.5: m._move((u+u.rotated(Vector3.UP,PI/2)*side*.25).normalized(),def.run*(.8 if dist < 14 else 1.0),d)
		elif dist < want*.55: m.look_y = face; m._move(-u,def.walk*1.2,d); m.look_y = INF
		elif m.cd > .5: m.look_y = face; m._move((u.rotated(Vector3.UP,PI/2)*side+u*(.3 if dist > want else -.1)).normalized(),def.walk*1.1,d); m.look_y = INF
		else: m.yaw = lerp_angle(m.yaw,face,minf(1,d*4))
		return
	var C = []; var W = 0.0
	for a in K[m.phase]:
		if m.mcd.get(a[0],-99.0) > m.born or a[0] == m.last or dist < a[2] or dist > a[3]: continue
		if a[0] in ["rump","hind"]: # бьёт назад, только если кто-то зашёл со спины
			var bh = false; for q in alive(m): if q.position.distance_to(m.position) < a[3] and absf(angle_difference(atan2(q.position.x-m.position.x,q.position.z-m.position.z),m.yaw)) > 1.7: bh = true
			if not bh: continue
			C.append([a,a[1]*4.0]); W += a[1]*4.0; continue
		C.append([a,a[1]]); W += a[1]
	if m.nextm != "": for a in K[m.phase]: if a[0] == m.nextm: C = [[a,1.0]]; W = 1.0
	m.nextm = ""
	if C.is_empty():
		if dist > want: m._move(u,def.run*(1.0+.1*m.phase),d)
		else: m.last = ""; m.yaw = lerp_angle(m.yaw,face,minf(1,d*5))
		return
	var r = randf()*W; var pick: Array = C[-1][0]
	for c in C: r -= c[1]; if r <= 0: pick = c[0]; break
	m.last = pick[0]; m.mcd[pick[0]] = m.born+pick[4]; m.yaw = face; var dur: float = Callable(BossAI,m.type+"_"+pick[0]).call(m,P,dist,face,def.dmg,fast) if not pick[0] in ["rump","hind"] else Callable(BossAI,m.type+"_"+pick[0]).call(m,P,dist,m.yaw,def.dmg,fast)
	m.stt = dur; m.cd = dur+(def.cd*randf_range(.8,1.15)+1.1-.25*m.phase)*m.game.df("rest")
static func pid(P) -> int: return P.pid
static func loud(m) -> Object: # кто шумит громче всех
	var b = null; var bv = -1.0
	for p in alive(m): var v: float = Vector2(p.vel.x,p.vel.z).length()*(.25 if p.pstate & 32 else 1.0)+(4.0 if p.fight_t > 5.0 else 0.0)+randf()*.5; if v > bv: bv = v; b = p
	return b
# ---------------- Трубач ----------------
static func boss1_gore(m, P, _l, f, D, k) -> float: var w = .70*k; A(m,"attack1",w/.48); X(m,"strike",[0,0,m.position.x,m.position.z,f,4.8,.95,w,D,"","stone"]); later(m,w-.1,func(): S(m,"swing_h1",2,50)); return w/.48
static func boss1_stomp(m, P, _l, f, D, k) -> float:
	var T: float = 1.9*k; A(m,"slam",T)
	for q in [[.36,.55],[.71,-.55]]: var p = at(m,3.1,q[1]); X(m,"strike",[1,0,p.x,p.z,0,2.7,0,T*q[0],D*.9,"","stone"])
	if m.phase > 0: var p = at(m,3.0); later(m,T*.71,func(): X(m,"strike",[3,0,p.x,p.z,0,7.0,3.4,.7,D*.7]))
	return T
static func boss1_blast(m, P, _l, f, D, k) -> float: A(m,"cast",2.4); S(m,"horn",2,90); X(m,"cone",[5,f,0.0,.46,15.0,1.15,.75,D*.8,"",9.0,false,pid(P)]); return 2.4
static func boss1_rump(m, P, _l, f, D, k) -> float: A(m,"spin",1.3); X(m,"strike",[1,8,m.position.x,m.position.z,0,4.7,0,.66,D*.8,"","stone"]); later(m,.5,func(): S(m,"swing_h2",3,50)); return 1.3
static func boss1_leap(m, P, _l, f, D, k) -> float:
	A(m,"leap",1.1); S(m,"flies",6,80); X(m,"leap",[1.0,1.2,9.0]); var t = pid(P)
	later(m,.95,func():
		X(m,"strike",[1,2,m.position.x,m.position.z,0,4.8,0,1.52,D*1.4,"","stone",t]); m.do_anim("hover",1.4); Net.all("manim",[m.id,"hover",1.4]); var t0: float = m.born; var g: Vector3 = m.position
		m.drive = func(d): var q = m.game.players.get(t); if q and m.born-t0 < 1.08: g = g.lerp(q.position,minf(1,d*7)); m.position.x = lerpf(m.position.x,g.x,minf(1,d*6)); m.position.z = lerpf(m.position.z,g.z,minf(1,d*6)); return m.born-t0 > 1.5)
	later(m,2.44,func(): m.do_anim("land",1.2); Net.all("manim",[m.id,"land",1.2]))
	return 3.7
static func boss1_swarm(m, P, _l, f, D, k) -> float:
	A(m,"cast",2.0); var N = []; for q in alive(m): N += [pid(q),pid(q)]; later(m,.95,func(): var p = at(m,3.4); X(m,"home",[p.x,m.position.y+2.6,p.z,N,5.5,D*.35]); S(m,"horn",0,80))
	return 2.0
static func boss1_note(m, P, _l, f, D, k) -> float: # долгая нота: труба ведёт по кругу, спасают стоячие камни
	var s = 1.0 if randf() < .5 else -1.0; A(m,"note",1.2); for i in 5: later(m,1.2*(i+1),func(): m.do_anim("note",1.2); Net.all("manim",[m.id,"note",1.2]))
	S(m,"b_horn",5,120); later(m,2.4,func(): S(m,"horn",4,120)); later(m,4.4,func(): S(m,"horn",4,120)); X(m,"cone",[5,f+s*.9,-s*.72,.36,18.0,1.3,5.0,D*.55,"",5.0]); return 6.6
# ---------------- Неясыть ----------------
static func boss2_claw(m, P, _l, f, D, k) -> float: var T: float = 1.35*k; A(m,"attack1",T); X(m,"strike",[0,0,m.position.x,m.position.z,f,4.6,1.0,T*.47,D,"","stone"]); S(m,"flutter",2,50); return T
static func boss2_fan(m, P, _l, f, D, k) -> float:
	A(m,"cast",1.6); var n = 7+m.phase*4; var Y = []; for i in n: Y.append(f+(i-(n-1)/2.0)*.17); later(m,.72,func(): X(m,"feath",[Y,13.0,D*.6]))
	return 2.2
static func boss2_gust(m, P, _l, f, D, k) -> float:
	A(m,"gust",.62); for i in 3: later(m,.62*(i+1),func(): m.do_anim("gust",.62); Net.all("manim",[m.id,"gust",.62]))
	for i in 4: later(m,.62*i+.1,func(): S(m,"wing" if false else "flutter",5,60))
	X(m,"cone",[8,f,0.0,.75,15.0,.6,1.8,D*.12,"",11.0,false,pid(P)]); return 2.5
static func fly_past(m, q, D: float, dl := 0.0) -> void: # бесшумный пролёт через самого шумного
	var g: Vector3 = q.position+q.vel*Vector3(1,0,1)*.35; if q.pstate & 32: g += Vector3(randf_range(-4,4),0,randf_range(-4,4)) # крадущегося она слышит плохо
	var y = atan2(g.x-m.position.x,g.z-m.position.z)+randf_range(-.5,.5); var o = g-Vector3(sin(y),0,cos(y))*15.0; X(m,"strike",[2,2,o.x,o.z,y,30.0,1.7,1.30,D*1.15]); m.position.x = o.x-sin(y)*6; m.position.z = o.z-cos(y)*6; m.yaw = y
	later(m,.62,func():
		m.do_anim("dive",1.1); Net.all("manim",[m.id,"dive",1.1]); X(m,"swoopy",[1.15,8.0]); var t0: float = m.born; m.drive = func(d): m.position.x += sin(y)*33*d; m.position.z += cos(y)*33*d; return m.born-t0 > 1.15)
static func boss2_swoop(m, P, _l, f, D, k) -> float:
	A(m,"fly",1.0); S(m,"flutter",4,60); X(m,"soar",[.9,4.0,8.0]); var t0: float = m.born; m.drive = func(d): m.position.x += sin(f)*9*d; m.position.z += cos(f)*9*d; return m.born-t0 > .9
	later(m,1.5,func(): var q = loud(m); if q: fly_past(m,q,D)); later(m,3.4,func(): m.do_anim("fly",.9); Net.all("manim",[m.id,"fly",.9]))
	return 4.4
static func boss2_dark(m, P, _l, f, D, k) -> float: # гаснет свет, видно только глаза
	A(m,"slam",1.8); S(m,"b_hoot",5,120); X(m,"dark",[9.5]); later(m,1.7,func(): m.do_anim("fly",1.0); Net.all("manim",[m.id,"fly",1.0]); X(m,"soar",[.9,7.4,8.0]))
	for i in 3: later(m,3.0+2.2*i,func(): var q = loud(m); if q: S(m,"owl",0,90); fly_past(m,q,D*.9))
	return 10.4
static func boss2_snatch(m, P, _l, f, D, k) -> float: # схватить, поднять и уронить; товарищ сбивает ударом
	var t = pid(P); A(m,"fly",1.0); X(m,"leap",[.8,.95,7.0]); S(m,"owl",2,80); X(m,"strike",[1,2,P.position.x,P.position.z,0,2.3,0,2.0,D*.4,"","",t]); var t0: float = m.born; m.drive = func(d): var q = m.game.players.get(t); if q and m.born-t0 > .5 and m.born-t0 < 1.6: m.position = m.position.lerp(Vector3(q.position.x,m.position.y,q.position.z),minf(1,d*6)); return m.born-t0 > 2.0
	later(m,2.03,func():
		var q = m.game.players.get(t); m.do_anim("attack1",1.0); Net.all("manim",[m.id,"attack1",1.0]); if q == null or Vector2(q.position.x-m.position.x,q.position.z-m.position.z).length() > 1.7: return
		X(m,"grab",[t,2.6,D*1.2]); X(m,"soar",[.8,1.8,5.0]); m.do_anim("fly",1.0); Net.all("manim",[m.id,"fly",1.0]); m.stt = 3.4; m.cd = 5.2; later(m,1.0,func(): m.do_anim("fly",1.0); Net.all("manim",[m.id,"fly",1.0])); later(m,2.0,func(): m.do_anim("fly",1.0); Net.all("manim",[m.id,"fly",1.0])))
	return 3.0
static func boss2_pellet(m, P, _l, f, D, k) -> float: # погадки: комья костей лопаются
	A(m,"slam",1.9); S(m,"b_hoot",1,80); var h = at(m,2.0)
	for i in 3+m.game.players.size(): var q = alive(m).pick_random(); if q: var g: Vector3 = q.position+Vector3(randf_range(-4,4),0,randf_range(-4,4))*(1.0 if i else 0.0); X(m,"lob",["bones",h.x,m.position.y+3.6,h.z,g.x,g.z,.95,2.1,D*.7,0,"","burst",.7,.65+.26*i])
	return 2.4
# ---------------- Звонарь ----------------
static func boss3_fists(m, P, _l, f, D, k) -> float:
	var T: float = 1.65*k; A(m,"fists",T); var n = 3+m.phase*2
	for q in [[.32,.28],[.67,-.28]]:
		var p = at(m,3.2,q[1]); X(m,"strike",[1,4,p.x,p.z,0,2.7,0,T*q[0],D,"","stone"]); var a0: float = f+q[1]*1.4
		later(m,T*q[0],func(): for i in n: X(m,"strike",[2,4,p.x,p.z,a0+(i-(n-1)/2.0)*.5,8.5,.55,.42,D*.6]))
	return T
static func boss3_hook(m, P, l, f, D, k) -> float: A(m,"hook",1.9); X(m,"hook",[f,minf(16.0,l+3.0),D*.35,.92]); m.nextm = "swing" if randf() < .5 else "fists"; return 2.1
static func boss3_swing(m, P, _l, f, D, k) -> float: # цепи по кругу: спасение вплотную или далеко
	A(m,"swing",2.1); S(m,"bell_mid",2,90); X(m,"strike",[3,4,m.position.x,m.position.z,0,8.2,2.7,.86,D*1.1,"","stone"]); for i in 3: later(m,.6+.28*i,func(): S(m,"swing_h%d" % (i%3+1),3,60))
	if m.phase > 0: later(m,1.05,func(): X(m,"strike",[1,4,m.position.x,m.position.z,0,3.0,0,.75,D,"","stone"]))
	return 2.1
static func boss3_tide(m, P, _l, f, D, k) -> float: A(m,"tide",2.1); var g = randf_range(3.0,7.5)*(1 if randf() < .5 else -1); X(m,"wave",[m.position.x,m.position.z,f,15.0,g,3.8,8.5,30.0,D*.9,1.25]); return 2.4
static func boss3_whirl(m, P, _l, f, D, k) -> float:
	A(m,"cast",1.6); S(m,"gurgle",4,70); for i in 2+m.game.players.size()/2: var q: Vector3 = P.position+Vector3(randf_range(-6,6),0,randf_range(-6,6)); X(m,"zone",[4,q.x,q.z,4.6,7.5,D*.45,"",4.6])
	return 1.6
static func boss3_dive(m, P, _l, f, D, k) -> float: # ныряет: по воде бегут пузыри, вынырнет под тобой
	A(m,"dive",1.0); S(m,"splash",4,70); var t = pid(P); later(m,.75,func(): X(m,"hide",[2.65]))
	later(m,1.2,func(): var t0: float = m.born; m.drive = func(d): var q = m.game.players.get(t); if q and m.born-t0 < 1.75: var v: Vector3 = q.position-m.position; v.y = 0; m.position += v.normalized()*minf(v.length(),9.5*d); return m.born-t0 > 2.0)
	later(m,1.95,func(): X(m,"strike",[1,4,m.position.x,m.position.z,0,3.7,0,1.42,D*1.3,"","stone",t])); later(m,3.3,func(): m.do_anim("burst",1.2); Net.all("manim",[m.id,"burst",1.2])); return 4.5
static func adds(m, t: String, n: int, r := 7.0) -> void:
	var c = 0; for k in m.game.mobs: if m.game.mobs[k].type == t and not m.game.mobs[k].dead and m.game.mobs[k].position.distance_to(m.position) < 40: c += 1
	for i in maxi(0,mini(n,4+m.game.players.size()-c)): var a = randf()*TAU; var q = m.game.spawn(t,m.position+Vector3(cos(a),0,sin(a))*r); q.enr = 40; q.set_meta("add",m.id)
static func boss3_drown(m, P, _l, f, D, k) -> float: A(m,"roar",2.2); S(m,"b_tide",4,120); later(m,1.0,func(): adds(m,"drowned",1+m.phase+m.game.players.size()/2)); return 2.2
# ---------------- Объект 12 ----------------
static func boss4_stab(m, P, _l, f, D, k) -> float:
	var T: float = 1.45*k; A(m,"stab",T); for i in 2: later(m,maxf(.0,T*(.31+.32*i)-.62),func(): var q: Vector3 = P.position+P.vel*Vector3(1,0,1)*.32; X(m,"strike",[1,7,q.x,q.z,0,1.7,0,.62,D]))
	if m.phase > 0: later(m,T,func(): m.do_anim("stab",T*.85); Net.all("manim",[m.id,"stab",T*.85])); for i in 2: later(m,T+maxf(.0,T*.85*(.31+.32*i)-.5),func(): var q: Vector3 = P.position+P.vel*Vector3(1,0,1)*.32; X(m,"strike",[1,7,q.x,q.z,0,1.7,0,.5,D]))
	return T*(1.0 if m.phase == 0 else 1.85)
static func boss4_lase(m, P, _l, f, D, k) -> float: A(m,"lase",2.7); var s = 1.0 if randf() < .5 else -1.0; X(m,"beams",[1,f-s*1.0,s*1.35,19.0,.85,1.55,D*.9]); return 2.7
static func boss4_grid(m, P, _l, f, D, k) -> float:
	A(m,"cast",1.7); S(m,"beep",3,60); var a = randf()*PI; var n = 4+m.phase
	for w in 1+m.phase:
		later(m,1.5*w,func():
			var Q = []; var b = a+w*.6; var o: Vector3 = P.position
			for s in 2: var y = b+s*PI/2; var e = Vector3(sin(y+PI/2),0,cos(y+PI/2)); var g = Vector3(sin(y),0,cos(y)); for i in n: var c: Vector3 = o+e*((i-(n-1)/2.0)*3.6)-g*11.0; Q.append([c.x,c.z,y,22.0])
			X(m,"grid",[Q,1.25,.35,D*.8]))
	return 1.8+1.5*m.phase
static func boss4_links(m, P, _l, f, D, k) -> float: # пятиконечная звезда из молний
	A(m,"cast",1.7); var n = 5; var Q = []; var a0 = randf()*TAU; var o: Vector3 = P.position.lerp(m.position,.4); for i in n: var a = a0+i*TAU*2/n; Q.append([o.x+sin(a)*8.0,o.z+cos(a)*8.0]); later(m,.7,func(): X(m,"links",[Q,11.0,D*.6]))
	return 1.8
static func boss4_spokes(m, P, _l, f, D, k) -> float: A(m,"spinup",2.0); X(m,"beams",[3,f+.5,.62*(1 if randf() < .5 else -1),17.0,1.2,5.0,D*.8]); later(m,2.0,func(): m.do_anim("spinup",3.6); Net.all("manim",[m.id,"spinup",3.6])); return 6.3
static func boss4_orbit(m, P, _l, f, D, k) -> float: A(m,"cast",1.6); X(m,"orbit",[pid(P),7,1.5,D*.55,"shard"]); return 1.6
static func boss4_shards(m, P, _l, f, D, k) -> float: A(m,"cast",1.6); later(m,.8,func(): adds(m,"shard",2)); return 1.6
# ---------------- Привратник ----------------
static func boss5_cleave(m, P, _l, f, D, k) -> float:
	var T: float = 1.8*k; A(m,"cleave",T); X(m,"strike",[0,3,m.position.x,m.position.z,f-.35,6.6,.95,T*.32,D,"chill","ice"]); later(m,T*.33,func(): X(m,"strike",[0,3,m.position.x,m.position.z,f+.35,6.8,.95,T*.30,D,"chill","ice"])); return T
static func boss5_rows(m, P, _l, f, D, k) -> float:
	A(m,"spikes",1.9); for r in 3+2*(m.phase/2): var y: float = f+(r-(2+2*(m.phase/2))/2.0)*.42; for i in 7: var p = at(m,2.6+2.1*i,y-m.yaw); X(m,"strike",[1,3,p.x,p.z,0,1.35,0,.72+.10*i,D*.8,"chill","ice"])
	return 1.9
static func boss5_boulder(m, P, _l, f, D, k) -> float: # валун остаётся лежать: за ним можно укрыться
	A(m,"boulder",2.2); var h = at(m,1.6); later(m,.55,func(): var q: Vector3 = P.position+P.vel*Vector3(1,0,1)*.5; X(m,"lob",["bx_ice",h.x,m.position.y+5.2,h.z,q.x,q.z,.85,3.0,D*1.2,3,"chill","cover",1.15,.78])); return 2.3
static func boss5_breath(m, P, _l, f, D, k) -> float: A(m,"breath",3.4); S(m,"b_roar",1,90); var s = 1.0 if randf() < .5 else -1.0; X(m,"cone",[3,f-s*.5,s*.42,.44,18.0,1.1,1.95,D*.5,"chill",3.0]); return 3.5
static func boss5_slide(m, P, _l, f, D, k) -> float: # лавина
	A(m,"calls",2.1); S(m,"b_roar",5,120); var y = randf()*TAU; var g = Vector3(sin(y),0,cos(y)); var e = Vector3(sin(y+PI/2),0,cos(y+PI/2)); var Q = []; var sk = randi()%7
	for w in 2: for i in 7: if i != (sk+w*3)%7: var p: Vector3 = P.position-g*22+e*(i-3)*3.4; Q.append([p.x,p.z,y,1.5+w*2.0+randf()*.3])
	X(m,"roll",[Q,13.0,44.0,1.5,D*.9,"bx_snow",3,"chill"]); return 2.2
static func boss5_prison(m, P, _l, f, D, k) -> float:
	A(m,"spikes",1.9); for q in alive(m): X(m,"cage",[pid(q),3.9,D*.9,"ice_spike",3,10,4.0,"chill"])
	return 2.0
static func boss5_pack(m, P, _l, f, D, k) -> float: A(m,"roar",2.2); S(m,"howl",4,120); later(m,1.0,func(): adds(m,"wolf2",2,10.0)); return 2.2
# ---------------- Слушающий ----------------
static func boss6_slams(m, P, _l, f, D, k) -> float:
	var T: float = 1.8*k; A(m,"slams",T); X(m,"strike",[2,6,m.position.x,m.position.z,f,12.0,1.25,T*.36,D,"","tent"]); later(m,T*.36,func(): for s in [-1,1]: X(m,"strike",[2,6,m.position.x,m.position.z,m.yaw+s*.55,12.0,1.2,T*.31,D,"","tent"]))
	return T
static func boss6_still(m, P, _l, f, D, k) -> float: A(m,"listen",3.7); X(m,"still",[2.3,D*1.1]); return 3.7
static func boss6_steps(m, P, _l, f, D, k) -> float: A(m,"listen",2.0); S(m,"ring_ear",2,90); X(m,"steps",[7.5,D*.7]); return 2.0
static func boss6_spiral(m, P, _l, f, D, k) -> float: A(m,"toll",2.1); S(m,"bell_big",4,140); later(m,.9,func(): X(m,"spiral",[3+m.phase/2,.75*(1 if randf() < .5 else -1),.22,6.4,3.0,D*.5,"bx_bell"])); later(m,2.1,func(): m.do_anim("toll",2.0); Net.all("manim",[m.id,"toll",2.0])); return 4.1
static func boss6_scream(m, P, _l, f, D, k) -> float: # крик во все стороны, тихо только в одном просвете, и он ползёт
	A(m,"scream",3.8); S(m,"b_scream",5,140); X(m,"cone",[6,f+randf_range(1.0,2.2)*(1 if randf() < .5 else -1),.42*(1 if randf() < .5 else -1),.50,19.0,1.5,2.2,D*.5,"",2.0,true]); return 3.9
static func boss6_rise(m, P, _l, f, D, k) -> float:
	A(m,"listen",2.4); X(m,"dark",[8.5]); for i in 9: later(m,1.0+.75*i,func(): for q in alive(m): X(m,"strike",[1,6,q.position.x,q.position.z,0,2.1,0,1.15,D*.8,"","tent",pid(q)]))
	return 3.0
static func boss6_cage(m, P, _l, f, D, k) -> float:
	A(m,"cast",1.9); for q in alive(m): X(m,"cage",[pid(q),4.2,D,"bx_tent",6,9,4.6])
	return 1.9
static func boss6_halves(m, P, _l, f, D, k) -> float: # звон бьёт по половине мира, потом по другой
	A(m,"toll",2.0); var y = f+PI/2*(1 if randf() < .5 else -1)
	for i in 3: later(m,1.25*i,func(): X(m,"strike",[0,6,m.position.x,m.position.z,y+PI*i,26.0,PI/2,1.3,D*1.1])); later(m,1.25*i+1.2,func(): S(m,"bell_big",4,140); m.do_anim("toll",1.4); Net.all("manim",[m.id,"toll",1.4]))
	return 5.2
static func boss6_echo(m, P, _l, f, D, k) -> float: A(m,"cast",1.7); later(m,.9,func(): adds(m,"echo",2,9.0)); return 1.7
# ---------------- Старый лось ----------------
static func e_elk_sweep(m, P, _l, f, D, k) -> float: A(m,"sweep",1.2*k); X(m,"strike",[0,0,m.position.x,m.position.z,f,4.3,1.35,.50*k,D]); return 1.2*k
static func e_elk_hind(m, P, _l, f, D, k) -> float: A(m,"kick",1.0); X(m,"strike",[0,0,m.position.x,m.position.z,f+PI,4.0,.85,.46,D*1.2,"","stone"]); return 1.0
static func e_elk_hoof(m, P, _l, f, D, k) -> float: A(m,"rear",1.5); X(m,"strike",[1,0,at(m,1.6).x,at(m,1.6).z,0,3.3,0,.84,D*1.1,"","stone"]); return 1.5
static func e_elk_rush(m, P, _l, f, D, k) -> float: # несётся по дуге за тобой; заставь его врезаться в дерево
	A(m,"roar",.9); S(m,"deer",4,80); var t = pid(P)
	later(m,.85,func():
		m._play("run",1.35); Net.all("manim",[m.id,"run",.6]); X(m,"body",[2.6,1.5,D*1.25]); var t0: float = m.born
		m.drive = func(d):
			var q = m.game.players.get(t); if q == null: return true
			if m.anim != "run" or m.get_meta("al",0.0) > 0: m.set_meta("al",0.0); m._play("run",1.35)
			m.yaw += clampf(angle_difference(m.yaw,atan2(q.position.x-m.position.x,q.position.z-m.position.z)),-1.35*d,1.35*d); var np: Vector3 = m.position+Vector3(sin(m.yaw),0,cos(m.yaw))*m.def.run*1.55*d; var pp: Vector3 = m.game.world.push(np,m.def.r*.7)
			if pp.distance_to(np) > .10 and m.born-t0 > .35: Net.all("stun",[m.id,3.2]); S(m,"tree_fall",3,80); X(m,"bump",[]); m.stt = 0.0; m.cd = 3.4; return true
			m.position.x = pp.x; m.position.z = pp.z; return m.born-t0 > 2.5)
	return 3.5
static func e_elk_herd(m, P, _l, f, D, k) -> float: # призрачное стадо
	A(m,"roar",2.2); S(m,"deer",6,120); var y = randf()*TAU; var g = Vector3(sin(y),0,cos(y)); var e = Vector3(sin(y+PI/2),0,cos(y+PI/2)); var Q = []
	for i in 6: if i != 2+randi()%2: var p: Vector3 = P.position-g*18+e*((i-2.5)*3.0+randf_range(-.5,.5)); Q.append([p.x,p.z,y,1.35+randf()*.9])
	X(m,"roll",[Q,14.0,38.0,.95,D*.8,"ghost",8]); return 2.2
# ---------------- Корневик ----------------
static func e_tree_clap(m, P, _l, f, D, k) -> float: var T: float = 1.6*k; A(m,"clap",T); X(m,"strike",[2,1,m.position.x,m.position.z,f,6.2,1.7,T*.43,D*1.1,"","root"]); return T
static func e_tree_roots(m, P, l, f, D, k) -> float:
	A(m,"plunge",2.1); var n = int(clampf(l/1.9+2,4,9)); for i in n: later(m,.15*i,func(): var q: Vector3 = m.position.lerp(P.position,0.0)+Vector3(sin(atan2(P.position.x-m.position.x,P.position.z-m.position.z)),0,cos(atan2(P.position.x-m.position.x,P.position.z-m.position.z)))*(2.4+1.9*i); X(m,"strike",[1,1,q.x,q.z,0,1.35,0,.75,D*.8,"poison","root"]))
	return 2.1
static func e_tree_pods(m, P, _l, f, D, k) -> float:
	A(m,"shake",1.9); var h = at(m,.6); for i in 4+m.game.players.size(): var q: Vector3 = P.position+Vector3(randf_range(-6,6),0,randf_range(-6,6))*(1.0 if i else 0.0); X(m,"lob",["bx_pod",h.x,m.position.y+4.0,h.z,q.x,q.z,1.0,2.2,D*.5,9,"poison","pool",.9,.6+.12*i])
	return 1.9
static func e_tree_thorn(m, P, _l, f, D, k) -> float:
	A(m,"ringup",2.1); X(m,"strike",[3,1,P.position.x,P.position.z,0,5.0,2.9,1.05,D*.9,"poison","thorn",0]); later(m,1.2,func(): for i in 3: var p: Vector3 = P.position; X(m,"strike",[1,1,p.x,p.z,0,1.8,0,.8+.55*i,D*.8,"","root",pid(P)]))
	return 2.6

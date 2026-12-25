class_name Hum
# бой людей: по одному-двое лезут, остальные окружают; отступают после удара, уходят от замаха, под стрелами бегут зигзагом, раненые отходят и перевязываются
static func mates(m, r := 16.0) -> Array:
	var o := []; for k in m.game.mobs: var q = m.game.mobs[k]; if q.hum_ and not q.dead and q.position.distance_to(m.position) < r: o.append(q)
	return o
static func go(m, u: Vector3, sp: float, d: float, face := INF) -> void:
	m.look_y = face; m._move(u.normalized(),sp,d); m.look_y = INF
static func fight(m, d: float, P, u: Vector3, dist: float, face: float, ad: float) -> void:
	var h: Dictionary = m.get_meta("hu",{"m":"","t":0.0,"s":1.0 if m.id%2 else -1.0,"dg":0.0,"heal":1,"tk":0.0}); m.set_meta("hu",h); h.t -= d; h.dg -= d; h.tk -= d
	var M := mates(m); var lead: bool = M.any(func(q): return q.def.has("lead")); var arrow: bool = m.def.has("arrow"); var side: Vector3 = u.rotated(Vector3.UP,PI/2)*float(h.s)
	# раненый и без перевеса: отходит, перевязывается, возвращается
	if h.heal > 0 and m.hp < m.mhp*.32 and not m.def.has("lead"):
		h.heal = 0; if randf() < .7: h.m = "away"; h.t = 5.5; Net.all("snd",["hurt",m.position.x,m.position.z,-4,40])
	if h.m == "away":
		if dist > 13 or h.t < 1.6:
			if h.t > 1.6: h.t = 1.6; m.do_anim("drink",1.3); Net.all("manim",[m.id,"drink",1.3])
			m.yaw = lerp_angle(m.yaw,face,minf(1,d*6)); if h.t <= 0: m.hp = minf(m.mhp,m.hp+m.mhp*.35); Net.all("mhurt",[m.id,0.0,false,m.hp/m.mhp,0]); h.m = ""
		else: go(m,-u+side*.35,m.def.run*1.02,d)
		return
	# уход от замаха: игрок бьёт или целится в упор
	var thr: bool = dist < 3.6 and (P.pstate & 256 != 0 or P.ax and P.ax.act.left(2) in ["sw","ax","mc","dg","gs","ga","sp","ss","du"] and P.ax.act_t > .25) or dist < 14 and P.pstate & 2 != 0
	if thr and h.dg <= 0 and h.m != "dodge":
		h.dg = randf_range(2.4,4.4); if randf() < (.55 if lead else .38): h.m = "dodge"; h.t = .34; h.s = -h.s if randf() < .5 else h.s
	if h.m == "dodge":
		go(m,side-u*(.55 if dist < 3.6 else -.4),m.def.run*1.15,d,face); if h.t <= 0: h.m = ""
		return
	if arrow:
		var rg: float = m.def.rng; var see: bool = m._los(P.position)
		if m.cd <= 0 and see and dist < rg*1.15 and dist > 3 and ad < .5: m._ranged(face,dist); h.s = -h.s if randf() < .4 else h.s; return
		if dist < 3.2 and m.cd <= 0 and ad < .7: m._wind("attack1",.9); m.stt = .7; m._tele(0,m.position,m.yaw,2.0,.8,.45,m.def.dmg*.7,"",.001); m.cd = 1.8; return
		if dist < rg*.42: go(m,-u+side*.5,m.def.run*.62,d,face if dist > 3 else INF); return
		if not see: go(m,u*.4+side,m.def.run*.8,d); return # ищет место, откуда видно
		if dist < rg*.9: go(m,side+u*(.25 if dist > rg*.7 else -.15),m.def.walk*1.15,d,face); return
		go(m,u,m.def.run,d); return
	# очередь на удар
	var near := M.filter(func(q): return not q.def.has("arrow") and q.tgt == m.tgt); var act := 0; for q in near: if q != m and q.get_meta("hu",{}).get("tk",0.0) > 0: act += 1
	var mine: bool = h.tk > 0
	if not mine and m.cd <= .3 and act < 2 and dist < 9: h.tk = 2.6; mine = true
	if h.m == "back": # ударил — разорвал дистанцию
		go(m,-u+side*.6,m.def.walk*1.7,d,face); if h.t <= 0: h.m = ""
		return
	var want: float = m.def.reach*.75+m.def.r*.4
	if mine or near.size() <= 1:
		if dist < want+.3:
			m.yaw = lerp_angle(m.yaw,face,minf(1,d*10))
			if m.cd <= 0 and ad < .6:
				if m.def.has("alt") and randf() < .35: var w: float = m.def.wind*1.7; m._wind("slam",w/.5); m.stt = w+.35; m._tele(1,m.position+Vector3(sin(m.yaw),0,cos(m.yaw))*m.def.r,m.yaw,m.def.reach*1.15,0,w,m.def.dmg*1.25,m.def.get("st",""),1)
				else: m._wind("attack1",m.def.wind/.5); m.stt = m.def.wind+.25; m._tele(0,m.position,m.yaw,m.def.reach+m.def.r*.4,.85,m.def.wind,m.def.dmg,m.def.get("st",""),.001)
				m.cd = m.def.cd*randf_range(.8,1.3); h.tk = 0.0; if randf() < .65: h.m = "back"; h.t = m.stt+randf_range(.5,.9); h.s = 1.0 if randf() < .5 else -1.0
			elif m.cd > .5: go(m,side-u*.3,m.def.walk*1.2,d,face)
			return
		var z := Vector3.ZERO; if dist > 6 and (P.pstate & 2 or P.eqv[0].contains("bow")): z = side*sin(m.born*4.2+m.id)*.9 # под стрелами зигзагом
		go(m,u+z+_apart(m),m.def.run*(1.0 if dist > 4 else .85),d,face if dist < 3.4 else INF); return
	# ждёт очереди: держит кольцо и обходит
	near.sort_custom(func(a,b): return a.id < b.id); var i := near.find(m); var ring := 4.6+(i%2)*1.0; var a0: float = atan2(-u.x,-u.z); var ta: float = a0
	var o0 = near[0]; if o0 != m: var w0: Vector3 = o0.position-P.position; ta = atan2(w0.x,w0.z)+TAU*i/near.size()
	var da := angle_difference(a0,ta)
	if dist > 8: go(m,u+_apart(m),m.def.run,d); return
	if h.t <= 0: h.t = randf_range(1.2,2.6); if absf(da) < .3: h.s = -h.s
	var sg: float = signf(da) if absf(da) > .3 else h.s
	go(m,u.rotated(Vector3.UP,-PI/2)*sg+u*clampf((dist-ring)*.7,-1,1)+_apart(m)*.7,m.def.walk*(1.5 if absf(da) > .6 else 1.0),d,face)
static func _apart(m) -> Vector3:
	var s := Vector3.ZERO
	for k in m.game.mobs: var q = m.game.mobs[k]; if q != m and not q.dead: var w: Vector3 = m.position-q.position; w.y = 0; var L := w.length(); if L < 1.7 and L > .01: s += w/L*(1.7-L)
	return s

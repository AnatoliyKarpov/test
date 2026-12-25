class_name Pack
# Волки думают стаей: крадутся, окружают, нападают по очереди, отскакивают, бросают погоню, делят добычу
const W := ["wolf","wolf2","wolf_c","wolf_b","e_wolf","e_mother"]
static func kind(g, t: String, p: Vector3) -> String: # у каждого места свой волк
	if t != "wolf" and t != "wolf2": return t
	var b: int = g.world.biome(p.x,p.z); if b == 5: return "wolf2"
	if t == "wolf2": return t
	var q: Dictionary = g.world.info.poi.get("bor",{}); if not q.is_empty() and Vector2(p.x-q.x,p.z-q.z).length() < 95: return "wolf_b"
	return "wolf_c" if b in [0,1] else "wolf"
static func mates(m: Mob, r := 30.0) -> Array: # стая по старшинству: первым вожак
	var o := [m]
	for k in m.game.mobs: var q: Mob = m.game.mobs[k]; if q != m and q.type in W and not q.dead and q.position.distance_to(m.position) < r and not q.has_meta("lone"): o.append(q)
	o.sort_custom(func(a,b): return a.mhp > b.mhp if a.mhp != b.mhp else a.id < b.id); return o
static func t(m: Mob, k: String, d: float) -> float: var v: float = m.get_meta(k,0.0)-d; m.set_meta(k,v); return v
static func howl(m: Mob, vol := -3.0) -> void: Net.all("snd",["howl",m.position.x,m.position.z,vol,80]); m.do_anim("howl",3.0); Net.all("manim",[m.id,"howl",3.0]); m.st = "wait"; m.stt = 3.0
static func go(m: Mob, to: Vector3, sp: float, d: float) -> float: # идти к точке, не толкая своих
	var v := to-m.position; v.y = 0; var l := v.length(); var s := Vector3.ZERO
	for k in m.game.mobs: var q: Mob = m.game.mobs[k]; if q != m and not q.dead: var w: Vector3 = m.position-q.position; w.y = 0; var L := w.length(); if L < 2.0 and L > .01: s += w/L*(2.0-L)*.7
	if l > .35: m._move((v/maxf(l,.01)+s).normalized(),sp*minf(1,.35+l*.5),d)
	return l
# ---------- бой с человеком ----------
static func scare(m: Mob, sec: float) -> void: m.set_meta("rt",sec); m.set_meta("rs",randf_range(-.7,.7)); m.aware = .0; m.enr = 0; m.st = "idle"
static func retreat(m: Mob, d: float, P) -> bool: # отступает: раненый хромает, испуганный несётся
	if m.get_meta("rt",0.0) <= 0: return false
	var k := t(m,"rt",d); m.aware = 0; m.enr = 0; var v: Vector3 = m.position-P.position; v.y = 0; var hurt := m.hp < m.mhp*.4; m.st = "flee"
	if v.length() < 34 and k > 0: m._move(v.normalized().rotated(Vector3.UP,m.get_meta("rs",0.0)+.25*sin(m.born*.9)),m.def.run*(.62 if hurt else .95),d)
	else: m.home = m.position; m.goal = m.position; m.st = "idle"; m.stt = 5; m.set_meta("rt",0.0); if randf() < .3 and not hurt: howl(m,-7)
	return true
static func fight(m: Mob, d: float, P, u: Vector3, dist: float, face: float, ad: float) -> void:
	var A := mates(m,24).filter(func(q): return q == m or q.st in ["chase","wind"] and q.tgt == m.tgt); var n := A.size(); var i := A.find(m); var peak: int = maxi(n,int(m.get_meta("pk",0))); m.set_meta("pk",peak); m.set_meta("ct",m.get_meta("ct",0.0)+d); var ct: float = m.get_meta("ct"); var elite: bool = m.def.has("elite")
	# смелость: осталась горстка, вожак убит, самому худо
	if not elite and not m.has_meta("br") and (m.hp < m.mhp*.32 or peak >= 3 and n == 1):
		m.set_meta("br",1); if randf() < (.75 if n < 3 else .4): scare(m,randf_range(7,12)); Net.all("snd",["growl",m.position.x,m.position.z,-6,30]); return
	if not elite and ct > 38 and dist > 11: scare(m,4.0); return # надоело гоняться
	var fire: bool = P.eqv[1] == "w_torch" or m.game.near_fire(P.position,4.0); var lim := 1 if n < 4 else 2
	if fire and not elite: lim = 1
	var tok := 0; for q in A: if q != m and q.get_meta("atk",0.0) > 0: tok += 1
	if m.get_meta("atk",0.0) > 0: # мой черёд: рывок, укус, отскок
		var k := t(m,"atk",d); var want: float = m.def.reach*.75+m.def.r*.4
		if dist < want+.35:
			m.yaw = lerp_angle(m.yaw,face,minf(1,d*11))
			if m.cd <= 0 and ad < .7:
				m._wind("attack1",m.def.wind/.5); m.stt = m.def.wind+.22; m._tele(0,m.position,m.yaw,m.def.reach+m.def.r*.4,.85,m.def.wind,m.def.dmg,m.def.get("st",""),.001); m.cd = m.def.cd*randf_range(.8,1.1)
				var more := randf() < (.35 if elite or n == 1 else .22); m.set_meta("atk",1.6 if more else 0.0); if not more: m.set_meta("back",randf_range(.5,1.0)); m.set_meta("nx",randf_range(1.2,3.6) if n > 1 else randf_range(1.8,3.4))
			return
		if k <= 0: m.set_meta("nx",randf_range(1.0,2.5))
		m._move(u.rotated(Vector3.UP,.35*sin(m.born*2.3+m.id)*clampf((dist-3)/6,0,1)),m.def.run*(1.12 if dist > 4 else 1.0),d); return
	if m.get_meta("back",0.0) > 0: # отскочил и косится
		t(m,"back",d); m._move((-u).rotated(Vector3.UP,.75*(1 if m.id%2 else -1)),m.def.run*.82,d); return
	var nx := t(m,"nx",d); var behind := absf(angle_difference(P.yaw,face)) < 1.1; if nx <= 0 and tok < lim and dist < 13 and (behind or randf() < d*(.9 if n > 1 else .55) or ct < .2):
		m.set_meta("atk",2.8); if randf() < .35: Net.all("snd",["growl",m.position.x,m.position.z,-4,30])
		return
	# кольцо: свои места вокруг добычи, вожак спереди, прочие заходят за спину
	var base: float = P.yaw+(0.0 if i == 0 and n > 1 else PI); var off := 0.0 if n < 2 or i == 0 else ((i-1)-(n-2)/2.0)*(1.9/maxf(1,n-2)) if n > 2 else 0.0
	var spin: float = m.get_meta("sp0",0.0); if t(m,"spt",d) <= 0: spin = randf_range(-.9,.9); m.set_meta("sp0",spin); m.set_meta("spt",randf_range(1.6,4.5))
	m.set_meta("ang",m.get_meta("ang",0.0)+spin*d*.55); var a: float = base+off+m.get_meta("ang"); var R := (6.4 if not fire else 8.6)+1.2*sin(m.born*.7+m.id*1.7)
	if dist > R+7: m._move(u.rotated(Vector3.UP,(.55 if i%2 else -.55)*(1 if n > 1 else 0)),m.def.run,d); return
	# идём к месту по дуге, а не сквозь человека
	var cur := atan2(m.position.x-P.position.x,m.position.z-P.position.z); var da := angle_difference(cur,a); var aa := cur+clampf(da,-.7,.7); var to: Vector3 = P.position+Vector3(sin(aa),0,cos(aa))*R
	var l := go(m,to,m.def.run*(.62 if absf(da) > .8 or absf(dist-R) > 3 else .34),d)
	if l < .6: m.yaw = lerp_angle(m.yaw,face,minf(1,d*5))
# ---------- охота ----------
static func hunt(m: Mob, d: float) -> void:
	var pr = m.prey
	if pr == null or not is_instance_valid(pr) or pr.dead: m.prey = null; m.st = "idle"; m.stt = randf_range(2,5); m.hunger = randf_range(40,90); return
	var A := mates(m).filter(func(q): return q.prey == pr); var n := A.size(); var i := A.find(m); var L: Mob = A[0]; var v: Vector3 = pr.position-m.position; v.y = 0; var l := v.length(); var ph: int = L.get_meta("hp",0); m.home = m.position
	if m == L: m.set_meta("ht",m.get_meta("ht",0.0)+d)
	var ht: float = L.get_meta("ht",0.0)
	if ph == 0: # подкрадываются полукругом с подветренной стороны
		var c := Vector3.ZERO; for q in A: c += q.position
		c = c/n-pr.position; var a := atan2(c.x,c.z)+(i-(n-1)/2.0)*(1.0 if n < 4 else .75); var R: float = L.get_meta("rr",randf_range(6.5,9.5)); L.set_meta("rr",R)
		var to: Vector3 = pr.position+Vector3(sin(a),0,cos(a))*R; m.st = "stalk"; var far := l > R+9; var ll := go(m,to,(m.def.run*.55 if far else m.def.walk*1.15),d)
		if ll < 1.6 and not far: m.st = "wait"; m.yaw = lerp_angle(m.yaw,atan2(v.x,v.z),minf(1,d*4)); m.set_meta("rdy",1)
		var rd := 0; for q in A: if q.has_meta("rdy"): rd += 1
		var spook: bool = l < R*.8 and randf() < d*.5 or pr.panic > 0
		if m == L and (rd >= n and randf() < d*1.4 or ht > 26 or pr.panic > 0) or spook:
			L.set_meta("hp",1); L.set_meta("ht",0.0); L.set_meta("hl",randf_range(6,13.5)); pr.panic = 3; pr.prey = m; for q in A: q.remove_meta("rdy")
		return
	m.st = "hunt"; pr.panic = maxf(pr.panic,2.0); if i == 0 or l < 5: pr.prey = m
	if m == L and (ht > L.get_meta("hl",12.0) or l > 40): # выдохлись: добыча ушла
		for q in A: q.prey = null; q.st = "wait"; q.stt = randf_range(2,5); q.hunger = randf_range(50,120); q.home = q.position; q.set_meta("hp",0); q.set_meta("ht",0.0); q.set_meta("cs",0)
		if randf() < .4: howl(m)
		return
	if l < 1.7+pr.def.r*.5:
		m.yaw = atan2(v.x,v.z)
		if m.cd <= 0:
			m.cd = randf_range(.8,1.3); m.do_anim("attack1",.6); Net.all("manim",[m.id,"attack1",.6]); var hit := randf() < .8; if not hit: return
			var b := maxf(7.0,m.def.dmg*.8); pr.hp -= b; pr.set_meta("lame",minf(.45,pr.get_meta("lame",0.0)+.16)); Net.all("mhurt",[pr.id,b,false,clampf(pr.hp/pr.mhp,0,1)])
			if pr.hp <= 0:
				m.game.prey_die(pr); L.set_meta("hp",0); L.set_meta("ht",0.0)
				for q in A.size(): var w: Mob = A[q]; w.prey = null; w.set_meta("food",[pr.position.x,pr.position.z]); w.st = "eat" if q == 0 else "wait"; w.stt = randf_range(16,26) if q == 0 else randf_range(3,7)+q*1.5; w.goal = pr.position
		return
	# вожак гонит, остальные срезают угол и заходят с боков
	var lead: Vector3 = pr.vel*Vector3(1,0,1)*clampf(l/9.0,0,1.3); var s: Vector3 = Vector3(pr.vel.z,0,-pr.vel.x).normalized()*(0.0 if i == 0 else (3.6 if i%2 else -3.6))*clampf((l-3)/8,0,1)
	var fat := clampf(1.24-.022*ht,.92,1.24); go(m,pr.position+lead*(0.3 if i == 0 else 1.0)+s,m.def.run*fat*(1.0 if i == 0 else 1.05),d)
# ---------- у добычи ----------
static func rest(m: Mob, d: float) -> bool: # ждут очереди, едят, рычат, потом перекликаются
	if m.st == "wait":
		m.stt -= 0.0; var f = m.get_meta("food") if m.has_meta("food") else null
		if f:
			var c := Vector3(f[0],m.position.y,f[1]); var v := c-m.position; v.y = 0; var l := v.length()
			if m.stt <= 0: if l > 1.7: go(m,c,m.def.walk*1.3,d); m.st = "wait"; m.stt = .0
			if m.stt <= 0 and l <= 1.8: m.st = "eat"; m.stt = randf_range(9,16); m.yaw = atan2(v.x,v.z)
			elif m.stt > 0: if l < 3.2: go(m,c-v.normalized()*4.2,m.def.walk,d) 
			if m.stt > 0 and l >= 3.2: m.yaw = lerp_angle(m.yaw,atan2(v.x,v.z),minf(1,d*3))
			return true
		if m.stt <= 0: m.st = "idle"; m.stt = randf_range(1,4)
		return m.st == "wait"
	if m.st == "eat":
		if m.has_meta("food"): var f = m.get_meta("food"); var v := Vector3(f[0]-m.position.x,0,f[1]-m.position.z); m.yaw = lerp_angle(m.yaw,atan2(v.x,v.z),minf(1,d*4)); if v.length() > 1.8: go(m,Vector3(f[0],0,f[1]),m.def.walk*1.3,d)
		if randf() < d*.06: Net.all("snd",["growl",m.position.x,m.position.z,-9,24])
		if m.stt <= 0:
			m.set_meta("food",null); m.st = "idle"; m.stt = 3; m.hunger = randf_range(150,300); m.home = m.position
			if mates(m)[0] == m and randf() < .6: howl(m); for q in mates(m): if q != m and q.st in ["idle","walk"] and randf() < .5: m.get_tree().create_timer(randf_range(1.0,2.4)).timeout.connect(func(): if is_instance_valid(q) and not q.dead and q.st in ["idle","walk","wait"]: howl(q,-6))
		return true
	return false
static func roam(m: Mob, d: float) -> bool: # стая ходит вместе: за вожаком растянутой цепочкой
	var A := mates(m); if A.size() < 2 or A[0] == m: return false
	var L: Mob = A[0]; var i := A.find(m); var f := Vector3(sin(L.yaw),0,cos(L.yaw)); var to: Vector3 = L.position-f*(1.9+1.5*i)+Vector3(f.z,0,-f.x)*(1.3 if i%2 else -1.3)*(.6+.3*sin(m.born*.4+i)); m.home = L.home
	var l := Vector2(to.x-m.position.x,to.z-m.position.z).length(); if l < (3.4 if L.st != "walk" else .8): return false
	m.st = "walk"; m.stt = 1.0; go(m,to,m.def.walk*(1.0 if l < 5 else 2.4),d); return true

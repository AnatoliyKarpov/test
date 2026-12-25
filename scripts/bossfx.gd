class_name BossFx extends Node3D
# Приёмы хранителей. Хозяин игры решает, что и где начнётся, и рассылает одно событие.
# Картинку и попадание по себе каждый игрок считает сам, поэтому уклониться можно честно даже с задержкой.
var game
var E: Array = []
var covers: Array = []     # валуны и льдины, за которыми можно спрятаться: [узел, радиус, до какого времени]
var clock := 0.0
var dark := 0.0; var darkw := 0.0
static var MS: Shader; static var GS: Shader
enum {EARTH,ROOT,SHADE,FROST,WATER,SOUND,INK,LASER,WIND,POISON}
enum {ARC,DISC,LANE,RING}
const DUST := {EARTH:Color(.42,.35,.27),ROOT:Color(.30,.27,.17),SHADE:Color(.35,.33,.30),FROST:Color(.80,.90,.97),WATER:Color(.62,.80,.80),SOUND:Color(.72,.64,.48),INK:Color(.10,.12,.18),LASER:Color(.40,.80,.75),WIND:Color(.66,.64,.58),POISON:Color(.45,.58,.20)}

func at(x: float, z: float, up := 0.0) -> Vector3: return Vector3(x,maxf(game.gy(x,z),0.0)+up,z)
func dirv(y: float) -> Vector3: return Vector3(sin(y),0,cos(y))
func add(id: int, T: float, tick: Callable, nodes := [], fin := Callable()) -> Dictionary:
	var e := {"id":id,"T":T,"t":0.0,"tick":tick,"n":nodes,"fin":fin,"hit":false}; E.append(e); return e
func hurt(e: Dictionary, dmg: float, st := "", src := Vector3.ZERO, unbl := false) -> bool:
	var m = game.me; if m == null or m.dead_t > 0: return false
	if src == Vector3.ZERO: var b = game.mobs.get(e.id); if b: src = b.position
	return m.take_hit(dmg,e.id,st,src,unbl)
func mark(style: int, shape: int, p: Vector3, yaw: float, r: float, arg := PI, inner := 0.0) -> MeshInstance3D:
	if MS == null: MS = load("res://shaders/mark.gdshader")
	var n := MeshInstance3D.new(); var b := PlaneMesh.new(); b.size = Vector2(r*2+1,r*2+1) if shape != LANE else Vector2(arg*2+1,r+1); b.subdivide_width = clampi(int(b.size.x/1.0),2,40); b.subdivide_depth = clampi(int(b.size.y/1.0),2,40); n.mesh = b; n.custom_aabb = AABB(Vector3(-b.size.x*.5,-12,-b.size.y*.5),Vector3(b.size.x,24,b.size.y)); var s := ShaderMaterial.new(); s.shader = MS
	for k in {"style":style,"shape":shape,"rad":r,"arg":arg,"inner":inner,"seed":randf()*40}.keys(): s.set_shader_parameter(k,{"style":style,"shape":shape,"rad":r,"arg":arg,"inner":inner,"seed":fposmod(p.x*1.7+p.z,40.0)}[k])
	n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; n.position = p+(dirv(yaw)*r*.5 if shape == LANE else Vector3.ZERO); n.rotation.y = yaw; add_child(n); return n
func mp(n: MeshInstance3D, v: float, f := 1.0) -> void: if is_instance_valid(n): n.material_override.set_shader_parameter("prog",v); n.material_override.set_shader_parameter("fade",f)
func gale(kind: int, c: Color, mesh: Mesh, rate := 1.0) -> MeshInstance3D:
	if GS == null: GS = load("res://shaders/gale.gdshader")
	var n := MeshInstance3D.new(); n.mesh = mesh; var s := ShaderMaterial.new(); s.shader = GS; s.set_shader_parameter("kind",kind); s.set_shader_parameter("col",c); s.set_shader_parameter("rate",rate); n.material_override = s; n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(n); return n
func fan(half: float, R: float, h0: float, h1: float) -> ArrayMesh: # раскрытый веер: несколько лепестков один над другим, растёт с расстоянием
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var na := 18; var nr := 8; var k := 0
	for l in 3:
		for i in na+1: for j in nr+1:
			var a := lerpf(-half,half,i/float(na)); var u := j/float(nr); var y := h0+(h1*(l-1)*.42)*u+.25*sin(i*1.3+l*2.0)*u; st.set_uv(Vector2(i/float(na)+l*.37,u)); st.add_vertex(Vector3(sin(a)*R*u,y,cos(a)*R*u))
		for i in na: for j in nr: var b := k+i*(nr+1)+j; for q in [b,b+1,b+nr+1,b+1,b+nr+2,b+nr+1]: st.add_index(q)
		k += (na+1)*(nr+1)
	return st.commit()
func ribbon(L: float, w: float) -> ArrayMesh: # луч: две скрещенные ленты
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var k := 0
	for q in 2:
		var d := Vector3(w*.5,0,0) if q == 0 else Vector3(0,w*.5,0)
		for j in 13: for s in 2: st.set_uv(Vector2(s,j/12.0)); st.add_vertex(d*(s*2-1)+Vector3(0,0,L*j/12.0))
		for j in 12: var b := k+j*2; for i in [b,b+1,b+2,b+1,b+3,b+2]: st.add_index(i)
		k += 26
	return st.commit()
func covered(a: Vector3, b: Vector3) -> bool: # между источником и игроком стоит камень или валун
	var v := b-a; v.y = 0; var L := v.length(); var n := int(L/.4)
	for i in range(3,n): var p := a+v*(i/float(n)); if game.world.solid(p) or game.wall_at(Vector3(p.x,b.y+.9,p.z)): return true
	for c in covers:
		if not is_instance_valid(c[0]): continue
		var q: Vector3 = c[0].position-a; q.y = 0; var u := clampf(q.dot(v)/maxf(.01,L*L),0,1); if u > .02 and u < .985 and (q-v*u).length() < c[1]: return true
	for i in range(2,n): var p := a+v*(i/float(n)); for j in game.world.near_props(p,2.2): var P: Array = DB.P.get(game.world.ptype(j),[]); if P.size() and P[3] >= .35 and not game.world.dead(j) and Vector2(game.world.px[j*2]-p.x,game.world.px[j*2+1]-p.z).length() < P[3]*game.world.pscale(j)*1.25: return true
	return false
func fade_out(n, t := .5, sink := 0.0) -> void: # узел мог уже исчезнуть сам
	if not is_instance_valid(n): return
	var tw := create_tween().set_parallel(); if sink > 0: tw.tween_property(n,"position:y",n.position.y-sink,t).set_ease(Tween.EASE_IN)
	for q in n.find_children("*","GeometryInstance3D",true,false)+([n] if n is GeometryInstance3D else []):
		if q.material_override is ShaderMaterial and q.material_override.shader in [MS,GS]: var par := "fade" if q.material_override.shader == MS else "a"; tw.tween_method(func(v): if is_instance_valid(q): q.material_override.set_shader_parameter(par,v),1.0,0.0,t)
		elif sink <= 0: tw.tween_property(q,"transparency",1.0,t)
	tw.chain().tween_callback(n.queue_free)
func thud(p: Vector3, style: int, r: float, big := 1.0) -> void: # удар по земле: вещество у каждого своё
	var c: Color = DUST[style]; game.fx.smoke(p+Vector3(0,.3,0),c,r*.5,int(6+r*1.5)); game.fx.burst(p,c*.7,int(10+r*4),.12*big,4.0+r,.75,12.0,style in [LASER,INK]); game.cam_shake(p,minf(.75,.13*r*big))
	Snd.play({FROST:"ice",WATER:"splash",ROOT:"break_wood",INK:"boom",LASER:"shard",WIND:"flutter"}.get(style,"slam"),p,0 if r > 2.5 else -5,.1,60)
	if style == WATER: game.rip.push(p,r*.5,-.4) if game.rip else null
func rise(model: String, p: Vector3, yaw: float, h: float, stay: float, sc := 1.0) -> Node3D: # вырастает из земли и уходит обратно
	var n: Node3D = Lib.inst(model); n.position = p-Vector3(0,h,0); n.rotation.y = yaw; n.scale = Vector3.ONE*sc; add_child(n); var tw := create_tween(); tw.tween_property(n,"position:y",p.y,.16).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK); tw.tween_interval(stay); tw.tween_property(n,"position:y",p.y-h*1.1,.5).set_ease(Tween.EASE_IN); tw.tween_callback(n.queue_free); return n
func inside(shape: int, p: Vector3, yaw: float, r: float, arg: float, inner: float, q: Vector3) -> bool:
	var d := Vector2(q.x-p.x,q.z-p.z); var l := d.length()
	match shape:
		ARC: return l < r+.25 and (l < .7 or absf(angle_difference(atan2(d.x,d.y),yaw)) < arg)
		DISC: return l < r+.15
		LANE: var f := Vector2(sin(yaw),cos(yaw)); var u := d.dot(f); return u > -.3 and u < r+.25 and absf(d.dot(Vector2(f.y,-f.x))) < arg+.2
		RING: return l < r and l > inner
	return false

func _process(d: float) -> void:
	clock += d
	for i in range(E.size()-1,-1,-1):
		if i >= E.size(): continue
		var e: Dictionary = E[i]; e.t += d; var m = game.mobs.get(e.id); var gone: bool = m == null or not is_instance_valid(m) or m.dead or e.has("brk") and m.stun > 0 and e.t < e.brk
		var end: bool = gone or e.t >= e.T; if not end and e.tick.is_valid(): end = e.tick.call(e,d) == true
		if end:
			if not gone and e.fin.is_valid(): e.fin.call(e)
			for n in e.n: fade_out(n,.35 if gone else .22)
			if gone and e.has("n2"): fade_out(e.n2,.3)
			E.erase(e)
	for i in range(covers.size()-1,-1,-1):
		if not is_instance_valid(covers[i][0]): covers.remove_at(i)
		elif clock > covers[i][2]: fade_out(covers[i][0],1.2,2.5); covers.remove_at(i)
		elif game.me: # валун не пускает сквозь себя
			var q: Vector3 = game.me.position-covers[i][0].position; q.y = 0; if q.length() < covers[i][1]*.92 and q.length() > .01: game.me.position += q.normalized()*(covers[i][1]*.92-q.length())
	dark = move_toward(dark,darkw,d*1.3); if E.is_empty() and darkw > 0: darkw = 0
	if game.env: game.env.dark = dark
func clear() -> void:
	for e in E: for n in e.n: if is_instance_valid(n): n.queue_free()
	E.clear(); darkw = 0; for c in covers: if is_instance_valid(c[0]): fade_out(c[0],1.0,2.0)
	covers.clear()
func run(a: Array) -> void: if has_method("k_"+a[0]): callv("k_"+a[0],a.slice(1))

# ---------- приёмы ----------
func k_strike(id: int, shape: int, style: int, x: float, z: float, yaw: float, r: float, arg: float, delay: float, dmg: float, st := "", grow := "", follow := 0) -> void: # удар по месту после предупреждения
	var p0 := at(x,z); var inner := arg if shape == RING else 0.0; var mk := mark(style,shape,p0,yaw,r,arg,inner); var S := {"p":p0}
	var q := add(id,delay,func(e: Dictionary, d: float) -> bool:
		if follow != 0 and e.t < delay-.42:
			var P = game.players.get(follow)
			if P: S.p = S.p.lerp(at(P.position.x,P.position.z),minf(1,d*7)); mk.position = S.p
		mp(mk,e.t/delay); return false,[mk],func(e: Dictionary) -> void:
			var p: Vector3 = S.p
			if game.me and inside(shape,p,yaw,r,arg,inner,game.me.position): hurt(e,dmg,st,p-dirv(yaw)*.4,shape == RING or shape == LANE and r > 9)
			if Net.is_host(): game.hit_build(p+(dirv(yaw)*r*.5 if shape in [ARC,LANE] else Vector3.ZERO),dmg*.8,r*.55 if shape != LANE else 2.0)
			if shape == LANE:
				var n := int(clampf(r/2.4,2,7)); for i in n: var g := p+dirv(yaw)*r*(i+.6)/n; thud(at(g.x,g.z),style,arg*1.2,.7 if i else 1.0); _grow(grow,at(g.x,g.z),yaw,arg)
			elif shape == RING: for i in 8: var g := p+dirv(i*TAU/8)*(r+inner)*.5; thud(at(g.x,g.z),style,1.4,.6 if i else 1.0); _grow(grow,at(g.x,g.z),i*TAU/8,1.0)
			elif shape == ARC and r > 9: for i in 9: var g := p+dirv(yaw+randf_range(-arg,arg))*r*randf_range(.2,.9); thud(at(g.x,g.z),style,1.6,.7)
			else: var g := p+(dirv(yaw)*r*.6 if shape == ARC else Vector3.ZERO); thud(at(g.x,g.z),style,r if shape == DISC else r*.6); _grow(grow,at(g.x,g.z),yaw,r))
	q["brk"] = delay
func _grow(g: String, p: Vector3, yaw: float, r: float) -> void:
	match g:
		"root": for i in clampi(int(r*1.6),1,5): var a := randf()*TAU; var o := p+dirv(a)*r*.45*randf_range(.0,1.0); rise("bx_root",at(o.x,o.z),randf()*TAU,2.2,.9,randf_range(.55,.8)*(1.0+r*.08))
		"thorn": rise("bx_thorn",p,yaw+PI/2,1.8,3.2,1.0)
		"tent": rise("bx_tent",p,randf()*TAU,5.0,.9,.55+.12*r)
		"ice": for i in clampi(int(r*1.8),2,6): var a := randf()*TAU; var o := p+dirv(a)*r*.5*randf_range(.1,1.0); _spike(at(o.x,o.z),randf_range(.8,1.35)*(1.0+r*.10))
		"stone": for i in 7: var a := randf()*TAU; game.fx.clods(p+Vector3(0,.2,0),dirv(a)*randf_range(1.5,4.0)+Vector3(0,randf_range(3,6),0),3,Color("5a5148"),.12)
static var icem: Mesh; static var icek: StandardMaterial3D
func _spike(p: Vector3, h: float) -> void: # ледяной клин из-под земли
	if icem == null:
		var c := CylinderMesh.new(); c.top_radius = 0.0; c.bottom_radius = .26; c.height = 1.6; c.radial_segments = 6; c.rings = 1; icem = c; icek = StandardMaterial3D.new(); icek.albedo_color = Color(.70,.88,.98,.90); icek.transparency = 1; icek.roughness = .06; icek.metallic = .1; icek.rim_enabled = true; icek.rim = .9; icek.emission_enabled = true; icek.emission = Color(.10,.22,.32); icek.shading_mode = 1
	var n := MeshInstance3D.new(); n.mesh = icem; n.material_override = icek; n.position = p-Vector3(0,h*1.4,0); n.rotation = Vector3(randf_range(-.35,.35),randf()*TAU,randf_range(-.35,.35)); n.scale = Vector3.ONE*h; add_child(n)
	var tw := create_tween(); tw.tween_property(n,"position:y",p.y+h*.62,.10).set_ease(Tween.EASE_OUT); tw.tween_interval(1.1+randf()*.5); tw.tween_property(n,"position:y",p.y-h*1.4,.55); tw.tween_callback(n.queue_free)
func _shove(v: Vector3) -> void: var m = game.me; if m and m.dead_t <= 0 and m.roll_t <= 0: var np: Vector3 = game.step(m.position,game.push_builds(game.world.push(m.position+v,.35),.35)); m.position.x = np.x; m.position.z = np.z
func k_cone(id: int, style: int, yaw: float, rate: float, half: float, R: float, warn: float, T: float, dmg: float, st := "", push := 0.0, quiet := false, track := 0) -> void: # дыхание, крик, долгая нота: сектор от самого хранителя
	var b = game.mobs.get(id); if b == null: return
	var mk := mark(style,ARC,at(b.position.x,b.position.z),yaw,R,half); mk.material_override.set_shader_parameter("quiet",1.0 if quiet else 0.0); var S := {"y":yaw,"g":null,"k":0.0,"on":false}; var hh := half if not quiet else PI-half
	var q := add(id,warn+T,func(e: Dictionary, d: float) -> bool:
		if track != 0 and e.t < warn*.85: var P = game.players.get(track); if P: S.y = lerp_angle(S.y,atan2(P.position.x-b.position.x,P.position.z-b.position.z),minf(1,d*3.5))
		if e.t > warn: S.y += rate*d
		mk.position = at(b.position.x,b.position.z); mk.rotation.y = S.y; mp(mk,minf(1.0,e.t/warn),1.0 if e.t < warn else .75)
		if Net.is_host() and not quiet: b.yaw = lerp_angle(b.yaw,S.y,minf(1,d*9))
		if e.t < warn: return false
		if not S.on:
			S.on = true; S.g = gale({SOUND:0,WIND:1,FROST:2,INK:0,WATER:3}.get(style,0),{SOUND:Color(1,.80,.46,.85),WIND:Color(.92,.92,.88,.8),FROST:Color(.86,.95,1,.9),INK:Color(.55,.75,1,.8)}.get(style,Color.WHITE),fan(hh,R,1.4 if style != SOUND else 2.2,2.4),1.4); e.n.append(S.g); game.cam_shake(b.position,.4)
		S.g.position = b.position; S.g.rotation.y = S.y+(PI if quiet else 0.0); S.k -= d; var m = game.me
		if m and m.dead_t <= 0:
			var v: Vector3 = m.position-b.position; v.y = 0; var an := absf(angle_difference(atan2(v.x,v.z),S.y)); var ins := v.length() < R and ((an < half) != quiet)
			if ins and not covered(b.position,m.position):
				if push > 0: _shove(v.normalized()*push*d)
				if S.k <= 0: S.k = .45; hurt(e,dmg,st,b.position,true); game.cam_shake(m.position,.25)
		return false,[mk])
	q["brk"] = warn
func k_beams(id: int, n: int, yaw: float, rate: float, R: float, warn: float, T: float, dmg: float, h := 1.0) -> void: # лучи кружат вокруг
	var b = game.mobs.get(id); if b == null: return
	var L := []; var K := []; var S := {"y":yaw,"k":0.0}
	for i in n: L.append(mark(LASER,LANE,at(b.position.x,b.position.z),yaw+i*TAU/n,R,.42)); var g := gale(4,Color(.25,1.0,.90),ribbon(R,.36),1.0); g.visible = false; K.append(g)
	var q := add(id,warn+T,func(e: Dictionary, d: float) -> bool:
		var on: bool = e.t > warn; if on: S.y += rate*d*minf(1.0,(e.t-warn)*1.2)
		S.k -= d; var o := at(b.position.x,b.position.z)
		for i in n:
			var y: float = S.y+i*TAU/n; L[i].position = o+dirv(y)*R*.5; L[i].rotation.y = y; mp(L[i],minf(1,e.t/warn),1.0 if not on else .45); K[i].visible = on; K[i].position = o+Vector3(0,h,0); K[i].rotation.y = y
			if on and S.k <= 0 and game.me and inside(LANE,o,y,R,.34,0,game.me.position) and not covered(o,game.me.position): S.k = .7; hurt(e,dmg,"",game.me.position-dirv(y+PI/2*signf(rate)),false)
		if on and fmod(e.t,.12) < d: for i in n: var g: Vector3 = o+dirv(S.y+i*TAU/n)*R*randf(); game.fx.burst(at(g.x,g.z,.2),Color(.4,1,.9),3,.04,2.5,.3,6,true)
		return false,L+K)
	q["brk"] = warn; Snd.play("reson_ch",b.position,0,.05,60)
func k_grid(id: int, Q: Array, warn: float, hold: float, dmg: float) -> void: # решётка лучей: линии по земле, потом вспышка
	var L := []; var K := []; var S := {"k":0.0,"on":false}
	for a in Q: L.append(mark(LASER,LANE,at(a[0],a[1]),a[2],a[3],.45)); var g := gale(4,Color(.25,1.0,.90),ribbon(a[3],.5),1.0); g.position = at(a[0],a[1],1.0); g.rotation.y = a[2]; g.visible = false; K.append(g)
	add(id,warn+hold,func(e: Dictionary, d: float) -> bool:
		var on: bool = e.t > warn; S.k -= d
		if on and not S.on: S.on = true; Snd.play("shard",at(Q[0][0],Q[0][1]),2,.1,60); game.cam_shake(at(Q[0][0],Q[0][1]),.4)
		for i in Q.size(): mp(L[i],minf(1,e.t/warn),1.0 if not on else .5); K[i].visible = on; if on and S.k <= 0 and game.me and inside(LANE,at(Q[i][0],Q[i][1]),Q[i][2],Q[i][3],.32,0,game.me.position): S.k = .6; hurt(e,dmg)
		return false,L+K)
func k_lob(id: int, model: String, x0: float, y0: float, z0: float, x1: float, z1: float, T: float, r: float, dmg: float, style: int, st := "", after := "", sc := 1.0, wait := 0.0) -> void: # навесной бросок
	var n: Node3D = Lib.inst(model); n.scale = Vector3.ONE*sc; n.visible = false; add_child(n); var a := Vector3(x0,y0,z0); var b := at(x1,z1); var mk := mark(style,DISC,b,0,r); var rv := Vector3(randf_range(2,6),randf_range(-3,3),0); var H := 3.0+a.distance_to(b)*.22
	add(id,wait+T,func(e: Dictionary, _d: float) -> bool:
		mp(mk,e.t/(wait+T)); var k: float = (e.t-wait)/T; if k < 0: return false
		n.visible = true; n.position = a.lerp(b,k)+Vector3(0,H*4*k*(1-k),0); n.rotation = rv*(e.t-wait); return false,[mk],func(e: Dictionary) -> void:
			n.position = b; thud(b,style,r); if game.me and inside(DISC,b,0,r,0,0,game.me.position): hurt(e,dmg,st,b)
			if Net.is_host(): game.hit_build(b,dmg,r*.6)
			if after == "cover": n.rotation = Vector3(0,randf()*TAU,.2); covers.append([n,1.15*sc,clock+22.0])
			elif after == "pool": n.queue_free(); k_zone(id,POISON,b.x,b.z,r*1.05,6.0,dmg*.22,"poison")
			elif after == "burst":
				n.queue_free(); for i in 7: var y := i*TAU/7+x0; k_dart(id,"i_bone",b.x,b.z,y,8.0,7.5,dmg*.45)
			else: n.queue_free())
	var last: Dictionary = E[-1]; last["n2"] = n
func k_dart(id: int, model: String, x: float, z: float, yaw: float, sp: float, R: float, dmg: float, wait := 0.0, sc := 1.0, h := .9) -> void: # летит прямо
	var n: Node3D = Lib.inst(model); n.scale = Vector3.ONE*sc; n.rotation.y = yaw; var p := at(x,z,h); n.position = p; n.visible = wait <= 0; add_child(n)
	add(id,wait+R/sp,func(e: Dictionary, d: float) -> bool:
		if e.t < wait: return false
		n.visible = true; n.position += dirv(yaw)*sp*d; n.position.y = maxf(game.gy(n.position.x,n.position.z),0)+h; n.rotate_object_local(Vector3.FORWARD,d*9)
		if game.me and not e.hit and Vector2(game.me.position.x-n.position.x,game.me.position.z-n.position.z).length() < .55+.2*sc: e.hit = true; hurt(e,dmg,"",n.position-dirv(yaw)); return true
		return game.world.solid(n.position),[n])
func k_feath(id: int, yaws: Array, R: float, dmg: float) -> void: # перья летят веером, втыкаются и возвращаются к хозяйке сквозь тебя
	var b = game.mobs.get(id); if b == null: return
	var o: Vector3 = b.position; Snd.play("flutter",o,4,.1,60)
	for y in yaws:
		var n: Node3D = Lib.inst("bx_feath"); n.scale = Vector3.ONE*1.5; n.position = o+Vector3(0,2.0,0)+dirv(y)*1.6; n.rotation.y = y; add_child(n); var g := at(o.x+sin(y)*R,o.z+cos(y)*R,.15); var S := {"h":false,"m":null,"s":Vector3.ZERO}
		add(id,2.75,func(e: Dictionary, d: float) -> bool:
			var pr := n.position
			if e.t < .62: var k: float = e.t/.62; n.position = (o+Vector3(0,2.0,0)+dirv(y)*1.6).lerp(g,k)+Vector3(0,sin(k*PI)*.5,0); n.look_at(n.position+(n.position-pr)+dirv(y)*.01,Vector3.UP,true)
			elif e.t < 1.75: # воткнулось и дрожит
				if S.m == null: S.m = mark(WIND,LANE,g,atan2(b.position.x-g.x,b.position.z-g.z),Vector2(b.position.x-g.x,b.position.z-g.z).length(),.35); e.n.append(S.m); Snd.play("arrow_hit",g,-9,.2); S.h = false; S.s = g
				mp(S.m,(e.t-.62)/1.13); n.rotation.z = sin(e.t*50)*.10*(1.75-e.t)
			else:
				var k: float = minf(1,(e.t-1.75)/.75); var h: Vector3 = b.position+Vector3(0,1.9,0); n.position = S.s.lerp(h,k*k)+Vector3(0,sin(k*PI)*.7,0); if pr.distance_to(n.position) > .01: n.look_at(n.position+(n.position-pr),Vector3.UP,true)
				if k >= 1: return true
			if game.me and not S.h and (e.t < .62 or e.t > 1.75) and Vector2(game.me.position.x-n.position.x,game.me.position.z-n.position.z).length() < .62 and n.position.y < game.me.position.y+2.0: S.h = true; hurt(e,dmg*(1.0 if e.t > 1 else .8),"",pr)
			return false,[n])
func k_home(id: int, x: float, y: float, z: float, pids: Array, T: float, dmg: float, model := "bx_chafer") -> void: # хрущи: гонятся, но плохо поворачивают; сбиваются ударом
	for i in pids.size():
		var n: Node3D = Lib.inst(model); n.scale = Vector3.ONE*1.9; n.position = Vector3(x,y,z)+dirv(i*2.1)*.6; add_child(n); var S := {"v":dirv(i*TAU/pids.size())*6.0+Vector3(0,3,0),"dead":false}; var pid: int = pids[i]
		add(id,T+i*.35,func(e: Dictionary, d: float) -> bool:
			var P = game.players.get(pid); if P == null: return true
			var w: Vector3 = P.position+Vector3(0,1.1,0)-n.position; var v: Vector3 = S.v; v = v.lerp(w.normalized()*7.4,minf(1,d*1.9)); v.y += sin(e.t*9+i)*d*7; S.v = v; n.position += v*d; n.position.y = maxf(n.position.y,game.gy(n.position.x,n.position.z)+.5); n.look_at(n.position+v,Vector3.UP,true); n.rotate_object_local(Vector3.FORWARD,sin(e.t*31)*.25); n.scale = Vector3.ONE*1.9
			var m = game.me; if m == null: return false
			var l: float = n.position.distance_to(m.position+Vector3(0,1.0,0))
			if l < 2.5 and m.hit_t > 0: game.fx.burst(n.position,Color("8a6a2a"),12,.06,3.5,.5); Snd.play("hit_flesh",n.position,-6); return true
			if l < .75: hurt(e,dmg,"",n.position-v*.2); game.fx.burst(n.position,Color("8a6a2a"),10,.06,3,.5); return true
			return false,[n])
	Snd.play("flies",Vector3(x,y,z),4,.1,50)
func k_wave(id: int, x: float, z: float, yaw: float, W: float, gap: float, gw: float, sp: float, D: float, dmg: float, wait := 1.1) -> void: # стена воды с одним проходом
	var f := dirv(yaw); var s := dirv(yaw+PI/2); var o := at(x,z); var g := gap; var K := []; var L := []
	for q in [[-W,g-gw*.5],[g+gw*.5,W]]:
		var w: float = q[1]-q[0]; if w < .5: continue
		var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var n := int(w/.7)+1
		for i in n+1: for j in 5: var u := i/float(n); var v := j/4.0; st.set_uv(Vector2(u*w*.18,v)); st.add_vertex(Vector3(q[0]+w*u,v*2.6*(1-.25*absf(u*2-1)**4),sin(v*1.9)*.75))
		for i in n: for j in 4: var b := i*5+j; for t in [b,b+1,b+5,b+1,b+6,b+5]: st.add_index(t)
		var m := gale(3,Color(.10,.34,.34,.95),st.commit(),1.0); m.rotation.y = yaw; m.position = o-Vector3(0,3,0); K.append(m)
	var mk := mark(WATER,LANE,o+s*g*0.0,yaw,D,W); L.append(mk); var safe := mark(SOUND,LANE,o+s*g,yaw,D,gw*.45); L.append(safe); Snd.play("gurgle",o,4,.1,60)
	add(id,wait+D/sp,func(e: Dictionary, d: float) -> bool:
		var k: float = maxf(0,(e.t-wait)*sp); mp(mk,minf(1,e.t/wait),.75 if e.t > wait else 1.0); mp(safe,1.0,.55)
		var p := o+f*k; for m in K: m.position = Vector3(p.x,lerpf(o.y-3,maxf(game.gy(p.x,p.z),0)-.1,minf(1,e.t/wait)),p.z)
		if fmod(e.t,.16) < d and e.t > wait: for i in 3: var c := p+s*randf_range(-W,W); game.fx.burst(at(c.x,c.z,.4),Color(.8,.95,.95),6,.08,4,.6)
		if e.t > wait and game.me and not e.hit:
			var q: Vector3 = game.me.position-o; var u := q.dot(f); var v := q.dot(s); if absf(u-k) < .7 and absf(v) < W and absf(v-g) > gw*.5: e.hit = true; if not hurt(e,dmg,"",p-f,true) or game.me.roll_t <= 0: _shove(f*1.6); game.me.vel += f*9
		return false,K+L)
func k_roll(id: int, Q: Array, sp: float, D: float, r: float, dmg: float, model: String, style: int, st := "") -> void: # катится по дорожке: снежный ком, стадо теней
	for a in Q:
		var o := at(a[0],a[1]); var y: float = a[2]; var w: float = a[3]; var mk := mark(style,LANE,o,y,D,r*.9); var gh: bool = model == "ghost"; var n: Node3D
		if gh:
			n = Lib.actor("m_elk"); var ap: AnimationPlayer = n.get_meta("ap"); ap.play("run"); ap.seek(randf()*.6); var gm := StandardMaterial3D.new(); gm.shading_mode = 0; gm.transparency = 1; gm.albedo_color = Color(.55,.85,1.0,.30); gm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD; gm.cull_mode = BaseMaterial3D.CULL_DISABLED
			for q in n.find_children("*","MeshInstance3D",true,false): for i in q.mesh.get_surface_count(): q.set_surface_override_material(i,gm)
		else: n = Lib.inst(model); n.scale = Vector3.ONE*r/1.0
		n.rotation.y = y; n.visible = false; add_child(n); var S := {"a":0.0,"h":false}
		add(id,w+D/sp,func(e: Dictionary, d: float) -> bool:
			mp(mk,minf(1,e.t/maxf(.1,w)),1.0 if e.t < w else .4); if e.t < w: return false
			n.visible = true; var p: Vector3 = o+dirv(y)*(e.t-w)*sp; n.position = at(p.x,p.z,0.0 if gh else r*.85); S.a += d*sp/r; if not gh: n.basis = (Basis(Vector3.UP,y)*Basis(Vector3.RIGHT,S.a)).scaled(Vector3.ONE*r)
			if fmod(e.t,.14) < d: game.fx.smoke(n.position,DUST[style],.5*r+.2,3)
			if game.me and not S.h and Vector2(game.me.position.x-p.x,game.me.position.z-p.z).length() < r+.35: S.h = true; hurt(e,dmg,st,p-dirv(y)); game.me.vel += dirv(y)*8 if game.me.roll_t <= 0 else Vector3.ZERO
			if not gh and game.world.solid(p): thud(n.position,style,2.4); return true
			return false,[mk,n])
func k_zone(id: int, style: int, x: float, z: float, r: float, T: float, dmg: float, st := "", pull := 0.0) -> void: # лужа, водоворот
	var o := at(x,z); var mk := mark(style,DISC,o,0,r); var N := [mk]; var S := {"k":.4}
	if pull > 0:
		var sm := SurfaceTool.new(); sm.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 33: for j in 7: var a := i/32.0*TAU; var u := j/6.0; sm.set_uv(Vector2(i/32.0,u)); sm.add_vertex(Vector3(sin(a)*r*u,.12+.5*u*u,cos(a)*r*u))
		for i in 32: for j in 6: var b := i*7+j; for t in [b,b+1,b+7,b+1,b+8,b+7]: sm.add_index(t)
		var g := gale(6,Color(.7,.95,.92,.8),sm.commit(),1.4); g.position = o; N.append(g)
	add(id,T,func(e: Dictionary, d: float) -> bool:
		mp(mk,minf(1,e.t/.7),minf(1.0,(T-e.t)/.8)); S.k -= d; var m = game.me
		if m and e.t > .6 and m.dead_t <= 0:
			var v: Vector3 = o-m.position; v.y = 0; var l := v.length()
			if pull > 0 and l < r: _shove(v.normalized()*pull*d*(1.2-l/r)+v.normalized().rotated(Vector3.UP,PI/2)*pull*.5*d)
			if S.k <= 0 and l < (r if pull <= 0 else r*.34): S.k = .8; hurt(e,dmg,st,o,true)
		if fmod(e.t,.3) < d: var c := o+dirv(randf()*TAU)*r*randf(); game.fx.burst(at(c.x,c.z,.1),DUST[style],3,.06,1.6,.6,-1.0)
		return false,N)
func k_still(id: int, T: float, dmg: float) -> void: # он слушает: замри
	var m0 = game.me; if m0: game.fx.num(m0.position+Vector3(0,2.4,0),"ЗАМРИ",Color(.75,.9,1),1.3)
	Snd.play("hush_in",null,2); var S := {"k":0.0,"m":null}
	add(id,1.1+T,func(e: Dictionary, d: float) -> bool:
		darkw = .45 if e.t < T+.7 else 0.0; S.k -= d; var m = game.me; if m == null or m.dead_t > 0 or e.t < 1.1: return false
		if S.k <= 0 and (Vector2(m.vel.x,m.vel.z).length() > .7 or m.roll_t > 0 or m.hit_t > 0): S.k = 1.0; k_strike(id,DISC,INK,m.position.x,m.position.z,0,2.0,0,.55,dmg,"","tent"); Snd.play("ring_ear",null,-8)
		return false,[],func(_e): darkw = 0.0)
func k_steps(id: int, T: float, dmg: float) -> void: # эхо шагов: земля взрывается там, где ты прошёл
	var S := {}
	add(id,T,func(e: Dictionary, _d: float) -> bool:
		for k in game.players:
			var p = game.players[k]; if not S.has(k): S[k] = [p.position,0.0]
			if e.t-S[k][1] > .42 and p.position.distance_to(S[k][0]) > .9: S[k] = [p.position,e.t]; k_strike(id,DISC,INK,p.position.x,p.position.z,0,1.25,0,1.15,dmg)
		return false)
func k_links(id: int, Q: Array, T: float, dmg: float) -> void: # кристаллы сцеплены молнией: цепь то гаснет, то бьёт
	var N := []; var B := []; var S := {"k":0.0}
	for q in Q: var c: Node3D = rise("crystal_big",at(q[0],q[1]),randf()*TAU,2.4,T,.7); N.append(c)
	for i in Q.size():
		var a := at(Q[i][0],Q[i][1],1.1); var j := (i+1)%Q.size(); if Q.size() == 2 and i == 1: break
		var b := at(Q[j][0],Q[j][1],1.1); var L := a.distance_to(b); var y := atan2(b.x-a.x,b.z-a.z); var g := gale(5,Color(.4,1,.92),ribbon(L,1.3),1.0); g.position = a; g.rotation.y = y; g.visible = false; B.append([g,mark(LASER,LANE,at(Q[i][0],Q[i][1]),y,L,.35),a,y,L])
	add(id,T,func(e: Dictionary, d: float) -> bool:
		var c := fmod(e.t,2.6); var on := c > 1.4; S.k -= d
		for b in B:
			b[0].visible = on; mp(b[1],minf(1,c/1.4),1.0 if not on else .5)
			if on and S.k <= 0 and game.me and inside(LANE,b[2],b[3],b[4],.22,0,game.me.position): S.k = .7; hurt(e,dmg); Snd.play("shard",game.me.position,-3)
		if c < d and e.t > 1: Snd.play("beep",B[0][2],-6)
		if on and c-d <= 1.4: Snd.play("shard",B[0][2],-2,.2)
		return false,B.map(func(b): return b[0])+B.map(func(b): return b[1]))
func k_hook(id: int, yaw: float, L: float, dmg: float, warn := .75) -> void: # цепь с крюком: притягивает к себе
	var b = game.mobs.get(id); if b == null: return
	var o: Vector3 = b.position; var mk := mark(WATER,LANE,at(o.x,o.z),yaw,L,.5); var hk: Node3D = Lib.inst("bx_hook"); hk.scale = Vector3.ONE*1.5; hk.visible = false; add_child(hk); var C := []; var S := {"got":false,"r":0.0}
	for i in 26: var c: Node3D = Lib.inst("bx_link"); c.scale = Vector3.ONE*1.6; c.visible = false; add_child(c); C.append(c)
	add(id,warn+L/20.0+.75,func(e: Dictionary, d: float) -> bool:
		mp(mk,minf(1,e.t/warn),1.0 if e.t < warn else .3); if e.t < warn: return false
		if not hk.visible: hk.visible = true; Snd.play("chest",o,3,.2); Snd.play("swing_h",o,2)
		var t: float = e.t-warn; var out := t < L/20.0; var k := t*20.0 if out else maxf(1.8,L-(t-L/20.0)*L/.75); if S.got: k = maxf(1.8,S.r-(e.t-S.h)*18.0)
		var p: Vector3 = b.position+dirv(yaw)*k; hk.position = at(p.x,p.z,1.1); hk.rotation = Vector3(0,yaw,0)
		var a: Vector3 = b.position+Vector3(0,2.0,0)+dirv(yaw)*.8; for i in C.size(): var u := (i+.5)/C.size(); C[i].visible = u*k > .1; C[i].position = a.lerp(hk.position,u)-Vector3(0,sin(u*PI)*.35,0); C[i].look_at(hk.position+Vector3(0,.001,0),Vector3.UP); C[i].rotate_object_local(Vector3.FORWARD,PI/2*(i%2))
		var m = game.me
		if m and not S.got and not e.hit and out and Vector2(m.position.x-p.x,m.position.z-p.z).length() < .85 and m.roll_t <= .08: S.got = not (m.block and m.block_t < .24); e.hit = true; S.r = k; S["h"] = e.t; hurt(e,dmg,"",o)
		if S.got and m and m.dead_t <= 0: m.stunp = .25; m.position.x = p.x; m.position.z = p.z; if k <= 1.85: S.got = false; return true
		return false,[mk,hk]+C)
func k_grab(id: int, pid: int, T: float, dmg: float) -> void: # уносит в когтях; товарищ может сбить
	var b = game.mobs.get(id); var P = game.players.get(pid); if b == null or P == null: return
	var S := {"f":b.frac,"h":0.0}
	add(id,T,func(e: Dictionary, d: float) -> bool:
		S.h = minf(3.2,S.h+d*4); if P == game.me and P.dead_t <= 0: P.stunp = .3; P.position.x = b.position.x; P.position.z = b.position.z; P.position.y = b.position.y-1.6; P.vy = 0; P.air = true
		return S.f-b.frac > .02*maxi(1,game.players.size()) and e.t > .5,[],Callable())
	get_tree().create_timer(T).timeout.connect(func(): if P == game.me and is_instance_valid(P) and P.dead_t <= 0 and P.position.y > game.gy(P.position.x,P.position.z)+.8: P.take_hit(dmg,id,"",P.position+Vector3(.1,0,0),true); game.cam_shake(P.position,.5))
func k_dark(id: int, T: float) -> void: # гаснет всё, кроме глаз
	Snd.play("hush_in",null,0); add(id,T,func(e: Dictionary, _d: float) -> bool: darkw = 1.0 if e.t < T-.6 else 0.0; return false,[],func(_e): darkw = 0.0)
func k_cage(id: int, pid: int, T: float, dmg: float, model: String, style: int, n := 9, R0 := 4.2, st := "") -> void: # клетка сжимается: один проход, или разбей
	var P = game.players.get(pid); if P == null: return
	var o := at(P.position.x,P.position.z); var gap := randf()*TAU if Net.is_host() else 0.0; gap = fposmod(o.x*3.1+o.z*1.7,TAU); var N := []; var S := {"hp":3,"q":0.0}; var mk := mark(style,DISC,o,0,R0)
	for i in n: var c: Node3D = Lib.inst(model); c.scale = Vector3.ONE*(.42 if model == "bx_tent" else .95); c.rotation.y = randf()*TAU; add_child(c); N.append(c)
	add(id,T,func(e: Dictionary, d: float) -> bool:
		var up := minf(1.0,e.t/.35); var r := lerpf(R0,1.0,smoothstep(.9,T,e.t)); mp(mk,e.t/T,.8); S.q -= d; var m = game.me
		for i in n: var a := gap+.55+(TAU-1.1)*(i/float(n-1)); var p := o+dirv(a)*r; N[i].position = at(p.x,p.z,-3.0*(1-up)); if style == INK: N[i].rotation.z = sin(e.t*3+i)*.12
		if m and m.dead_t <= 0:
			var v: Vector3 = m.position-o; v.y = 0; var l := v.length(); var fr := absf(angle_difference(atan2(v.x,v.z),gap)) < .5
			if l < r+.4 and l > r-.55 and not fr and up > .8: var w := v.normalized()*(r-.56)-v; m.position.x += w.x; m.position.z += w.z
			if m.hit_t > 0 and S.q <= 0 and l > r-1.7 and l < r+1.9: S.q = .5; S.hp -= 1; Snd.play("break_stone",m.position,-3); game.fx.burst(m.position+v.normalized(),DUST[style],10,.1,4); if S.hp <= 0: return true
		return false,[mk]+N,func(_e):
			thud(o,style,2.6); if game.me and Vector2(game.me.position.x-o.x,game.me.position.z-o.z).length() < 1.5: hurt(_e,dmg,st,o,true))
func k_orbit(id: int, pid: int, n: int, T: float, dmg: float, model: String) -> void: # осколки кружат, потом летят по одному
	var b = game.mobs.get(id); if b == null: return
	for i in n:
		var c: Node3D = Lib.inst(model); c.scale = Vector3.ONE*.8; add_child(c); var S := {"y":0.0,"f":false,"p":Vector3.ZERO,"m":null}; var w := T+i*.38
		add(id,w+1.6,func(e: Dictionary, d: float) -> bool:
			if not is_instance_valid(c) or not is_instance_valid(b): return true
			if e.t < w:
				var a: float = e.t*2.6+i*TAU/n; c.position = b.position+dirv(a)*(2.2+minf(1.4,e.t*2))+Vector3(0,1.6+.3*sin(e.t*3+i),0); c.rotation.y = a*2
				if e.t > w-.45: var P = game.players.get(pid); if P and S.m == null: S.p = c.position; S.y = atan2(P.position.x+P.vel.x*.3-c.position.x,P.position.z+P.vel.z*.3-c.position.z); S.m = mark(LASER,LANE,at(c.position.x,c.position.z),S.y,16,.28); e.n.append(S.m)
				if S.m: mp(S.m,1-(w-e.t)/.45); c.position = S.p
				if game.me and not e.hit and c.position.distance_to(game.me.position+Vector3(0,1,0)) < .9 and e.t > .8: e.hit = true; hurt(e,dmg*.7,"",b.position)
				return false
			if not S.f: S.f = true; e.hit = false; Snd.play("arrow_hit",c.position,-2,.2); fade_out(S.m,.2) if S.m else null
			c.position += dirv(S.y)*17*d; c.position.y = lerpf(c.position.y,game.gy(c.position.x,c.position.z)+1.0,minf(1,d*7)); c.rotate_y(d*20)
			if game.me and not e.hit and Vector2(game.me.position.x-c.position.x,game.me.position.z-c.position.z).length() < .7: e.hit = true; hurt(e,dmg,"",c.position-dirv(S.y)); return true
			return game.world.solid(c.position),[c])
func k_spiral(id: int, arms: int, turns: float, gapt: float, sp: float, T: float, dmg: float, model: String) -> void: # колокола расходятся спиралью
	var b = game.mobs.get(id); if b == null: return
	var o: Vector3 = b.position; var cnt := int(T/gapt)
	for i in cnt: for a in arms: k_dart(id,model,o.x,o.z,a*TAU/arms+turns*TAU*i/cnt,sp,20.0,dmg,i*gapt,.55,1.0)
func k_leap(id: int, up: float, hang: float, h: float, down := .28) -> void: # взлёт и падение: высоту каждый ведёт сам
	add(id,up+hang+down,func(e: Dictionary, _d: float) -> bool:
		var b = game.mobs[id]; var t: float = e.t; b.fly = h*smoothstep(0,up,t) if t < up+hang else h*(1-pow((t-up-hang)/down,2.0)); return false,[],func(_e): if game.mobs.has(id): game.mobs[id].fly = 0.0)
	get_tree().create_timer(up+hang+down+.1).timeout.connect(func(): if game.mobs.has(id): game.mobs[id].fly = 0.0)
func k_hide(id: int, T: float) -> void: # уходит под воду или в туман
	var b = game.mobs.get(id); if b == null: return
	add(id,T,func(e: Dictionary, _d: float) -> bool:
		b.fly = -5.0*smoothstep(0,.6,e.t) if e.t < T-.25 else -5.0*(1-(e.t-T+.25)/.25); if fmod(e.t,.15) < _d and e.t > .6: game.fx.burst(at(b.position.x+randf_range(-.6,.6),b.position.z+randf_range(-.6,.6),.05),Color(.8,.95,.92),5,.07,2.0,.7,2.0)
		return false,[],func(_e): b.fly = 0.0)
	get_tree().create_timer(T+.1).timeout.connect(func(): if game.mobs.has(id): game.mobs[id].fly = 0.0)
func k_soar(id: int, up: float, hang: float, h: float) -> void: # поднялась и держится высоко
	add(id,up+hang+.7,func(e: Dictionary, d: float) -> bool:
		var b = game.mobs[id]
		if not b.has_meta("swp"): b.fly = move_toward(b.fly,h if e.t < up+hang else 0.0,d*h/(up if e.t < up else .6))
		return false,[],func(_e): if game.mobs.has(id): game.mobs[id].fly = 0.0)
	get_tree().create_timer(up+hang+1.0).timeout.connect(func(): if game.mobs.has(id): game.mobs[id].fly = 0.0)
func k_swoopy(id: int, T: float, h: float) -> void: # пролёт: с высоты к земле и снова вверх
	var b = game.mobs.get(id); if b == null: return
	b.set_meta("swp",1); add(id,T,func(e: Dictionary, _d: float) -> bool: var k: float = absf(e.t/T*2-1); b.fly = .3+(h-.3)*k*k; return false,[],func(_e): b.remove_meta("swp"))
	get_tree().create_timer(T+.05).timeout.connect(func(): if game.mobs.has(id) and game.mobs[id].has_meta("swp"): game.mobs[id].remove_meta("swp"))
func k_body(id: int, T: float, r: float, dmg: float) -> void: # само тело опасно, пока несётся
	add(id,T,func(e: Dictionary, d: float) -> bool:
		var b = game.mobs[id]; if fmod(e.t,.12) < d: game.fx.smoke(b.position+Vector3(0,.2,0),Color(.45,.38,.30),.7,3); game.fx.clods(b.position,-dirv(b.yaw)*3+Vector3(0,3,0),3)
		if game.me and not e.hit and Vector2(game.me.position.x-b.position.x,game.me.position.z-b.position.z).length() < r+.35: e.hit = true; if hurt(e,dmg,"",b.position) and game.me.roll_t <= 0: game.me.vel += dirv(b.yaw)*10
		return b.stun > 0)
func k_bump(id: int) -> void: var b = game.mobs.get(id); if b: thud(b.position+dirv(b.yaw)*b.def.r,EARTH,3.0); game.fx.num(b.position+Vector3(0,3.5,0),"ОГЛУШЁН",Color("ffe2a0"),1.2)

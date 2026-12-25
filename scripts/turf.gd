class_name Turf extends Node3D
# Трава и мелочь под ногами. Земля вокруг игрока поделена на клетки 8 на 8 м: видеокарта получает только те, что попали в кадр и где что-то растёт
const C := 8.0
const K := 8
const L := C*K
const R := 27.4 # дальше трава сходит на нет
var w: World
var lay := []          # {n:[клетки], k:вид, m:маска слоёв, thr:порог, on:включён}
var at := PackedInt32Array()
var info := []
var gi: Image
var last := Vector2(1e9,1e9)
func _init(world) -> void:
	w = world; at.resize(K*K*2); at.fill(1<<20); info.resize(K*K)
	gi = (load("res://data/ground.png") as Texture2D).get_image(); if gi.is_compressed(): gi.decompress()
func layer(mesh: String, n56: int, mat: ShaderMaterial, sc: Array = [], thr := .02) -> Dictionary:
	var per := maxi(1,ceili(n56/(56.0*56.0)*C*C)); var V := []; var q := RandomNumberGenerator.new(); q.seed = hash(mesh); var me: Mesh = Lib.mesh(mesh).duplicate()
	for v in 4:
		var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = me; mm.instance_count = per; V.append(mm); w.grass.append(mm)
		for i in per: mm.set_instance_transform(i,Transform3D(Basis(),Vector3(q.randf()*C,0,q.randf()*C)))
	var D := {"n":[],"m":sc,"thr":thr,"on":true,"nm":mesh}
	for i in K*K:
		var g := MultiMeshInstance3D.new(); g.multimesh = V[(i+(i/K)*3)%4 if (i/K)%2 == 0 else (i*3+1)%4]; g.material_override = mat; g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.visible = false; add_child(g); D.n.append(g)
	lay.append(D); return D
func _cell(cx: int, cz: int) -> Dictionary: # что растёт в клетке: высоты и наибольшая густота каждого слоя
	var o := {"lo":1e9,"hi":-1e9,"g":0.0,"s":[Color(0,0,0,0),Color(0,0,0,0),Color(0,0,0,0)]}; var gs := gi.get_width()/2048.0; var gw := gi.get_width()-1
	for i in 5: for j in 5:
		var x := (cx+i*.25)*C; var z := (cz+j*.25)*C; var h := w.h(x,z); o.lo = minf(o.lo,h); o.hi = maxf(o.hi,h); o.g = maxf(o.g,gi.get_pixel(clampi(int((x+1024)*gs),0,gw),clampi(int((z+1024)*gs),0,gw)).a)
		for k in 3: var c := w.layer(k,x,z); var s: Color = o.s[k]; o.s[k] = Color(maxf(s.r,c.r),maxf(s.g,c.g),maxf(s.b,c.b),maxf(s.a,c.a))
	return o
func tick(p: Vector3) -> void:
	var q := Vector2(p.x,p.z)
	if q.distance_squared_to(last) < .36: return
	last = q
	for i in K*K:
		var cx := (i%K)+K*roundi((q.x/C-.5-(i%K))/K); var cz := (i/K)+K*roundi((q.y/C-.5-(i/K))/K); var nu := at[i*2] != cx or at[i*2+1] != cz
		if nu: at[i*2] = cx; at[i*2+1] = cz; info[i] = _cell(cx,cz)
		var o: Dictionary = info[i]; var near := Vector2(clampf(q.x,cx*C,cx*C+C),clampf(q.y,cz*C,cz*C+C)).distance_to(q) < R
		for D in lay:
			var g: MultiMeshInstance3D = D.n[i]; var v: bool = near and D.on
			if v:
				if D.has("fld"): v = o.g > D.thr and _fld(o,D.fld,cx,cz)
				elif D.m.is_empty(): v = o.g > D.thr
				else: v = _sum(o,D.m)*1.35 > D.thr
			if nu: g.position = Vector3(cx*C,0,cz*C); g.custom_aabb = AABB(Vector3(-.8,o.lo-.6,-.8),Vector3(C+1.6,o.hi-o.lo+2.4,C+1.6))
			g.visible = v
static func _sum(o: Dictionary, m: Array) -> float:
	var t := 0.0
	for k in 3:
		var a: Color = o.s[k]; var b: Array = m[k]; t += a.r*b[0]+a.g*b[1]
		if b.size() > 2: t += a.b*b[2]+a.a*b[3]
	return t
func _fld(o: Dictionary, f: float, cx: int, cz: int) -> bool: # есть ли в клетке поле этого сорта; считается один раз
	if not o.has("fl"): o["fl"] = {}
	if o.fl.has(f): return o.fl[f]
	var v := false; var bio := w.biome(cx*C+4,cz*C+4)
	if bio in [1,2]: for i in 5: for j in 5: if w.field_at(f,(cx+i*.25)*C,(cz+j*.25)*C) > -.09: v = true
	o.fl[f] = v; return v

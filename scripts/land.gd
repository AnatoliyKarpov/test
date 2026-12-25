class_name Land extends Node
# Живая земля: пол ровняет под собой грунт, лопата копает и насыпает, трава не растёт сквозь вещи, под кронами и крышами сухо.
const N := 1024
const W := 128.0          # окно карты вокруг героя, метров
const R := 640            # её размер в точках: 20 см на точку
var game; var world
var H0: PackedFloat32Array
var himg: Image; var htex: ImageTexture; var hdirty := false; var redo := {}
var vp: SubViewport; var pen: Node2D; var tex: ImageTexture; var img: Image
var org := Vector2(1e9,1e9); var next := Vector2.ZERO; var dirty := true; var wait := 0; var age := 0.0

func setup(g) -> void:
	game = g; world = g.world; H0 = world.H.duplicate(); if not game.S.has("terr"): game.S["terr"] = {}
	himg = Image.create_from_data(N,N,false,Image.FORMAT_RF,world.H.to_byte_array()); htex = ImageTexture.create_from_image(himg); RenderingServer.global_shader_parameter_set("hmap",htex)
	var k := {}; for q in game.S.terr: k[int(q)] = 1
	for c in game.floors: for o in _around(c): k[o] = 1
	_level(k,false)
	if DisplayServer.get_name() == "headless": return
	vp = SubViewport.new(); vp.size = Vector2i(R,R); vp.disable_3d = true; vp.transparent_bg = false; vp.render_target_update_mode = SubViewport.UPDATE_DISABLED; vp.render_target_clear_mode = SubViewport.CLEAR_MODE_ALWAYS; add_child(vp)
	var bg := ColorRect.new(); bg.color = Color.BLACK; bg.size = Vector2(R,R); vp.add_child(bg)
	pen = Node2D.new(); var m := CanvasItemMaterial.new(); m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD; pen.material = m; vp.add_child(pen); pen.draw.connect(_paint)
	img = Image.create(R,R,false,Image.FORMAT_RGBA8); tex = ImageTexture.create_from_image(img); RenderingServer.global_shader_parameter_set("cmap",tex); RenderingServer.global_shader_parameter_set("cmo",Vector4(1e6,1e6,W,0))

# ---------- высоты ----------
static func cell_i(c: Vector2i) -> int: return (c.y+512)*N+c.x+512
func _around(c: Vector2i) -> Array:
	var o := []; for a in range(-1,2): for b in range(-1,2): o.append(cell_i(c+Vector2i(a,b)))
	return o
func _level(k: Dictionary, vis := true) -> void: # пересчитать точки карты высот: природа + лопата + полы
	for o in k:
		if o < 0 or o >= N*N: continue
		var v: float = H0[o]+game.S.terr.get(str(o),0.0); var c := Vector2i(o%N-512,o/N-512); var lo := 1e9
		for a in range(-1,2): for b in range(-1,2): var f = game.floors.get(c+Vector2i(a,b)); if f != null: lo = minf(lo,f)
		if lo < 1e8: v = minf(v,lo-.07)
		var own = game.floors.get(c); if own != null and H0[o] > .05: v = maxf(v,minf(own-.07,H0[o]+1.3)) if own-.07 <= lo else v
		if absf(world.H[o]-v) < .0005: continue
		world.H[o] = v; himg.set_pixel(o%N,o/N,Color(v,0,0)); hdirty = true
		if vis: redo[Vector2i(floori((c.x*2+1)/World.CH),floori((c.y*2+1)/World.CH))] = 1
func floor_changed(b: Dictionary) -> void:
	var k := {}; for o in _around(Vector2i(floori(b.x/2),floori(b.z/2))): k[o] = 1
	_level(k)
func can_dig(p: Vector3) -> String: # пусто — можно, иначе почему нельзя
	if world.biome(p.x,p.z) == 7 or absf(p.x) > 760 and absf(p.z) > 760: return "Здесь камень, лопата не берёт."
	if world.H[cell_i(Vector2i(floori(p.x/2),floori(p.z/2)))] < -.6: return "Под водой не покопаешь."
	for s in world.statics: if absf(s[1]-p.x) < 9 and absf(s[2]-p.z) < 9 and not game.S.gone.has(s[8] if s.size() > 8 else -1) and not s[0].begins_with("i_"): return "Здесь копать нельзя: рядом старые постройки."
	for k in world.info.poi: var q: Dictionary = world.info.poi[k]; if k.begins_with("circle") and Vector2(q.x-p.x,q.z-p.z).length() < q.r+4: return "Земля здесь не поддаётся."
	if game._bnear(p,1.9).size() > 0: return "Сначала убери постройку."
	return ""
func dig(p: Vector3, d: float, lvl := INF) -> void: # d > 0 насыпать, d < 0 копать; lvl — ровнять к этой высоте
	var u := (p.x+1024.0)/2.0-.5; var v := (p.z+1024.0)/2.0-.5; var k := {}
	for j in range(floori(v)-1,floori(v)+3): for i in range(floori(u)-1,floori(u)+3):
		if i < 1 or j < 1 or i > N-2 or j > N-2: continue
		var w := clampf(1.35-Vector2(i-u,j-v).length()*.75,0,1); if w <= 0: continue
		var o := j*N+i; var t: float = game.S.terr.get(str(o),0.0)
		if lvl != INF: t += clampf(lvl-(H0[o]+t),-.3,.3)*w
		else: t += d*w
		t = clampf(t,-3.2,3.2); if absf(t) < .004: game.S.terr.erase(str(o))
		else: game.S.terr[str(o)] = snappedf(t,.001)
		k[o] = 1
	_level(k); dirty = true

# ---------- где не растёт трава и где сухо ----------
# красный: трава убрана; зелёный: укрыто от дождя
func _c(x: float, z: float) -> Vector2: return (Vector2(x,z)-next)/W*R
func _disc(x: float, z: float, r: float, c: Color) -> void: pen.draw_circle(_c(x,z),r/W*R,c)
func _rect(x: float, z: float, a: Rect2, rot: float, c: Color) -> void:
	var q := PackedVector2Array(); for p in [a.position,Vector2(a.end.x,a.position.y),a.end,Vector2(a.position.x,a.end.y)]: var w: Vector2 = p.rotated(-rot); q.append(_c(x+w.x,z+w.y))
	pen.draw_colored_polygon(q,c)
const CUT := Color(1,0,0)
func _paint() -> void:
	var a := next-Vector2(6,6); var b := next+Vector2(W+6,W+6)
	for gx in range(floori(a.x/4),floori(b.x/4)+1):
		for gz in range(floori(a.y/4),floori(b.y/4)+1):
			for i in world.cells.get(Vector2i(gx,gz),[]):
				if world.dead(i): continue
				var t: String = world.ptype(i); var s: float = world.pscale(i); var x: float = world.px[i*2]; var z: float = world.px[i*2+1]; var pr: float = DB.P[t][3] if DB.P.has(t) else 0.0
				if t.begins_with("tree"):
					_disc(x,z,pr*s*1.25+.12,CUT)
					if not t in ["tree_dead","tree_burn","tree_burn2"]: var cr: float = {"tree_oak":3.1,"tree_willow":3.2,"tree_pine":2.3,"tree_maple":2.7,"tree_fir":2.6,"tree_aspen":1.4}.get(t,2.1)*s; _disc(x,z,cr*1.15,Color(0,.4,0)); _disc(x,z,cr*.85,Color(0,.6,0))
				elif pr > 0.0: _disc(x,z,pr*s*1.02+.10,CUT)
				elif t in ["bones","p_stone"]: _disc(x,z,.22,CUT)
	for c in game.S.get("mow",{}):
		var x := int(c)%2048-1023.5; var z := int(c)/2048-1023.5; if x > a.x and x < b.x and z > a.y and z < b.y: _disc(x+_hs(x,z)*.3-.15,z+_hs(z,x)*.3-.15,.80,Color(0,0,1))
	for o in game.S.get("terr",{}): # вскопано или насыпано: голая рыхлая земля
		var c := int(o); var x := (c%N+.5)*2.0-1024.0; var z := (c/N+.5)*2.0-1024.0; if x < a.x or x > b.x or z < a.y or z > b.y: continue
		var t: float = absf(game.S.terr[o]); if t > .05: _disc(x,z,minf(1.55,.75+t*1.6),Color(1,0,1))
	for i in world.statics.size():
		var s: Array = world.statics[i]; if s[1] < a.x or s[1] > b.x or s[2] < a.y or s[2] > b.y or game.S.gone.has(i): continue
		for q in world.COL.get(s[0],[]): var v := Vector2(q[0],q[1]).rotated(-s[3])*float(s[6]); _disc(s[1]+v.x,s[2]+v.y,q[2]*s[6]+.14,CUT)
		if World.FP.has(s[0]):
			var F: Array = World.FP[s[0]]; var rr := Rect2(-F[0],-F[1],F[0]*2,F[1]*2)
			if F[0] == F[1]: _disc(s[1],s[2],F[0],CUT)
			else: _rect(s[1],s[2],rr,s[3],CUT)
			if F[2] and not game.S.gone.has(i): _rect(s[1],s[2],rr,s[3],Color(0,1,0))
		if s[0] == "r_tent": _disc(s[1],s[2],1.5,CUT); _disc(s[1],s[2],1.4,Color(0,1,0))
	for id in game.S.builds:
		var q: Dictionary = game.S.builds[id]; if q.x < a.x or q.x > b.x or q.z < a.y or q.z > b.y: continue
		var D: Dictionary = DB.B[q.t]
		if D.snap == "cell":
			var c := Rect2(-1.12,-1.12,2.24,2.24)
			_rect(q.x,q.z,c,0,CUT if not Game.B_ROOF.has(q.t) else Color(0,1,0))
		elif D.snap == "edge": _rect(q.x,q.z,Rect2(-1.1,-.26,2.2,.52),q.r*PI/2,CUT)
		elif q.t == "b_campfire": _disc(q.x,q.z,1.0,CUT)
		elif not q.has("on") and not q.t in ["b_boat","b_boat4","b_snare","b_logtrap","b_trap","b_garden"]: var bb: AABB = Lib.mesh(D.m).get_aabb(); _rect(q.x,q.z,Rect2(bb.position.x,bb.position.z,bb.size.x,bb.size.z).grow(.12),q.r*PI/4,CUT)
static func mown(p: Vector3, yaw: float) -> Array: # клетки по метру под одним махом косы
	var o := []; var f := Vector2(sin(yaw),cos(yaw))
	for i in range(floori(p.x)-3,floori(p.x)+4): for j in range(floori(p.z)-3,floori(p.z)+4):
		var v := Vector2(i+.5-p.x,j+.5-p.z); var l := v.length(); if l < 2.5 and (l < .75 or v.normalized().dot(f) > .34): o.append(i+1024+(j+1024)*2048)
	return o
func grassy(c: int) -> bool: # растёт ли в этой клетке трава
	var x := c%2048-1023.5; var z := c/2048-1023.5; if world.h(x,z) < .1 or world.biome(x,z) in [5,6,7] or cut(x,z) > .5: return false
	var L0: Color = world.layer(0,x,z); return L0.r+L0.g+L0.b*.8 > .25
func cut(x: float, z: float) -> float:
	if img == null or org.x > 1e8: return 0.0
	var q := (Vector2(x,z)-org)/W*R; return img.get_pixel(clampi(int(q.x),0,R-1),clampi(int(q.y),0,R-1)).r
func mow(p: Vector3, yaw: float) -> void:
	if not game.S.has("mow"): game.S["mow"] = {}
	for c in mown(p,yaw): if grassy(c): game.S.mow[str(c)] = 1
	dirty = true; age = 1.0
func _process(d: float) -> void:
	if hdirty: hdirty = false; htex.update(himg)
	for c in redo.keys():
		redo.erase(c)
		if world.chunks.has(c): world._drop_chunk(c); world._build_chunk(c)
		break
	if vp == null or game.me == null: return
	age += d
	if wait > 0:
		wait -= 1
		if wait == 0: img = vp.get_texture().get_image(); if img and img.get_format() != Image.FORMAT_RGBA8: img.convert(Image.FORMAT_RGBA8)
		if wait == 0 and img: tex.update(img); org = next; RenderingServer.global_shader_parameter_set("cmo",Vector4(org.x,org.y,W,1))
		return
	var p := Vector2(game.me.position.x,game.me.position.z-8); var far := (p-org-Vector2(W,W)/2).abs(); if maxf(far.x,far.y) > 14.0 or dirty and age > .12:
		dirty = false; age = 0.0; next = (p-Vector2(W,W)/2).snappedf(.2); pen.queue_redraw(); vp.render_target_update_mode = SubViewport.UPDATE_ONCE; wait = 3
func cover(x: float, z: float) -> float: # насколько место укрыто от дождя
	if img == null or org.x > 1e8: return 1.0 if game.roofs.has(Vector2i(floori(x/2),floori(z/2))) else 0.0
	var q := (Vector2(x,z)-org)/W*R; return img.get_pixel(clampi(int(q.x),0,R-1),clampi(int(q.y),0,R-1)).g

# ---------- что под ногой ----------
static func _hs(x: float, y: float) -> float:
	var a := fposmod(x*.1031,1.0); var b := fposmod(y*.1031,1.0); var k := a*(b+33.33)+b*(a+33.33)+a*(a+33.33); a += k; b += k; var c := fposmod(x*.1031,1.0)+k; return fposmod((a+b)*c,1.0)
static func _vn(x: float, y: float) -> float:
	var i := floorf(x); var j := floorf(y); var u := x-i; var v := y-j; u = u*u*(3-2*u); v = v*v*(3-2*v); return lerpf(lerpf(_hs(i,j),_hs(i+1,j),u),lerpf(_hs(i,j+1),_hs(i+1,j+1),u),v)
func pud(x: float, z: float) -> float: # глубина лужи 0..1, как в шейдере земли
	var P: float = game.env.pudl; if P < .01 or world.biome(x,z) in [5,6,7]: return 0.0
	var qx := x+(_vn(x*.47+3.1,z*.47+3.1)-.5)*3.0+(_vn(x*1.31+5.3,z*1.31+5.3)-.5)*.9; var qz := z+(_vn(x*.47+17.7,z*.47+17.7)-.5)*3.0+(_vn(x*1.31+11.9,z*1.31+11.9)-.5)*.9; var ax := qx*.8-qz*.6; var az := qx*.6+qz*.8
	var n := _vn(ax*.27+7.3,az*.27+7.3)*.62+_vn((ax*.36+az*.93)*.71+2.1,(az*.36-ax*.93)*.71+2.1)*.32+_vn(x*2.3,z*2.3)*.06; var lim := .90-.33*P; if n < lim: return 0.0
	var ex := x+(_vn(x*.9+31.0,z*.9+31.0)-.5)*2.4; var ez := z+(_vn(x*.9+57.0,z*.9+57.0)-.5)*2.4; var sl := Vector2(world.h(ex+2,ez)-world.h(ex-2,ez),world.h(ex,ez+2)-world.h(ex,ez-2)).length()*.25
	return smoothstep(lim,lim+.11,n-smoothstep(.05,.30,sl)*.42-smoothstep(0.0,.8,cover(x,z))*.45)
func surf(x: float, z: float) -> String: # какой звук у шага именно здесь
	var c := Vector2i(floori(x/2),floori(z/2))
	if game.lifts.has(c) or game.ramps.has(c): return "step_wood"
	if world.on_pier(x,z) > world.h(x,z)+.1: return "step_wood"
	if game.floors.has(c):
		for id in game._bnear(Vector3(x,0,z),1.5): if game.S.builds[id].t == "b_floor2": return "step_rock"
		return "step_wood"
	var y: float = world.h(x,z); var b: int = world.biome(x,z); if y < .02: return "step_water"
	var iq: String = world.inside(x,z); if iq != "": return World.FP[iq][3]
	if b == 7: return "step_stone"
	if b == 5: return "step_snow"
	if pud(x,z) > .45: return "step_puddle"
	if b in [4,6]: return "step_rock"
	var wet: float = game.env.wet*(1-.9*cover(x,z)); var L0: Color = world.layer(0,x,z); var L1: Color = world.layer(1,x,z); var L2: Color = world.layer(2,x,z); var gr: float = L0.r+L0.g+L0.b*.8; var bare: float = L0.a+L1.r+L2.r
	if L1.g > .5 or world.slope(x,z) > .75: return "step_rock"
	if b == 3: return "step_mud" if bare > gr*.6 or wet > .5 else "step_wet"
	if gr > bare*1.1 and not (y < 1.0 and b == 1): return "step_wet" if wet > .32 else "step_grass"
	return "step_mud" if wet > .5 and y > 1.0 else "step_dirt"

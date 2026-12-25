class_name World extends Node3D
# Остров: высоты, биомы, ресурсы, места, коллизии. Рисуется чанками вокруг камеры.
const N := 1024
const HALF := 1024.0
const CH := 32.0
var H: PackedFloat32Array
var Bm: PackedByteArray
var info := {}
var types: Array = []
var pt: PackedByteArray      # тип ресурса
var px: PackedFloat32Array   # x,z парами
var pc := 0
var cells := {}              # 4 м -> PackedInt32Array ресурсов
var scol := {}               # 4 м -> [Vector3(x,z,r)...] статичные преграды
var chunk_props := {}        # чанк -> PackedInt32Array
var chunk_stat := {}
var chunks := {}
var statics: Array = []
var game
var terr: MeshInstance3D
var water: MeshInstance3D
var inst_of := {}            # idx -> [MultiMesh, i, xf]
var hide_st := {}
const BN := ["Море","Луга","Тёмный лес","Топь","Выжженная земля","Белый предел","Чаша","Под землёй"]

func _init() -> void:
	var f := FileAccess.open("res://data/world.bin", FileAccess.READ)
	H = f.get_buffer(N*N*4).to_float32_array(); Bm = f.get_buffer(N*N)
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/world.json")); types = info.types; statics = info.st.duplicate(true); for q in statics: if q.size() > 5 and q[4] == "scroll" and DB.SPLIT.has(q[5]): q[5] = "b_%d" % DB.SPLIT[q[5]]
	pass
	f = FileAccess.open("res://data/props.bin", FileAccess.READ); pc = f.get_32(); pt = f.get_buffer(pc); px = f.get_buffer(pc*8).to_float32_array()
	for i in pc:
		var x := px[i*2]; var z := px[i*2+1]; var k := Vector2i(floori(x/4.0), floori(z/4.0))
		if not cells.has(k): cells[k] = PackedInt32Array()
		cells[k].append(i)
		var c := Vector2i(floori(x/CH), floori(z/CH))
		if not chunk_props.has(c): chunk_props[c] = PackedInt32Array()
		chunk_props[c].append(i)
	COL = JSON.parse_string(FileAccess.get_file_as_string("res://data/cols.json"))
	for i in statics.size():
		var s: Array = statics[i]; var c := Vector2i(floori(s[1]/CH), floori(s[2]/CH))
		if not chunk_stat.has(c): chunk_stat[c] = []
		chunk_stat[c].append(i); s.resize(maxi(s.size(),8)); s.append(i); _static_cols(s)
		if FP.has(s[0]): ruins.append(i)
		if s[0] == "pier": pier = Vector2(s[1],s[2]); pier_r = s[3]; pier_y = h(s[1],s[2])

var COL := {}              # контуры предметов, снятые с моделей (tools/cols.py)
func _static_cols(s: Array) -> void:
	var a: Array = COL.get(s[0],[]); var si := statics.find(s) if s.size() < 9 else int(s[8])
	for q in a:
		var v := Vector2(q[0], q[1]).rotated(-s[3]) * float(s[6]); var p := Vector3(s[1]+v.x, s[2]+v.y, q[2]*s[6])
		for gx in range(floori((p.x-p.z)/4), floori((p.x+p.z)/4)+1):
			for gz in range(floori((p.y-p.z)/4), floori((p.y+p.z)/4)+1):
				var k := Vector2i(gx, gz)
				if not scol.has(k): scol[k] = []
				scol[k].append([p,si])

var pier := Vector2(1e6,1e6) # мостки рыбака: по ним ходят
var pier_r := 0.0
var pier_y := 0.0
func on_pier(x: float, z: float) -> float:
	var v := Vector2(x-pier.x,z-pier.y).rotated(pier_r); if absf(v.x) > 1.0 or v.y < -2.1 or v.y > 7.3: return -9.0
	return pier_y+.815 if v.y > -.75 else lerpf(h(x,z),pier_y+.815,clampf((v.y+2.1)/1.35,0,1))
func h(x: float, z: float) -> float:
	var u := clampf((x+HALF)/2.0-.5, 0, N-2); var v := clampf((z+HALF)/2.0-.5, 0, N-2); var i := int(u); var j := int(v); var a := u-i; var b := v-j; var o := j*N+i
	return lerpf(lerpf(H[o], H[o+1], a), lerpf(H[o+N], H[o+N+1], a), b)
func slope(x: float, z: float) -> float: return Vector2(h(x+1,z)-h(x-1,z),h(x,z+1)-h(x,z-1)).length()*.5
var gim: Image
func grass_at(x: float, z: float) -> float:
	if gim == null: gim = load("res://data/ground.png").get_image(); if gim.is_compressed(): gim.decompress()
	return gim.get_pixel(clampi(int((x+HALF)/2),0,N-1),clampi(int((z+HALF)/2),0,N-1)).a
const STEEP := 1.22
# Подъём: на отвес не забраться, вдоль стены скользим, вниз можно всегда
func climb(o: Vector3, n: Vector3) -> Vector3:
	if game and (game.lifts.size()+game.ramps.size() > 0 and (game.lifts.has(Vector2i(floori(n.x/2),floori(n.z/2))) or game.ramps.has(Vector2i(floori(n.x/2),floori(n.z/2))) or game.lifts.has(Vector2i(floori(o.x/2),floori(o.z/2))) or game.ramps.has(Vector2i(floori(o.x/2),floori(o.z/2)))) or game.floors.has(Vector2i(floori(n.x/2),floori(n.z/2))) or game.floors.has(Vector2i(floori(o.x/2),floori(o.z/2)))): return n
	var v := Vector2(n.x-o.x,n.z-o.z); var l := v.length(); if l < .0001: return n
	for k in 2:
		var u := v/l; var px_ := o.x+u.x*(l+.35); var pz := o.z+u.y*(l+.35); var up := (h(px_,pz)-h(o.x,o.z))/(l+.35)
		var g := Vector2(h(px_+.6,pz)-h(px_-.6,pz),h(px_,pz+.6)-h(px_,pz-.6)); var G := g.length()/1.2
		if up < STEEP and (G < STEEP or up < .12): # на отвес нельзя и боком: вдоль стены можно, но она сталкивает вниз
			if G >= STEEP: g = g.normalized()*l*.35; return Vector3(o.x+v.x-g.x,n.y,o.z+v.y-g.y)
			return Vector3(o.x+v.x,n.y,o.z+v.y)
		if G < .001: return o
		g = g.normalized(); v -= g*maxf(0,v.dot(g)); v *= .85; l = v.length(); if l < .0001: return o
	return o
func biome(x: float, z: float) -> int:
	return Bm[clampi(int((z+HALF)/2), 0, N-1)*N + clampi(int((x+HALF)/2), 0, N-1)]
func ptype(i: int) -> String: return types[pt[i]]
func ppos(i: int) -> Vector3: var x := px[i*2]; var z := px[i*2+1]; return Vector3(x, h(x,z), z)
func pscale(i: int) -> float: return .85 + .4*fposmod(sin(i*12.9898)*43758.5, 1.0)
func prot(i: int) -> float: return fposmod(sin(i*78.233)*43758.5, 1.0)*TAU
var skip := {} # чего в сцене меню нет
func dead(i: int) -> bool: return skip.has(i) or game != null and game.S.dead.has(i) or i%20 == 7 and types[pt[i]] == "ore_copper"

func setup_visual() -> void:
	var img := Image.create_from_data(N, N, false, Image.FORMAT_RF, H.to_byte_array())
	RenderingServer.global_shader_parameter_set("hmap", ImageTexture.create_from_image(img))
	RenderingServer.global_shader_parameter_set("gmap", load("res://data/ground.png"))
	for i in 3: var sm_ := Image.new(); sm_.load_png_from_buffer(FileAccess.get_file_as_bytes("res://tex/splat%d.dat" % i)); RenderingServer.global_shader_parameter_set("spl%d" % i, ImageTexture.create_from_image(sm_)); spi.append(sm_)
	terr = MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(192,192); pm.subdivide_width = 95; pm.subdivide_depth = 95; terr.mesh = pm; terr.custom_aabb = AABB(Vector3(-96,-10,-96), Vector3(192,60,192))
	var tm := ShaderMaterial.new(); tm.shader = load("res://shaders/terrain.gdshader"); terr.material_override = tm; terr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(terr)
	tsh = MeshInstance3D.new(); tsh.mesh = pm; tsh.custom_aabb = terr.custom_aabb; var ts := ShaderMaterial.new(); ts.shader = load("res://shaders/terrshadow.gdshader"); tsh.material_override = ts; tsh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; terr.add_child(tsh) # тень земли считает дешёвая копия
	water = MeshInstance3D.new(); var wm := PlaneMesh.new(); wm.size = Vector2(240,240); water.mesh = wm; var wt := ShaderMaterial.new(); wt.shader = load("res://shaders/water.gdshader"); water.material_override = wt; water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(water)
	RenderingServer.global_shader_parameter_set("slmap", load("res://data/slope.png")); RenderingServer.global_shader_parameter_set("seam", load("res://data/sea.png")); RenderingServer.global_shader_parameter_set("ntex", load("res://data/noise.png")); turf = Turf.new(self); add_child(turf)
	_grass("g_meadow", 24000, 0.0, false, Color.WHITE); _grass("g_moss", 12000, .02, false, Color.WHITE); _grass("g_blade", 13000, .0, false, Color.WHITE); _grass("g_blade2", 5000, .03, false, Color.WHITE); _grass("fern", 200, .25, false, Color.WHITE)
	_grass("flower1", 320, .5, true, Color(.1,.2,.3)); _grass("flower2", 320, .5, true, Color(.7,.5,.1)); _grass("flower3", 240, .5, true, Color(.4,.9,.2))
	for q in [["fl_poppy",2.1,1.0],["fl_lupin",12.7,1.05],["fl_corn",23.9,1.0],["fl_daisy",37.3,1.0],["fl_butter",49.1,1.0]]: _field(q[0],q[1],q[2])
	# [модель, сколько, порог, слои трава/мох/хвоя/тропа, песок/скала/снег/зола, грязь/лёд, размер пятна, качание, мин, макс]
	for q in [["sc_leaf",900,.25,[.1,.5,1,.15],[0,0,0,0],[.3,0],.13,0,.8,1.4],["sc_twig",520,.3,[0,.5,1,.2],[0,.2,0,.5],[.5,0],.1,0,.7,1.3],["sc_peb",430,.25,[0,.1,.2,1],[.55,.9,.1,.5],[.2,.2],.17,0,.6,1.5],["sc_dry",620,.38,[.9,.1,0,.25],[.4,0,0,0],[.2,0],.07,.9,.7,1.15],["sc_broad",460,.4,[.7,.8,.2,0],[0,0,0,0],[.3,0],.12,.5,.7,1.3],["sc_clover",620,.42,[1,.5,0,0],[0,0,0,0],[0,0],.1,.3,.8,1.3],["sc_heath",360,.4,[.35,.5,.4,0],[0,.12,0,0],[0,0],.06,.4,.8,1.5],["sc_ash",900,.3,[0,0,0,.3],[0,0,0,1],[0,0],.12,0,.7,1.7],["sc_frost",620,.5,[0,0,0,0],[0,0,1,0],[0,0],.1,.7,.7,1.3],["sc_ice",420,.4,[0,0,0,0],[0,0,.15,0],[0,1],.12,0,.7,1.7],["sc_lily",260,.2,[0,0,0,0],[0,0,0,0],[1,0],.13,0,.8,1.3]]: _scatter(q)
func _scatter(q: Array) -> void:
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/scatter.gdshader"); var v := {"thr":q[2],"m0":Vector4(q[3][0],q[3][1],q[3][2],q[3][3]),"m1":Vector4(q[4][0],q[4][1],q[4][2],q[4][3]),"m2":Vector4(q[5][0],q[5][1],0,0),"patch_":q[6],"sway":q[7],"szr":Vector2(q[8],q[9]),"sd":float(hash(q[0])%97),"onwater":1.0 if q[0] == "sc_lily" else 0.0}
	for k in v: sm.set_shader_parameter(k,v[k])
	turf.layer(q[0],q[1],sm,[q[3],q[4],q[5]],q[2])
var turf: Turf
var tsh: MeshInstance3D
var spi: Array[Image] = [] # слои земли: трава, мох, хвоя, тропа / песок, скала, снег, зола / грязь, лёд
func layer(k: int, x: float, z: float) -> Color:
	if spi.size() <= k: return Color(1,0,0,0)
	var im := spi[k]; var w := im.get_width(); return im.get_pixel(clampi(int((x+HALF)/2048.0*w),0,w-1),clampi(int((z+HALF)/2048.0*w),0,w-1))
func _grass(m: String, n: int, thr: float, fl: bool, fc: Color) -> void:
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/tuft.gdshader" if m in ["g_meadow","g_moss"] else "res://shaders/grass.gdshader"); sm.set_shader_parameter("thr", thr); sm.set_shader_parameter("tall", 1.25 if m in ["g_meadow","g_blade"] else 1.0); sm.set_shader_parameter("geo", 1.0 if m.begins_with("g_blade") else 0.0); sm.set_shader_parameter("flower", fl or m == "fern"); sm.set_shader_parameter("fc", Vector3(fc.r,fc.g,fc.b)); turf.layer(m,n,sm)
var grass := []
var nimg: Image
func nt(x: float, z: float) -> float: # тот же шум, что в шейдере травы
	if nimg == null: nimg = (load("res://data/noise.png") as Texture2D).get_image(); if nimg.is_compressed(): nimg.decompress()
	var u := fposmod(x/64.0,1.0)*nimg.get_width()-.5; var v := fposmod(z/64.0,1.0)*nimg.get_height()-.5; var i := floori(u); var j := floori(v); var W := nimg.get_width(); var H_ := nimg.get_height(); u -= i; v -= j
	return lerpf(lerpf(nimg.get_pixel(posmod(i,W),posmod(j,H_)).r,nimg.get_pixel(posmod(i+1,W),posmod(j,H_)).r,u),lerpf(nimg.get_pixel(posmod(i,W),posmod(j+1,H_)).r,nimg.get_pixel(posmod(i+1,W),posmod(j+1,H_)).r,u),v)
func field_at(f: float, x: float, z: float) -> float: return nt(x*.030+f,z*.030+f*1.7)-.85 # больше нуля: здесь поле этого сорта
func _field(m: String, f: float, t: float) -> void: # поле цветов
	var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/grass.gdshader"); sm.set_shader_parameter("thr",.10); sm.set_shader_parameter("tall",t); sm.set_shader_parameter("flower",true); sm.set_shader_parameter("field",f); turf.layer(m,8000,sm,[],.10)["fld"] = f
func grass_q(k: float) -> void: for m in grass: m.visible_instance_count = int(m.instance_count*k)

func update_view(p: Vector3) -> void:
	if terr == null: return
	_roofs(p)
	# вершины сетки попадают точно в центры ячеек карты высот
	terr.position = Vector3(roundf(p.x/2)*2+1, 0, roundf((p.z-10)/2)*2+1); water.position = Vector3(p.x, 0, p.z-10)
	var bio := biome(p.x, p.z); var mt: ShaderMaterial = water.material_override; var mk := lerpf(mt.get_shader_parameter("murk") if mt.get_shader_parameter("murk") != null else 0.0, 1.0 if bio == 3 else 0.0, .02); mt.set_shader_parameter("murk", mk)
	turf.tick(p)
	var made := 0
	for cx in range(floori((p.x-66)/CH), floori((p.x+66)/CH)+1):
		for cz in range(floori((p.z-78)/CH), floori((p.z+(52 if game == null or game.cyaw == 0.0 else 78))/CH)+1):
			var c := Vector2i(cx, cz)
			if not chunks.has(c) and (made < 2 or p.distance_to(Vector3(cx*CH+CH/2, p.y, cz*CH+CH/2)) < 45): _build_chunk(c); made += 1
	for c in chunks.keys():
		if absf(c.x*CH+CH/2-p.x) > 90 or absf(c.y*CH+CH/2-p.z) > 100: _drop_chunk(c)

func _drop_chunk(c: Vector2i) -> void:
	chunks[c].queue_free(); chunks.erase(c)
	if chunk_props.has(c):
		for i in chunk_props[c]: inst_of.erase(i)
	if chunk_stat.has(c):
		for i in chunk_stat[c]: hide_st.erase(i)

func xf(i: int) -> Transform3D:
	var p := ppos(i); var s := pscale(i); var t := ptype(i); p.y -= .04; var a := fposmod(sin(i*45.164)*43758.5,1.0)-.5; var b := fposmod(sin(i*94.673)*43758.5,1.0)-.5
	if t.begins_with("ore_"): return Transform3D(Basis(Vector3.UP,prot(i)).scaled(Vector3(s*(1+a*.22),s*(1+b*.34),s*(1-a*.22))),p) # жилы: пониже, повыше, пошире
	if t.begins_with("tree"): return Transform3D(Basis(Vector3(a,0,b).normalized(),absf(a)*.075)*Basis(Vector3.UP,prot(i)).scaled(Vector3(s,s*(1+b*.22),s)),p) # чуть наклонены, разной стройности
	if t.begins_with("rock") or t.begins_with("bush") or t.begins_with("mush"): return Transform3D(Basis(Vector3.UP,prot(i)).scaled(Vector3(s*(1+a*.24),s*(1+b*.26),s*(1-a*.24))),p)
	return Transform3D(Basis(Vector3.UP, prot(i)).scaled(Vector3(s,s,s)), p)
func kindv(t: String, i: int) -> String: # у каждого предмета несколько обликов: какой, решает его номер, поэтому у всех игроков одинаково
	var n: int = VARS.get(t,1)
	if n < 2: return t
	var k := int(fposmod(sin(i*37.719)*43758.5,1.0)*n)+1; return t if k == 1 else "%s_v%d" % [t,k]
func tint(i: int) -> Color: # и свой оттенок
	var a := fposmod(sin(i*63.117)*43758.5,1.0); var b := fposmod(sin(i*17.531)*43758.5,1.0); var l := .86+.26*a; return Color(l*(1+.10*(b-.5)),l,l*(1-.10*(b-.5)))
const VARS := {"ore_star":4,"ore_tin":4,"tree_fir":2,"ore_iron":4,"stump":3,"ore_crystal":4,"log_fallen":5,"ore_copper":4,"tree_birch":2,"rock1":3,"tree_dead":2,"tree_spruce":2,"mushroom_blue":2,"tree_snow":2,"tree_oak":2,"rock2":2,"tree_pine":2,"mushroom":2}

func _build_chunk(c: Vector2i) -> void:
	var n := Node3D.new(); add_child(n); chunks[c] = n; var by := {}
	if chunk_props.has(c):
		for i in chunk_props[c]:
			if not by.has(pt[i]): by[pt[i]] = PackedInt32Array()
			by[pt[i]].append(i)
	var by2 := {}
	for t in by:
		if types[t] == "none": continue
		for i in by[t]: var kn := kindv(types[t],i); if not by2.has(kn): by2[kn] = [types[t],PackedInt32Array()]
		for i in by[t]: by2[kindv(types[t],i)][1].append(i)
	for nk in by2:
		var nm: String = by2[nk][0]; var ids: PackedInt32Array = by2[nk][1]; var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.use_colors = true; mm.mesh = Lib.mesh(nk); mm.instance_count = ids.size(); var k := 0
		for i in ids:
			var x := xf(i); mm.set_instance_transform(k, Transform3D(Basis().scaled(Vector3.ZERO), x.origin) if dead(i) else x); mm.set_instance_color(k,tint(i)); inst_of[i] = [mm, k, x]; k += 1
		var g := MultiMeshInstance3D.new(); g.multimesh = mm
		if nm.begins_with("p_") or nm in ["mushroom","herb","kelp"]: g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_child(g)
		if nm in ["glowshroom","crystal_big"] and absf(c.x*CH+CH/2) > 760 and absf(c.y*CH+CH/2) > 760:
			for i in ids: var l := OmniLight3D.new(); l.light_color = Color("5fe8c8") if nm == "glowshroom" else Color("6ff0e0"); l.light_energy = 1.1; l.omni_range = 4.6; l.position = ppos(i)+Vector3(0,.8,0); l.distance_fade_enabled = true; l.distance_fade_begin = 26; n.add_child(l)
	if chunk_stat.has(c):
		for i in chunk_stat[c]: _make_static(i, n)

# руины с полом: [полуширина, полуглубина, крыша, звук шага]
const FP := {"q_house":[3.6,2.8,true,"step_wood"],"q_burnt":[3.1,2.5,false,"step_wood"],"q_lab":[4.0,2.7,true,"step_rock"],"q_chapel":[3.1,4.2,false,"step_rock"],"q_tower":[2.6,2.6,false,"step_rock"],"q_mill":[2.55,2.55,false,"step_rock"],"q_barn":[3.0,3.7,true,"step_dirt"],"q_tomb":[1.0,3.6,true,"step_rock"]}
var ruins := [] # номера таких руин
var rf := {}    # крыши, что прячутся, когда зашёл внутрь
func inside(x: float, z: float) -> String: # в какой руине эта точка
	for i in ruins:
		var s: Array = statics[i]; if absf(s[1]-x) > 5 or absf(s[2]-z) > 5: continue
		var v := Vector2(x-s[1],z-s[2]).rotated(s[3]); var F: Array = FP[s[0]]
		if absf(v.x) < F[0] and absf(v.y) < F[1] and (F[0] != F[1] or v.length() < F[0]) and not (game and game.S.gone.has(i)): return s[0]
	return ""
func indoor(p: Vector3) -> bool: var q := inside(p.x,p.z); return q != "" and FP[q][2]
func _roofs(p: Vector3) -> void:
	for i in rf.keys():
		var n = rf[i]; if not is_instance_valid(n): rf.erase(i); continue
		var s: Array = statics[i]; var v := Vector2(p.x-s[1],p.z-s[2]).rotated(s[3]); var F: Array = FP[s[0]]; n.visible = not (absf(v.x) < F[0]+.2 and absf(v.y) < F[1]+.2)
func _make_static(i: int, n: Node3D) -> void:
	var s: Array = statics[i]
	if s[0] in ["altar","npc"] or game and game.S.gone.has(i): return
	if game and _st_hidden(i): return
	var m := Lib.inst(kindv(s[0],i), "low" if s[0].begins_with("i_") else "*"); m.position = Vector3(s[1], h(s[1],s[2])+s[7], s[2]); m.rotation.y = s[3]; m.scale = Vector3.ONE*s[6]; n.add_child(m); hide_st[i] = m
	if s[0] in ["q_house","q_lab"]: var ro := Lib.inst(s[0]+"_roof"); m.add_child(ro); rf[i] = ro
	if s[0] in ["q_house","q_lab","q_dome","q_mill"]: var ql := OmniLight3D.new(); ql.light_color = Color("ff9a52") if s[0] == "q_house" else Color("ffd9a0") if s[0] == "q_mill" else Color("7ff0dc"); ql.light_energy = 1.7; ql.omni_range = 7.0; ql.position = {"q_house":Vector3(-2.0,1.5,-.2),"q_lab":Vector3(1.6,1.7,-1.2),"q_dome":Vector3(0,2.0,-1.0),"q_mill":Vector3(0,1.8,0)}[s[0]]; ql.light_volumetric_fog_energy = .6; ql.distance_fade_enabled = true; ql.distance_fade_begin = 40; m.add_child(ql)
	var L = {"r_rune":["ffb45a",2.2,4.0,1.4],"b_waystone":["7fd8ff",2.0,5.0,1.6],"s_lamp":["ffdca0",3.0,9.0,3.9],"s_term":["7ff5b0",1.2,3.5,1.3],"s_reactor":["5ff0dd",5.0,14.0,3.0],"crystal_big":["5ff0dd",2.4,8.0,1.6],"r_circle":["ffb45a",1.6,5.0,1.0],"b_campfire":["ff9a4a",2.0,8.0,.8],"b_torch":["ffa04a",1.8,7.0,1.9],"s_tank":["6ff0e0",1.6,5.0,1.5],"glowshroom":["6ff0d0",1.0,4.0,.5],"i_radio":["ff7a4a",1.0,3.0,.5]}.get(s[0], [])
	if L.size():
		var l := OmniLight3D.new(); l.light_color = Color(L[0]); l.light_energy = L[1]; l.omni_range = L[2]; l.position.y = L[3]/s[6]; l.omni_attenuation = 1.3; l.light_volumetric_fog_energy = 1.5; m.add_child(l); Game.own_light(l,m); if s[0] in ["b_campfire","s_lamp","s_reactor","crystal_big","b_waystone"]: l.add_to_group("fire")
		if s[0] == "s_lamp": l.position.z = 1.0; l.set_script(load("res://scripts/flick.gd"))
		if s[0] == "b_campfire": var fr := Lib.inst("fx_fire"); m.add_child(fr); Lib.sparks(fr)
	if s[0] == "rope_exit": var sp := SpotLight3D.new(); sp.position.y = 9; sp.rotation_degrees.x = -90; sp.spot_range = 13; sp.spot_angle = 24; sp.light_energy = 9.0*(1.05-(game.night() if game else 0.0)); sp.light_color = Color("dfe8ff"); sp.light_volumetric_fog_energy = 9; m.add_child(sp)
	if s[0] == "b_garden": var gl := SpotLight3D.new(); gl.position.y = 9.5; gl.rotation_degrees = Vector3(-86,30,0); gl.spot_range = 14; gl.spot_angle = 30; gl.light_energy = 16.0; gl.light_color = Color("fff0cc"); gl.light_volumetric_fog_energy = 10; m.add_child(gl); var gf := OmniLight3D.new(); gf.position.y = 1.5; gf.omni_range = 11; gf.light_energy = 1.3; gf.light_color = Color("ffe6b8"); m.add_child(gf)
	if s[4] == "gift" and s[5] == "t_box" and game: game._loopsnd(m,"musicbox")
	if s[0] == "beacon" and game and game.S.flags.has("beac"+s[5]): _beacon(m)
	if s[4] in ["scroll","tape4"] or s[0] in ["i_tape","i_note","i_photo"]: var g := OmniLight3D.new(); g.light_color = Color("ffe2a0"); g.light_energy = 1.2; g.omni_range = 2.2; g.position.y = .6; m.add_child(g)

func _beacon(m: Node3D) -> void:
	var fr := Lib.inst("fx_fire"); fr.scale = Vector3.ONE*1.8; fr.position.y = 1.7; var hold := Node3D.new(); hold.position.y = 1.7; hold.scale = Vector3.ONE*1.9; m.add_child(hold); fr.position = Vector3.ZERO; fr.scale = Vector3.ONE; hold.add_child(fr); fr.set_script(load("res://scripts/flick.gd")); game._light(m,"ffa24a",5.0,20,2.8); game._loopsnd(m,"fire")
func _st_hidden(i: int) -> bool:
	var s: Array = statics[i]
	if s[4] == "scroll" and game.S.recipes.has(s[5]) or s[4] == "scroll" and game.S.kb.has(s[5]): return true
	if s[0] == "bag" and game.S.boxes.has("s%d" % i) and game.S.boxes["s%d" % i].all(func(x): return x == null): return true
	if s[4] == "gift" and game.S.flags.has("gift_"+s[5]): return true
	if s[4] == "radio" and game.S.flags.has("radio"): return true
	if s[4] == "tape4" and not game.S.flags.has("boss3"): return true
	if s[4] == "tape4" and game.S.flags.has("tape"): return true
	return false
func refresh_static(i: int) -> void:
	var c := Vector2i(floori(statics[i][1]/CH), floori(statics[i][2]/CH))
	if hide_st.has(i): hide_st[i].queue_free(); hide_st.erase(i)
	if chunks.has(c): _make_static(i, chunks[c])
func set_prop(i: int, alive: bool) -> void:
	if inst_of.has(i): var q: Array = inst_of[i]; q[0].set_instance_transform(q[1], q[2] if alive else Transform3D(Basis().scaled(Vector3.ZERO), q[2].origin))
func shake(i: int) -> void:
	if not inst_of.has(i): return
	var q: Array = inst_of[i]; var tw := create_tween()
	tw.tween_method(func(t: float): if not dead(i) and inst_of.has(i): q[0].set_instance_transform(q[1], q[2]*Transform3D(Basis(Vector3(1,0,.4).normalized(), sin(t*26)*.035*(1-t)), Vector3.ZERO)), 0.0, 1.0, .35)

# выталкивание круга из преград
func push(p: Vector3, r: float) -> Vector3:
	for gx in range(floori((p.x-r-2)/4), floori((p.x+r+2)/4)+1):
		for gz in range(floori((p.z-r-2)/4), floori((p.z+r+2)/4)+1):
			var k := Vector2i(gx, gz)
			if cells.has(k):
				for i in cells[k]:
					var t: String = types[pt[i]]
					if not DB.P.has(t): continue
					var pr: float = DB.P[t][3]
					if pr <= 0.0 or dead(i): continue
					var dx := p.x-px[i*2]; var dz := p.z-px[i*2+1]; var R := pr*pscale(i)+r; var d2 := dx*dx+dz*dz
					if d2 < R*R and d2 > .0001: var d := sqrt(d2); p.x += dx/d*(R-d); p.z += dz/d*(R-d)
			if scol.has(k):
				for e in scol[k]:
					if game and game.S.gone.has(e[1]): continue
					var q: Vector3 = e[0]; var dx := p.x-q.x; var dz := p.z-q.y; var R := q.z+r; var d2 := dx*dx+dz*dz
					if d2 < R*R and d2 > .0001: var d := sqrt(d2); p.x += dx/d*(R-d); p.z += dz/d*(R-d)
	return p
func solid(p: Vector3) -> bool: # твёрдый предмет в этой точке
	var k := Vector2i(floori(p.x/4),floori(p.z/4))
	for e in scol.get(k,[]): if Vector2(p.x-e[0].x,p.z-e[0].y).length() < e[0].z and not (game and game.S.gone.has(e[1])): return true
	return false
func gy_deep(p: Vector3) -> bool: return h(p.x,p.z) < -.9
# под землёй стена есть стена: выше порога не подняться ни шагом, ни перекатом
const CAVE_TOP := 4.25
func cave_clip(o: Vector3, n: Vector3) -> Vector3:
	if absf(n.x) < 780 or absf(n.z) < 780 or biome(o.x,o.z) != 7: return n
	var hn := h(n.x,n.z); if hn < CAVE_TOP or hn <= h(o.x,o.z)-.001: return n
	var a := Vector3(n.x,n.y,o.z); if h(a.x,a.z) < CAVE_TOP: return a
	a = Vector3(o.x,n.y,n.z); if h(a.x,a.z) < CAVE_TOP: return a
	return Vector3(o.x,n.y,o.z)
func near_props(p: Vector3, r: float) -> PackedInt32Array:
	var o := PackedInt32Array()
	for gx in range(floori((p.x-r)/4), floori((p.x+r)/4)+1):
		for gz in range(floori((p.z-r)/4), floori((p.z+r)/4)+1):
			var k := Vector2i(gx, gz)
			if cells.has(k):
				for i in cells[k]:
					if not dead(i) and Vector2(px[i*2]-p.x, px[i*2+1]-p.z).length() < r: o.append(i)
	return o
func near_static(p: Vector3, r: float) -> int:
	var best := -1; var bd := r; var c0 := Vector2i(floori(p.x/CH), floori(p.z/CH))
	for a in range(-1,2):
		for b in range(-1,2):
			for i in chunk_stat.get(c0+Vector2i(a,b), []):
				var s: Array = statics[i]
				if s[4] == "" or game and game.S.gone.has(i) or _st_hidden(i): continue
				var d := Vector2(s[1]-p.x, s[2]-p.z).length() - (1.6 if s[4] in ["altar","bell","gate","cave"] else 0.0)
				if d < bd: bd = d; best = i
	return best

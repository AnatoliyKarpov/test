class_name Fire extends Node3D
# Огонь: пожар по траве, костры под дождём, молния в дерево, укрытие под кроной
var game
var cells := {}            # Vector2i(2 м) -> [осталось, прошло, очаг]
var nodes := {}
var img := Image.create(1024,1024,false,Image.FORMAT_RG8)
var tex: ImageTexture
var dirt := false
var tdirt := 0.0
var tk := 0.0
var regrow := 0.0
var trees := {}            # горящее дерево -> узел
var risk_t := -1e9
const REACH := 6.6

func setup(g) -> void:
	game = g; tex = ImageTexture.create_from_image(img); RenderingServer.global_shader_parameter_set("bmap",tex); _repaint()
func _key(p: Vector3) -> Vector2i: return Vector2i(floori(p.x/2),floori(p.z/2))
func at(p: Vector3) -> bool: return cells.has(_key(p)) and cells[_key(p)][1] > .4
func near(p: Vector3, r: float) -> bool:
	if cells.is_empty(): return false
	var c := _key(p); var n := int(ceilf(r/2))
	for x in range(-n,n+1): for y in range(-n,n+1): if cells.has(c+Vector2i(x,y)): return true
	return false
func near_pos(p: Vector3) -> Vector3:
	var b := Vector3.INF; for k in cells: var q := Vector3(k.x*2+1,0,k.y*2+1); if b == Vector3.INF or Vector2(q.x-p.x,q.z-p.z).length() < Vector2(b.x-p.x,b.z-p.z).length(): b = q
	return b if b != Vector3.INF else p
func dry() -> float: return clampf(1.0-game.env.rain*1.5-game.env.wet*.8,0,1)
func can(k: Vector2i) -> bool: # есть чему гореть
	var x := k.x*2+1.0; var z := k.y*2+1.0; var w = game.world
	return not cells.has(k) and not game.S.burnt.has("%d,%d" % [k.x,k.y]) and w.h(x,z) > .15 and w.biome(x,z) in [1,2,3] and w.grass_at(x,z) > .28 and w.slope(x,z) < 1.1 and not game.floors.has(k) and game._bnear(Vector3(x,0,z),2.6).is_empty()
func ignite(p: Vector3, n := 3) -> void: # только хост
	var L := []; var c := _key(p); for q in [Vector2i.ZERO,Vector2i(1,0),Vector2i(0,1),Vector2i(-1,0),Vector2i(0,-1)]: if can(c+q) and L.size() < n: L.append([c.x+q.x,c.y+q.y,c.x,c.y])
	if L.size(): Net.all("burn",[L])
func on_burn(L: Array) -> void:
	for q in L:
		var k := Vector2i(int(q[0]),int(q[1])); if cells.has(k): continue
		var t := 7.0+fposmod(sin(k.x*12.9+k.y*78.2)*437.5,1.0)*5.0; cells[k] = [t,0.0,Vector2i(int(q[2]),int(q[3]))]
		var p := Vector3(k.x*2+1,0,k.y*2+1); p.y = game.world.h(p.x,p.z); var n := Node3D.new(); add_child(n); n.position = p
		for i in 3: var f := Lib.inst("fx_fire"); f.set_script(load("res://scripts/flick.gd")); var h := Node3D.new(); var a := i*2.1+k.x; h.position = Vector3(cos(a)*.6,0,sin(a)*.6); h.position.y = game.world.h(p.x+h.position.x,p.z+h.position.z)-p.y; var hs := fposmod(sin(a*91.7+k.y*7.3)*43.1,1.0); h.position += Vector3(cos(a*5.1)*.45,0,sin(a*7.7)*.45); h.rotation.y = a*3; h.scale = Vector3(.75+.5*hs,.65+1.15*hs,.75+.5*hs); h.add_child(f); n.add_child(h)
		if nodes.size()%3 == 0: game._light(n,"ff8030",3.0,8,1.0)
		if nodes.size()%5 == 0: game._loopsnd(n,"fire")
		game._sparks(n); n.scale = Vector3.ONE*.1; create_tween().tween_property(n,"scale",Vector3.ONE,1.2); nodes[k] = n
func _process(d: float) -> void:
	if game == null or game.me == null: return
	_grass(d); _camp(d)
	if dirt: tdirt -= d; if tdirt <= 0: tdirt = .35; dirt = false; tex.update(img)
	regrow -= d
	if regrow < 0:
		regrow = 40.0; var ch := false
		for k in game.S.burnt.keys(): if game.S.t > game.S.burnt[k]: game.S.burnt.erase(k); ch = true
		if game.S.burnt.size(): ch = true
		if ch: _repaint()
	for i in trees.keys():
		var n = trees[i]; if not is_instance_valid(n): trees.erase(i); continue
		n.set_meta("t",n.get_meta("t")-d*(1.0+game.env.rain*2.2)); if n.get_meta("t") <= 0: game.fx.smoke(n.global_position,Color(.3,.3,.3),1.6,12); n.queue_free(); trees.erase(i)
func _paint(k: Vector2i, v: float) -> void: # пятно гари, края мягкие
	for x in range(-1,2): for y in range(-1,2): var q := k+Vector2i(x+512,y+512); if q.x >= 0 and q.y >= 0 and q.x < 1024 and q.y < 1024: var w := v*(1.0 if x == 0 and y == 0 else (.62 if x == 0 or y == 0 else .4)); var c0 := img.get_pixelv(q); if c0.r < w: img.set_pixelv(q,Color(w,c0.g,0))
	dirt = true
func _repaint() -> void:
	img.fill(Color(0,0,0))
	for k in game.S.burnt: var q: PackedStringArray = k.split(","); _paint(Vector2i(int(q[0]),int(q[1])),clampf((game.S.burnt[k]-game.S.t)/(Game.DAY*1.6),0,1))
	for k in cells: _paint(k,clampf(cells[k][1]/3.0,0,1))
	for id in game.S.builds: trample(game.S.builds[id])
	for id in game.S.get("corpses",{}): var c: Array = game.S.corpses[id]; if DB.M[c[0]].r > .28: trample({"t":"corpse","x":c[1],"z":c[2]}) # туша приминает траву
	for q in game.world.statics: if q[0] == "r_tent": trample({"t":"r_tent","x":q[1],"z":q[2]})
	dirt = true
const TR := {"corpse":.75,"r_tent":1.0,"b_logtrap":1.0,"b_trap":1.0,"b_campfire":1.0,"b_bed":1.0,"b_chest":.8,"b_workbench":1.0,"b_forge":1.0,"b_table":.9,"b_rug":1.0,"b_cauldron":1.0,"b_garden":1.0}
func trample(b: Dictionary) -> void: # под постройкой трава вытоптана
	if not TR.has(b.t): return
	var k := Vector2i(roundi((b.x+1024)/2-.5),roundi((b.z+1024)/2-.5))
	for x in range(-1,2): for y in range(-1,2): var q := k+Vector2i(x,y); if q.x >= 0 and q.y >= 0 and q.x < 1024 and q.y < 1024: var w: float = TR[b.t]*clampf(1.35-Vector2((q.x+.5)*2-1024-b.x,(q.y+.5)*2-1024-b.z).length()*.42,0,1); var c0 := img.get_pixelv(q); if c0.g < w: img.set_pixelv(q,Color(c0.r,w,0))
	dirt = true
func _grass(d: float) -> void:
	if cells.is_empty(): return
	var dr := dry(); tk += d; var host: bool = Net.is_host(); var add := []
	for k in cells.keys():
		var c: Array = cells[k]; c[1] += d; c[0] -= d*(1.0+game.env.rain*2.5)
		if c[1] < 3.2: _paint(k,clampf(c[1]/3.0,0,1))
		if nodes.has(k) and c[0] < 1.2: nodes[k].scale = Vector3.ONE*maxf(.05,c[0]/1.2)
		if c[0] <= 0:
			game.S.burnt["%d,%d" % [k.x,k.y]] = game.S.t+Game.DAY*2.6; cells.erase(k); if nodes.has(k): game.fx.smoke(nodes[k].position+Vector3(0,.4,0),Color(.25,.24,.24,.7),1.1,5); nodes[k].queue_free(); nodes.erase(k)
			_paint(k,1.0)
	if not host or tk < .5: return
	tk = 0.0; var wd: Vector2 = Vector2(1,.25).normalized()*game.env.wind
	for k in cells:
		var c: Array = cells[k]; if c[1] < 1.6: continue
		for q in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1),Vector2i(1,1),Vector2i(-1,1),Vector2i(1,-1),Vector2i(-1,-1)]:
			var n: Vector2i = k+q; if Vector2(n-c[2]).length()*2 > REACH: continue
			var pr: float = (.055+.05*Vector2(q).normalized().dot(wd))*dr*game.world.grass_at(n.x*2+1,n.y*2+1)*1.3
			if randf() < pr and can(n) and not add.any(func(e): return e[0] == n.x and e[1] == n.y): add.append([n.x,n.y,c[2].x,c[2].y])
	if add.size(): Net.all("burn",[add])
	for id in game.mobs.keys(): # кто попал в огонь
		var m = game.mobs[id]; if m.dead or m.fly > .4: continue
		if at(m.position): game.on_host("mhit",[id,9.0+m.mhp*.02,0,0,false,0,"fire"],0); m.panic = 5.0
		elif near(m.position,5) and m.def.ai == "flee": m.panic = 4.0
# ---------- крона держит дождь ----------
const CROWN := {"tree_oak":.22,"tree_spruce":.25,"tree_willow":.3,"tree_snow":.3,"tree_spruce2":.4,"tree_birch":.55,"tree_birch2":.6,"tree_pine":.55,"tree_maple":.3,"tree_aspen":.6,"tree_fir":.2,"tree_larch":.4}
func tree_cover(p: Vector3) -> float:
	var b := 1.0
	for i in game.world.near_props(p,2.5): var t: String = game.world.ptype(i); if CROWN.has(t): b = minf(b,CROWN[t]+(.25 if game.world.ppos(i).distance_to(p) > 1.9 else 0.0))
	return b
# ---------- костры и дождь ----------
var ct := 0.0
func _camp(d: float) -> void:
	ct += d; if ct < .4: return
	var r: float = game.env.rain
	for id in game.fcamps:
		if not game.S.builds.has(id): continue
		var b: Dictionary = game.S.builds[id]; var n: Node3D = game.bnodes.get(id); if n == null or b.get("out",false): continue
		var p := Vector3(b.x,b.y,b.z); var sh: float = 0.0 if game.roofs.has(Vector2i(floori(b.x/2),floori(b.z/2))) or game.world.indoor(p) else tree_cover(p); if game.world.biome(b.x,b.z) in [5,6,7]: sh = 0.0
		var w: float = b.get("wt",0.0); w = clampf(w+ct*r*sh/60.0*(1.5 if game.weather == "storm" else 1.0),0,1.05) if r*sh > .12 else maxf(0,w-ct/50.0); b["wt"] = w
		var f = n.get_node_or_null("fire"); if f: f.scale = Vector3.ONE*(1.0-.55*w)
		if w > .3 and r*sh > .12 and randf() < ct*.5 and p.distance_to(game.me.position) < 22: game.fx.smoke(p+Vector3(0,.6,0),Color(.8,.82,.85),.6,4); Snd.play("sizzle",p,-10,.15,18)
		if w >= 1.0 and Net.is_host(): Net.all("campfire",[id,false])
	ct = 0.0
# ---------- молния ----------
func strike_risk(pid: int, i: int) -> void: # предупреждение: дерево трещит и искрит
	var p: Vector3 = game.world.ppos(i); Snd.play("cast",p,-2,.05,30); Snd.play("sizzle",p,0,.05,30)
	for j in 5: get_tree().create_timer(j*.24).timeout.connect(func(): game.fx.burst(p+Vector3(randf_range(-.6,.6),.6+j*.5,randf_range(-.6,.6)),Color("bfe2ff"),12,.035,3.5,.3,2,true))
	if pid == game.me.pid: game.ui.toast("Волосы встают дыбом. Прочь от дерева!")
	get_tree().create_timer(1.35).timeout.connect(func():
		game.life.strike(i); var me: Player = game.me; var L := Vector2(me.position.x-p.x,me.position.z-p.z).length()
		if L < 3.4 and me.dead_t <= 0 and not game.god: me.hp -= me.max_hp()*.66; me.flash(); me.stunp = 1.2; me._act("hurt",.9); game.ui.hurt = 1.0; game.cam_shake(p,1.0); game.fx.num(me.position+Vector3(0,2,0),"МОЛНИЯ",Color("bfe2ff"),1.2); Snd.play("ring_ear",null,-6); if me.hp <= 0: me.die())
func burn_tree(i: int) -> void: # огонь держится за ствол
	var p: Vector3 = game.world.ppos(i); var f := Node3D.new(); add_child(f); f.position = p; f.set_meta("t",26.0)
	for q in [[.9,1.5],[2.0,1.2],[3.1,.9]]: var h := Node3D.new(); h.position.y = q[0]; h.scale = Vector3.ONE*q[1]; var fr := Lib.inst("fx_fire"); fr.set_script(load("res://scripts/flick.gd")); h.add_child(fr); f.add_child(h)
	game._light(f,"ff8a3a",4.0,13,1.6); game._loopsnd(f,"fire"); game._sparks(f); trees[i] = f

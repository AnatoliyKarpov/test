class_name Farm extends Node3D
# Скот: кролики, птица, свиньи. Загон хранит в постройке: an сколько животных, fd корм, pr готовое, nx когда считать
const K := {"b_hutch":{"k":"hare","cap":6,"live":"i_live_hare","w":1.05,"d":.85,"sc":.95,"mdl":"hare","nm":["кролик","кролика","кроликов"],"pr":["i_hide","шкурки"],"rate":.22,"kill":{"i_meat":1,"i_hide":1}},
	"b_coop":{"k":"bird","cap":6,"live":"i_live_bird","w":1.25,"d":1.1,"sc":1.0,"mdl":"b_part","nm":["птица","птицы","птиц"],"pr":["i_egg","яйца"],"rate":.9,"kill":{"i_fowl":1,"i_feather":3}},
	"b_sty":{"k":"boar","cap":4,"live":"i_live_boar","w":1.5,"d":1.25,"sc":.72,"mdl":"boar","nm":["свинья","свиньи","свиней"],"pr":["i_mushroom","коренья и грибы"],"rate":.8,"kill":{"i_meat":4,"i_hide":2}}}
const FEED := ["i_berry","i_mushroom","i_herb","i_fiber"]
var game; var cur := 0; var tt := 0.0; var tw := {} # id -> [животные-картинки]
func setup(g) -> void: game = g
static func pl(n: int, f: Array) -> String: return "%d %s" % [n,f[0] if n%10 == 1 and n%100 != 11 else (f[1] if n%10 in [2,3,4] and not n%100 in [12,13,14] else f[2])]
func host_tick(d: float) -> void: # раз в пару секунд: едят, несутся, плодятся
	tt += d; if tt < 2.0: return
	tt = 0.0
	for id in game.S.builds:
		var b: Dictionary = game.S.builds[id]; if not K.has(b.t): continue
		var q: Dictionary = K[b.t]; var last: float = b.get("nx",game.S.t); var dt: float = clampf((game.S.t-last)/Game.DAY,0,3.0); b["nx"] = game.S.t
		var an: float = b.get("an",0.0); if an < .5 or dt <= 0: continue
		var hay := 1.0; for h in game._bnear(Vector3(b.x,0,b.z),14): if game.S.builds[h].t == "b_haystack": hay = .55
		if b.get("fd",0.0) < 6.0: _auto(id,b) # корм сам приходит из сундуков лагеря
		var need := an*.5*dt*hay; var fd: float = b.get("fd",0.0); var eat := minf(fd,need); if eat <= 0: continue
		var k := eat/need*dt; var a0 := int(an); var p0 := int(b.get("pr",0.0)); var f0 := ceili(fd)
		b["fd"] = fd-eat; b["pr"] = minf(b.get("pr",0.0)+an*q.rate*k,24.0); if an >= 2: b["an"] = minf(an+an*.16*k,q.cap)
		if int(b.an) != a0: Net.all("bset",[id,"an",b.an]); Net.all("snd",[{"hare":"cloth","bird":"flutter","boar":"boar"}[q.k],b.x,b.z,-6,30])
		if int(b.pr) != p0: Net.all("bset",[id,"pr",b.pr])
		if ceili(b.fd) != f0: Net.all("bset",[id,"fd",b.fd])
func _auto(id: int, b: Dictionary) -> void:
	var p := Vector3(b.x,0,b.z); var left := 12; var R := 18.0 if game.camp_lv(p) < 2 else 45.0
	for k in game._bnear(p,R):
		var bx = game.S.boxes.get(str(k)); if not bx is Array: continue
		for f in ["i_fiber","i_herb","i_mushroom","i_berry"]:
			var have := 0; for s in bx: if s and s.id == f: have += int(s.n)
			var u := mini(left,have); if u > 0: game.on_host("box_use",[str(k),f,u],1); left -= u
			if left <= 0: break
		if left <= 0: break
	if left < 12: b["fd"] = b.get("fd",0.0)+12-left; Net.all("bset",[id,"fd",b.fd])
func host_use(from: int, a: Array) -> void: # [постройка, что сделать, вещь]
	var id := int(a[0]); if not game.S.builds.has(id): return
	var b: Dictionary = game.S.builds[id]; if not K.has(b.t): return
	var q: Dictionary = K[b.t]; var an: float = b.get("an",0.0)
	match a[1]:
		"put": if an < q.cap: Net.all("bset",[id,"an",minf(floorf(an)+1.0,q.cap)])
		"feed": Net.all("bset",[id,"fd",minf(b.get("fd",0.0)+float(a[2]),60.0)])
		"take":
			var n := int(b.get("pr",0.0)); if n > 0: Net.to(from,"give",[q.pr[0],n,1]); Net.all("bset",[id,"pr",b.pr-n])
		"kill":
			if an >= 1: for k in q.kill: Net.to(from,"give",[k,q.kill[k],1])
			if an >= 1: Net.all("bset",[id,"an",an-1.0]); Net.all("snd",["hit_flesh",b.x,b.z,-4,30])
func label(b: Dictionary) -> String:
	var q: Dictionary = K[b.t]; var n := int(b.get("an",0.0)); if n == 0: return DB.nm(b.t)+": пусто"
	return "%s: %s%s%s" % [DB.nm(b.t),pl(n,q.nm),", готово: %d" % int(b.pr) if b.get("pr",0.0) >= 1 else "",", кормушка пуста" if b.get("fd",0.0) < .1 else ""]
func open(id: int) -> void:
	cur = id; var b: Dictionary = game.S.builds[id]; var q: Dictionary = K[b.t]; var ui = game.ui; var me: Player = game.me; var v: VBoxContainer = ui._win("pen",DB.nm(b.t),Vector2(520,250)); var n := int(b.get("an",0.0)); var fd: float = b.get("fd",0.0); var pr := int(b.get("pr",0.0))
	v.add_child(Th.lab("Внутри: %s из %d" % [pl(n,q.nm),q.cap],19)); v.add_child(Th.lab("Корм: %d  %s" % [ceili(fd),"" if n == 0 else ("хватит примерно на %.1f дня" % (fd/(n*.5)) if fd > 0 else "кормушка пуста, ничего не растёт")],17,Th.TXT if fd > 0 else Color("ffb27a"))); v.add_child(Th.lab("Двое и больше дают потомство. Сытые дают %s." % q.pr[1],15,Th.DIM))
	var h := HFlowContainer.new(); h.add_theme_constant_override("h_separation",8); h.add_theme_constant_override("v_separation",8); h.custom_minimum_size.x = 490; v.add_child(h)
	var act := func(t: String, ok: bool, f: Callable): var bt := Th.btn(t,func(): f.call(); get_tree().create_timer(.12).timeout.connect(func(): if ui.wkind == "pen" and game.S.builds.has(id): open(id)),17); bt.disabled = not ok; h.add_child(bt)
	act.call("Посадить (%d с собой)" % me.count(q.live),me.count(q.live) > 0 and n < q.cap,func(): me.remove(q.live,1); Net.ask("farm",[id,"put",0]); Snd.play("cloth",me.position))
	var have := 0; for f in FEED: have += game.total(f)
	act.call("Насыпать корм ×5",have >= 5 and fd < 55,_feed.bind(id))
	act.call("Собрать %s (%d)" % [q.pr[1],pr],pr > 0,func(): Net.ask("farm",[id,"take",0]); me._act("gather",.7); me.xp("gather",2); Snd.play("pickup"))
	act.call("Забить одного",n > 0,func(): Net.ask("farm",[id,"kill",0]))
	v.add_child(Th.lab("Корм: ягоды, грибы, травы, волокно. Берётся и сам из сундуков рядом. "+{"hare":"Кролики попадаются в силок живыми.","bird":"Птицы попадаются в силок живыми.","boar":"Кабана поймай в капкан и угости: 4 ягоды или гриба."}[q.k],14,Th.DIM))
func _feed(id: int) -> void:
	var left := 5
	for f in FEED:
		var u := mini(left,game.total(f))
		if u > 0: game.pay({f:u}); left -= u
	if left < 5: Net.ask("farm",[id,"feed",5-left]); Snd.play("ui_drop")
func on_node(id: int, n: Node3D) -> void: # фигурки внутри загона по числу голов
	var b: Dictionary = game.S.builds[id]; if not K.has(b.t): return
	var q: Dictionary = K[b.t]; var want := mini(int(b.get("an",0.0)),q.cap); var L: Array = tw.get(id,[]); L = L.filter(func(a): return is_instance_valid(a.n) and a.n.get_parent() == n)
	while L.size() > want: var a: Dictionary = L.pop_back(); a.n.queue_free()
	while L.size() < want:
		var m := Lib.actor(q.mdl); if q.k == "bird": Lib.wings(m,false)
		m.scale = Vector3.ONE*q.sc*randf_range(.88,1.08); m.position = Vector3(randf_range(-q.w,q.w),.02,randf_range(0,q.d)); n.add_child(m); L.append({"n":m,"t":randf()*4,"g":m.position,"w":false,"q":q})
	tw[id] = L
func _process(d: float) -> void:
	if game == null or game.me == null: return
	for id in tw.keys():
		if not game.S.builds.has(id): tw.erase(id); continue
		var b: Dictionary = game.S.builds[id]; if Vector2(b.x-game.me.position.x,b.z-game.me.position.z).length() > 34: continue
		for a in tw[id]:
			if not is_instance_valid(a.n): continue
			var ap: AnimationPlayer = a.n.get_meta("ap"); a.t -= d; var q: Dictionary = a.q; var v: Vector3 = a.g-a.n.position
			if a.w and v.length() > .06:
				a.n.position += v.normalized()*d*(.55 if q.k != "bird" else .4); a.n.rotation.y = lerp_angle(a.n.rotation.y,atan2(v.x,v.z),minf(1,d*5))
				for o in tw[id]: if o != a and is_instance_valid(o.n): var s: Vector3 = a.n.position-o.n.position; if s.length() < .38 and s.length() > .01: a.n.position += s.normalized()*d*.5
				a.n.position.x = clampf(a.n.position.x,-q.w,q.w); a.n.position.z = clampf(a.n.position.z,-q.d,q.d)
			elif a.w: a.w = false; a.t = randf_range(1.5,6.0); var e: String = "graze" if randf() < .55 and ap.has_animation("graze") else "idle"; if ap.has_animation(e): ap.play(e,.25)
			if a.t <= 0: # домик занимает задний левый угол
				a.t = randf_range(6,14); var g := Vector3(randf_range(-q.w,q.w),.02,randf_range(-q.d,q.d)); if g.x < .1 and g.z < .1: g.z = randf_range(.2,q.d)
				a.g = g; a.w = true; if ap.has_animation("walk"): ap.play("walk",.25,.8)

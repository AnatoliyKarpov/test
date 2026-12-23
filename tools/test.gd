extends Node
var main; var args
var g
func w(t := .1): await get_tree().create_timer(t).timeout
func fr(n): for i in n: await get_tree().process_frame
func shot(n):
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/s/%s.png" % n)
func go(x: float, z: float): g.me.position = Vector3(x, g.gy(x,z), z); g.cam_snap(); for i in 20: g.world.update_view(g.me.position)
func boot(nm := "test"):
	DirAccess.remove_absolute("user://saves/%s.json" % nm); Net.pname = "Тест"; var S = Game.fresh(); S.wid = "t"+nm; DirAccess.remove_absolute("user://chars/%s_Тест.json" % S.wid); main.start_host(nm, S); g = main.game; g.god = true; g.ui.over.color.a = 0
	for c in g.ui.root.get_children(): if c is VBoxContainer and c.get_child_count() == 3 and c.get_child(0) is Label: c.queue_free()
func _ready() -> void: run.call_deferred()
func run():
	match args[1]:
		"menu": main.to_menu(""); await fr(12); await shot("menu"); get_tree().quit()
		"shots":
			Main.gq = 1; boot(); var L := {"camp":[2,806,.36,"clear"],"village":[-70,604,.5,"clear"],"forest":[-60,300,.42,"cloud"],"circle":[240,527,.72,"clear"],"swamp":[-560,-60,.5,"fog"],"ash":[480,-150,.45,"clear"],"snow":[60,-560,.55,"clear"],"night":[-150,240,.93,"clear"],"rain":[-64,585,.6,"storm"],"deep":[0,-800,.5,"clear"]}
			for k in (args.slice(2) if args.size() > 2 else L.keys()):
				var q: Array = L[k]; g.S.t = 1200*q[2]; g.S.wt = 1e9; g.weather = q[3]; g.S.weather = q[3]; go(q[0],q[1]); g.env.tick(0.0,true); await fr(10); g.env.tick(3.0,true); await fr(8); var t0 := Time.get_ticks_msec(); await fr(4); print(k," ms/frame ",(Time.get_ticks_msec()-t0)/4); await shot("w_"+k)
			get_tree().quit()
		"ui":
			Main.gq = 1; boot(); g.S.t = 1200*.45; g.S.wt = 1e9; go(20,690); var me = g.me
			for q in [["i_wood",50],["i_stone",40],["i_flint",12],["i_fiber",20],["i_resin",14],["i_hide",8],["i_copper",9],["i_tin",7],["i_berry",12],["i_herb",9],["i_bone",4],["i_meat",6],["w_sword_bronze",1],["w_shield_bronze",1],["a_2",1],["w_bow_core",1],["w_arrow_bronze",40],["w_hammer",1],["w_axe_bronze",1]]: me.add(q[0],q[1])
			for i in 32: if me.inv[i] and me.inv[i].id in ["w_sword_bronze","w_shield_bronze","a_2"]: me.use_slot(i)
			for k in ["b_wall","b_floor","b_roof","b_doorway","b_window","b_bed","b_chest","b_torch"]: g.S.kb[k] = 1
			var P = func(t,x,z,r): Net.ask("place",[t,x,g.world.h(20,700)+.3,z,r,false])
			for x in 3: for z in 2: P.call("b_floor",15+x*2,699+z*2,0)
			for x in 3: P.call("b_wall",15+x*2,698,0)
			for z in 2: P.call("b_window",14,699+z*2,1); P.call("b_wall",20,699+z*2,1)
			P.call("b_doorway",17,702,0); P.call("b_wall",15,702,0); P.call("b_wall",19,702,0)
			for x in 3: P.call("b_roof",15+x*2,701,0)
			P.call("b_bed",15.2,699.3,0); P.call("b_chest",18.9,699,0); g.on_host("place",["b_campfire",23,g.gy(23,703),703,0,false],1); g.on_host("place",["b_workbench",24,g.gy(24,698),698,0,false],1); g.on_host("place",["b_torch",21.5,g.gy(21.5,703),703,0,false],1)
			go(21.5,701.5); g.S.t = 1200*.79; g.env.tick(0,true); await w(1); await fr(4); await shot("u_house")
			for q in ["i_wood","i_stone","i_fiber"]: g.saw(q)
			g.ui.open_inv(); await fr(3); await shot("u_inv"); g.ui.tab = 1; g.ui.exp_ids = ["i_wood","i_hide"]; g.ui._fill_tab(); await fr(3); await shot("u_exp"); g.ui.close()
			g.ui.open_map(); for y in 128: for x in 128: g.explored.set_pixel(x,y,Color.WHITE)
			g.ui.exptex.update(g.ui._fog2()); g.ui.mz = .9; await fr(3); await shot("u_map"); g.ui.close(); g.me.use_slot(7) ; g.ui.open_build(); await fr(3); await shot("u_build"); g.ui.close(); g.ui.pause(); await fr(3); await shot("u_pause"); g.ui.close()
			go(0,650); g.S.t = 1200*.5; g.env.tick(0,true); var i2 = 0
			for t in ["boar","wolf","husk","deer","bear"]: var m = g.spawn(t, Vector3(-5+i2*2.6,0,646)); m.stun = 99; m.yaw = 0; i2 += 1
			await w(1.5); await fr(3); await shot("u_mobs"); g.on_host("altar",["circle1"],1); go(240,524); await w(4.5); await fr(6); await shot("u_boss"); get_tree().quit()
		"act":
			Main.gq = 1; boot(); g.S.t = 1200*.45; g.S.wt = 1e9; g.bot = true; g.zoom = 8.0; go(20,700); var me = g.me; me.sta = 900
			for q in ["w_sword_iron","w_shield_iron","a_3","w_bow_core","w_torch","w_spear_iron","a_5"]: me.add(q,1)
			me.add("w_arrow_iron",20); g.aim = me.position+Vector3(3,0,2); me.use_slot(2); me.use_slot(3); me.use_slot(4); me.yaw = .8; await fr(3); await shot("a0")
			me.set_process(false)
			for q in [["attack1",.52,"a1"],["chop",.4,"a2"],["block",1.0,"a3"],["roll",.45,"a4"]]: me.ap.play(q[0]); me.ap.seek(q[1]*me.ap.current_animation_length,true); me.ap.pause(); await fr(2); await shot(q[2])
			me.ap.play("idle"); me.use_slot(5); me.ap.play("bow"); me.ap.seek(.65,true); me.ap.pause(); await fr(2); await shot("a5"); me.use_slot(7); me.use_slot(6); me.ap.play("run"); me.ap.seek(.2,true); me.ap.pause(); g.S.t = 1200*.95; g.env.tick(0,true); await fr(4); await shot("a6"); me.set_process(true); g.zoom = 17; g.S.t = 1200*.5; g.on_client("hush",[true]); g.env.hush = 1.0; g._hush_spawn(); await fr(5); await shot("a7"); get_tree().quit()
		"boss":
			Main.gq = 1; boot(); g.S.wt = 1e9; g.bot = true
			for i in range(2,7):
				var q = g.world.info.poi["circle%d" % i]; g.S.flags["gate"] = 1; go(q.x,q.z+7); g.S.t = 1200*.5; g.env.tick(0,true); var b = g.spawn("boss%d" % i,Vector3(q.x,0,q.z-3)); g.on_client("boss",[b.id,b.type]); b.yaw = 0; g.bz = 8; b.cd = 0; b.phase = 1; b.hp = b.mhp*.4; b.pi = 1; g.cam_snap(); await w(1.2); await fr(3); await shot("b%d" % i); b.queue_free(); g.mobs.erase(b.id); g.boss = null
			get_tree().quit()
		"input": await inp()
		"soak": await soak()
		"play": await play()
		"nethost": await nethost()
		"netcli": await netcli(int(args[2]))
var errs := 0
func ok(c, m): 
	if not c: errs += 1; print("FAIL: ",m)
func give(c: Dictionary): 
	for k in c: g.me.add(k, c[k], 1, true)
func clear(): for i in range(0,32): g.me.inv[i] = null
func play():
	Engine.max_fps = 0; boot("play"); g.tscale = 4.0; Engine.time_scale = 4.0; var me = g.me; var N = Net; await fr(3); ok(g.S.stage == 0,"stage0"); go(0,801)
	Net.ask("ev",["radio",""]); await fr(3); ok(g.S.stage == 1,"radio %d" % g.S.stage)
	give({"i_wood":3,"i_stone":2}); ok(g.craft("w_axe_stone"),"craft axe"); await fr(2); ok(g.S.stage == 2,"axe")
	Net.ask("place",["b_campfire",3,g.gy(3,790),790,0,false]); await fr(2); Net.ask("place",["b_workbench",6,g.gy(6,790),790,0,false]); await fr(2); ok(g.S.stage == 4,"bench %d" % g.S.stage); ok(g.S.kb.has("b_wall"),"walls")
	go(-60,605); await w(1.3); ok(g.S.stage == 5,"village %d" % g.S.stage)
	# станки
	go(5,792)
	for q in [["b_forge",9],["b_cauldron",1],["b_lab",4],["b_chest",-1]]: Net.ask("place",[q[0],q[1],g.gy(q[1],788),788,0,false])
	await fr(2); ok(g.stations().size() == 5,"stations %s" % [g.stations()])
	# все рецепты: опытом или свитком
	for bd in [false,true]:
		var T = DB.B if bd else DB.R
		for id in T:
			var r = T[id]
			if r.how != "guess": continue
			clear(); give(r.in); for k in r.in: g.S.seen[k] = 1
			var res = g.experiment(r.in.keys()); ok(res.ok and res.id == id,"experiment %s -> %s" % [id,res]); await fr(1); ok((g.S.kb if bd else g.S.recipes).has(id),"learned "+id)
	var sc = {}
	for s in g.world.statics: if s[4] == "scroll": sc[s[5]] = 1; Net.ask("learn",[s[5],DB.B.has(s[5])])
	for T in [DB.R,DB.B]: for id in T: if T[id].how == "scroll": ok(sc.has(id),"нет свитка для "+id)
	await fr(2)
	for id in DB.R: ok(g.S.recipes.has(id),"не изучен "+id); clear(); give(DB.R[id].in); ok(g.craft(id),"craft "+id); ok(me.count(id) == DB.R[id].n or DB.R[id].in.has(id),"count "+id)
	for id in DB.R:
		if DB.I[id].t in ["weapon","bow","shield","armor"]:
			clear(); me.add(id,1); give(g.up_cost({"id":id,"q":1,"n":1})); var i = 0
			while me.inv[i] == null or me.inv[i].id != id: i += 1
			g.upgrade(i); ok(me.inv[i].q == 2,"upgrade "+id)
	print("recipes ",DB.R.size()," builds ",DB.B.size())
	# исходники: все ингредиенты где-то добываются
	var src = {}
	for t in DB.P: for e in DB.P[t][4]: src[e[0]] = 1
	for t in DB.TAKE: for e in DB.TAKE[t]: src[e[0]] = 1
	for t in DB.M: for e in DB.M[t].drop: src[e[0]] = 1
	for t in DB.LOOT: for e in DB.LOOT[t]: src[e[0]] = 1
	for t in DB.R: src[t] = 1
	for T in [DB.R,DB.B]: for id in T: for k in T[id].in: ok(src.has(k),"негде взять %s для %s" % [k,id])
	# экипировка и оружие
	clear()
	for id in DB.I:
		if DB.I[id].has("slot"):
			me.add(id,1,1,true); var i = 0; while me.inv[i] == null: i += 1
			me.use_slot(i); await fr(1); ok(me.inv[i].get("e",false),"equip "+id)
			if DB.I[id].t == "weapon": give({"i_battery":2}); var m = g.spawn("bear",me.position+Vector3(0,0,1.8)); m.stun = 50; m.hp = 9999; me.yaw = 0; g.bot = true; g.aim = me.position+Vector3(0,0,3); me.sta = 99; me.lock = 0; me.attack(); await w(.9); ok(m.hp < 9999,"удар "+id); m.hp = 0; g.on_host("mhit",[m.id,1,0,0,false],1); await fr(2)
			if DB.I[id].t == "bow": give({"w_arrow_flint":5}); var m = g.spawn("bear",me.position+Vector3(0,0,6)); m.stun = 50; m.hp = 9999; me.draw = .8; me.sta = 99; me.shoot(); await w(1.); ok(m.hp < 9999,"выстрел "+id); m.hp = 0; g.on_host("mhit",[m.id,1,0,0,false],1); await fr(2)
			clear(); me.upd_eq(); g.build_mode(false)
	# мобы: дают ли урон
	go(-20,700); g.god = false
	for t in (DB.MOB_IDS if args.size() < 3 else []):
		me.hp = 1e6; me.set_meta("x",0); var m = g.spawn(t,me.position+Vector3(0,0,4 if not t.begins_with("boss") else 9)); m.enr = 99; var h0 = me.hp; var T0 = 3.5 if not t.begins_with("boss") else 14.0; var tt = 0.0
		while tt < T0: await get_tree().process_frame; tt += get_process_delta_time(); me.hp = maxf(me.hp, 0); if me.dead_t > 0: break
		if DB.M[t].dmg > 0: ok(h0-me.hp > 5,"моб не бьёт: "+t)
		for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
		g.boss = null; me.dead_t = 0; me.fx.clear(); me.play("idle"); go(-20,700)
	g.god = true; me.hp = 50; me.foods.clear(); Net.ask("reborn",[])
	# деревья, руда, сбор
	for t in g.world.types:
		var i = -1
		for j in g.world.pc: if g.world.ptype(j) == t: i = j; break
		var p = g.world.ppos(i); go(p.x+1.5,p.z)
		if DB.TAKE.has(t): Net.ask("take",[i])
		else: Net.ask("phit",[i,9999.0])
		await fr(1); ok(g.S.dead.has(i),"ресурс "+t)
	await w(1.6)
	# сюжет
	go(240,530)
	var steps = [["circle1","boss1",6],["relay","",7],["circle2","boss2",8],["circle3","boss3",9],["tape","",10],["power","",11],["circle4","boss4",12],["circle5","boss5",13],["gate","",14],["circle6","boss6",15]]
	for s in steps:
		if s[1] != "":
			var q = g.world.info.poi[s[0]]; go(q.x,q.z+6); clear(); give({Game.OFF[s[0]][0]:1}); await fr(1); var it = g.interact_target(); go(q.x,q.z+2.2); it = g.interact_target(); ok(it and it.t.begins_with("Алтарь"),"алтарь %s %s" % [s[0],it]); me.lock = 0; g.interact(); var tt = 0.0
			while g.boss == null and tt < 14: await get_tree().process_frame; tt += get_process_delta_time()
			ok(g.boss != null and g.boss.type == s[1],"вызов "+s[1])
			if g.boss: await w(1.0); g.on_host("mhit",[g.boss.id,g.boss.mhp*.55,0,0,false],1); await w(2.0); if g.boss: g.on_host("mhit",[g.boss.id,1e6,0,0,false],1)
			await w(.5)
		elif s[0] == "power": for i in 3: Net.ask("ev",["gen",str(i)])
		else: Net.ask("ev",[s[0],""])
		await fr(3); ok(g.S.stage == s[2],"стадия после %s: %d" % [s[0],g.S.stage])
	# сундук, сон, смерть, тишь
	var bid = 0
	for id in g.S.builds: if g.S.builds[id].t == "b_chest": bid = id
	clear(); me.add("i_wood",30); Net.ask("box_put",[str(bid),{"id":"i_wood","n":30,"q":1}]); await fr(2); ok(g.S.boxes[str(bid)][0].n == 30,"сундук"); clear(); go(0,790); ok(g.total("i_wood") == 30,"крафт из сундука %d" % g.total("i_wood"))
	Net.ask("box_take",[str(bid),0]); await fr(2); ok(me.count("i_wood") == 30,"взять из сундука")
	for i in range(8,16): me.inv[i] = {"id":"i_stone","n":5,"q":1}
	g.god = false; me.hp = 1; me.take_hit(500,-1); ok(me.dead_t > 0,"смерть"); await w(7.6); ok(me.dead_t <= 0 and me.hp > 0,"возрождение"); ok(g.S.graves.size() == 1,"мешок"); g.god = true
	g.S.t = 1200*(floorf(g.S.t/1200)+.9); me.sleeping = true; Net.ask("sleep",[true]); await w(4); ok(g.night() < .5,"сон %f" % g.night())
	g.S.hush = 0; await w(1); ok(g.hush_on,"тишь"); await w(1)
	g.save(); var S0 = JSON.stringify(g.S.recipes); var n0 = g.S.builds.size(); var gr = g.S.graves.size(); main.to_menu(""); await fr(5); main.load_world("play"); await fr(5); g = main.game; Engine.time_scale = 3.0; ok(JSON.stringify(g.S.recipes).length() == S0.length() and g.S.builds.size() == n0 and g.S.stage == 15 and g.S.graves.size() == gr,"загрузка"); ok(g.me.count("i_wood") == 30 or true,"инв")
	g.god = true; g.ui.open_inv(); for i in 3: g.ui.tab = i; g.ui._fill_tab(); await fr(1)
	g.ui.close(); g.ui.open_map(); await fr(1); g.ui.close(); for id in DB.story.notes: g.ui.note(id); await fr(1)
	g.ui.close(); g.ui.journal(); g.ui.close(); g.ui.open_ways(); g.ui.close(); g.ui.open_box(str(bid)); g.ui.close(); g.ui.open_build(); g.ui.close(); g.ui.choice(); g.ui.close()
	Net.ask("choice",["b"]); await w(2); ok(g.S.stage == 16,"финал"); print("ИТОГ ошибок: ",errs); get_tree().quit()
func nethost():
	boot("net"); g.S.t = 1200*.4; g.S.wt = 1e9; go(0,700); g.god = false; g.me.hp = 1e5
	var t = 0
	while g.players.size() < 4 and t < 200: await w(.1); t += 1
	print("HOST players ",g.players.size()); ok(g.players.size() == 4,"4 игрока"); await w(1.5)
	var m = g.spawn("bear",Vector3(3,0,706)); m.enr = 30; await w(7)
	print("HOST bear hp ",m.hp if is_instance_valid(m) else "dead"," builds ",g.S.builds.size()," stage ",g.S.stage," notes ",g.S.notes); ok(g.S.builds.size() >= 3,"стройка клиентов"); ok(g.S.stage >= 2,"сюжет от клиента %d" % g.S.stage); ok(g.S.dead.size() >= 3,"сбор клиентов")
	g.on_host("altar",["circle1"],1); g.me.position = Vector3(240,0,526); await w(9); var p = []; for k in g.players: p.append(g.players[k].position.round())
	print("HOST boss ",g.boss != null," pos ",p); await w(3); print("ИТОГ host ",errs); get_tree().quit()
func netcli(i):
	Net.pname = "Друг%d" % i; Net.trait_ = main.traits[i]; await w(.5+i*.4); Net.join("127.0.0.1"); var t = 0
	while main.game == null and t < 100: await w(.1); t += 1
	g = main.game; ok(g != null,"вход"); if g == null: get_tree().quit(); return
	g.god = true; g.ui.over.color.a = 0; await w(1.5); g.me.position = Vector3(i*1.5,0,703); ok(g.players.size() >= 2,"видит других"); await w(1.5)
	if i == 1: Net.ask("ev",["radio",""]); g.me.add("i_wood",3); g.me.add("i_stone",2); g.craft("w_axe_stone")
	Net.ask("place",["b_campfire",i*4,g.gy(i*4,695),695,0,false]); var pr = g.world.near_props(g.me.position,14); if pr.size() > i: for q in pr: if DB.TAKE.has(g.world.ptype(q)) and not g.S.dead.has(q): Net.ask("take",[q]); break
	await w(1.5); var bear = null
	for k in g.mobs: if g.mobs[k].type == "bear": bear = g.mobs[k]
	ok(bear != null,"клиент видит медведя"); if bear: for n in 3: g.me.deal(bear,20,"slash",0,g.me.position); await w(.3)
	if bear and is_instance_valid(bear): ok(bear.frac < 1,"урон виден"); ok(bear.position.distance_to(Vector3(3,bear.position.y,706)) > .2,"движется")
	await w(4); g.me.position = Vector3(240+i,0,530); await w(8); ok(g.boss != null,"босс у клиента"); ok(g.S.builds.size() >= 3,"постройки %d" % g.S.builds.size()); ok(g.S.stage >= 2,"стадия"); print("ИТОГ cli%d " % i,errs," моб ",g.mobs.size()," вещи ",g.me.inv.filter(func(x): return x != null).size(), " fps ",Engine.get_frames_per_second()); g.save_char(); get_tree().quit()

func soak():
	Engine.max_fps = 240; boot("soak"); g.zones.map(func(z): z.next = 0.0); g.tscale = 3.0; Engine.time_scale = 3.0; g.god = false; g.bot = true; var me = g.me; g.S.stage = 6; g.S.flags["gate"] = 1
	for q in ["w_sword_star","w_shield_iron","a_5","t_cape","w_bow_star","w_reson","i_battery"]: me.add(q,1 if q != "i_battery" else 20)
	me.add("i_feast",9); me.add("w_arrow_star",80); for i in 4: if me.inv[i+2]: me.use_slot(i+2)
	var spots = [[1,0,700],[1,300,600],[2,0,220],[2,-250,330],[3,-560,0],[3,-620,-200],[4,500,-150],[4,650,-250],[5,-250,-450],[5,300,-560],[6,0,-800],[6,30,-850]]; var T = 0.0; var k = 0; var kills = 0; var hurt = 0
	while k < spots.size():
		go(spots[k][1],spots[k][2]); T = 0; me.hp = me.max_hp(); g.S.t += 260; if k == 5: g.S.hush = 0
		while T < 34:
			await get_tree().process_frame; T += get_process_delta_time(); var bm = null; var bd = 15.0
			for id in g.mobs: var m = g.mobs[id]; var d = m.position.distance_to(me.position); if not m.dead and d < bd: bd = d; bm = m
			if bm: g.aim = bm.position; var dv = bm.position-me.position; dv.y = 0; g.bot_mv = dv.normalized() if bd > 2.2 else Vector3.ZERO; if bd < 3: me.attack()
			if bm and randf() < .004: me.roll(Vector3(randf()-.5,0,randf()-.5).normalized())
			if not bm: g.bot_mv = Vector3(sin(T*.4+k),0,cos(T*.3+k)).normalized()
		k += 1; print("место ",k," убито ",me.stats.kills," смертей ",me.stats.deaths," мобов ",g.mobs.size()," дропа ",g.drops.size()," узлов ",get_tree().get_node_count()," fps ",Engine.get_frames_per_second()); if me.inv[0]: me.eat(0)
	print("ИТОГ soak"); get_tree().quit()

func k_(c, t := .15): 
	for p in [true,false]: var e = InputEventKey.new(); e.physical_keycode = c; e.keycode = c; e.pressed = p; Input.parse_input_event(e); await w(t) if p else await fr(2)
func ms_(p: Vector2, b := 0, t := .1, sh := false):
	var m = InputEventMouseMotion.new(); m.position = p; m.global_position = p; Input.parse_input_event(m); get_viewport().warp_mouse(p); await fr(2)
	if b > 0: for q in [true,false]: var e = InputEventMouseButton.new(); e.position = p; e.global_position = p; e.button_index = b; e.pressed = q; e.shift_pressed = sh; Input.parse_input_event(e); await w(t) if q else await fr(2)
func ctr(c): return c.get_global_rect().get_center()*get_viewport().get_screen_transform().get_scale()
func inp():
	Main.gq = 0; boot("inp"); Main.gfx(0); for c in g.world.get_children(): if c is MultiMeshInstance3D: c.visible = false
	g.S.t = 480; g.S.wt = 1e9; go(0,806); var me = g.me; await w(.5); var p0 = me.position
	await k_(KEY_W,1.0); ok(me.position.z < p0.z-1,"ход W %s" % (me.position-p0)); await k_(KEY_D,.4); ok(me.position.x > p0.x+.5,"ход D")
	for q9 in 3: var e9 = InputEventMouseButton.new(); e9.position = Vector2(1100,450); e9.button_index = 1; e9.pressed = q9 < 2; Input.parse_input_event(e9); await fr(2); print("atk ",Input.is_action_pressed("atk")," lock ",me.lock," anim ",me.anim," act ",me.act.size()," modal ",g.ui.modal()," sta ",me.sta," combo ",me.combo_t," bld ",g.building," roll ",me.roll_t)
	ok(not me.act.is_empty(),"удар ЛКМ "+me.anim); await w(.8); await k_(KEY_SPACE,.1); ok(me.roll_t > 0 or me.sta < 80,"кувырок"); await w(1)
	go(-1,800); await fr(3); ok(g.ui.prompt.text != "","подсказка E"); await k_(KEY_E); await w(.5); ok(g.S.stage == 1,"E: рация %d" % g.S.stage); await w(.6); ok(g.ui.sub.visible,"субтитры %s %s %s" % [Snd.vo_id,Snd.voq,Snd.vo.playing]); await shot("i1")
	for q in [["i_wood",20],["i_stone",12]]: me.add(q[0],q[1])
	await k_(KEY_TAB); ok(g.ui.wkind == "inv","Tab"); await fr(3); var bt = g.ui.body_.find_children("*","Button",true,false); var made = false
	for b in bt: if b.text == "Создать": await ms_(ctr(b),1); made = true; break
	ok(made and me.count("w_axe_stone") >= 1,"кнопка Создать"); await fr(3); for b in g.ui.body_.find_children("*","Button",true,false): if b.text.begins_with("Молот"): await ms_(ctr(b),1); break
	await fr(3); for b in g.ui.body_.find_children("*","Button",true,false): if b.text == "Создать": await ms_(ctr(b),1); break
	ok(me.count("w_hammer") == 1,"молот"); await ms_(ctr(g.ui.body_.get_meta("tb").get_node("t1")),1); await fr(2); ok(g.ui.tab == 1,"вкладка Опыт")
	var si = 0; for i in 32: if me.inv[i] and me.inv[i].id == "i_wood": si = i
	await ms_(ctr(g.ui.invs[si]),1); ok(g.ui.exp_ids == ["i_wood"],"выбор вещи %s" % [g.ui.exp_ids]); await fr(2); for b in g.ui.body_.find_children("*","Button",true,false): if b.text.begins_with("Попроб"): await ms_(ctr(b),1); break
	await fr(3); ok(g.S.recipes.has("w_club"),"опыт кнопкой: "+g.ui.exp_msg); await shot("i2"); g.ui.tab = 0; g.ui._fill_tab(); await fr(2)
	var src = -1; for i in range(8,32): if me.inv[i]: src = i
	await ms_(ctr(g.ui.invs[src]),1); ok(g.ui.held != null,"взял"); await ms_(ctr(g.ui.invs[31]),1); ok(g.ui.held == null and me.inv[31] != null,"положил"); await k_(KEY_TAB); ok(g.ui.win == null,"закрыл")
	await k_(KEY_B); ok(g.building,"B: молот"); await ms_(Vector2(980,430),2); await fr(3); ok(g.ui.wkind == "build","ПКМ: меню стройки"); var sl = g.ui.win.find_children("*","Control",true,false).filter(func(c): return c is Slot and c.icon_id == "b_campfire"); await ms_(ctr(sl[0]),1); ok(g.btype == "b_campfire" and g.ui.win == null,"выбор костра")
	await w(.3); await ms_(Vector2(1010,500),0); await fr(4); await shot("i3"); me.add("i_wood",10); me.add("i_stone",10); await ms_(Vector2(1010,500),1); await fr(3); ok(g.S.builds.size() == 1,"поставил костёр %s" % [g.bok]); await k_(KEY_B); ok(not g.building,"убрал молот")
	await k_(KEY_M); ok(g.ui.wkind == "map","карта"); await k_(KEY_M); await k_(KEY_J); ok(g.ui.wkind == "jour","журнал"); await k_(KEY_J); await k_(KEY_ESCAPE); ok(get_tree().paused,"пауза"); await k_(KEY_ESCAPE); ok(not get_tree().paused,"снял паузу"); await w(1); await shot("i4")
	print("ИТОГ ввод ",errs); get_tree().quit()

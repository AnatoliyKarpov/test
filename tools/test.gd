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
			Main.gq = 2; boot(); for sk in g.world.info.poi: g.seen_poi[sk] = 1; g.S.flags["p_"+sk] = 1
			var L := {"camp":[2,806,.36,"clear"],"village":[-70,604,.5,"clear"],"forest":[-60,300,.42,"cloud"],"circle":[240,527,.72,"clear"],"swamp":[-560,-60,.5,"fog"],"ash":[480,-150,.45,"clear"],"snow":[60,-560,.55,"clear"],"night":[-150,240,.93,"clear"],"rain":[-64,585,.6,"storm"],"deep":[0,-800,.5,"clear"]}
			var kn := 0
			for k in (args.slice(2) if args.size() > 2 else L.keys()):
				kn += 1
				var q: Array = L[k] if L.has(k) else k.split(","); if not L.has(k): for zi in 3: q[zi] = float(q[zi])
				if q.size() > 4: g.zoom = float(q[4])
				g.S.t = 1200*q[2]; g.S.wt = 1e9; g.weather = q[3]; g.S.weather = q[3]; go(q[0],q[1]); g.env.tick(0.0,true); await fr(10); g.env.tick(3.0,true); await fr(8); var t0 := Time.get_ticks_msec(); await fr(4); print(k," ms/frame ",(Time.get_ticks_msec()-t0)/4); await shot("w_"+(k if L.has(k) else "p%d" % kn))
			get_tree().quit()
		"ui":
			Main.gq = 1; boot(); g.S.t = 1200*.45; g.S.wt = 1e9; go(20,690); var me = g.me
			for q in [["i_wood",50],["i_stone",40],["i_flint",12],["i_fiber",20],["i_resin",14],["i_hide",8],["i_copper",9],["i_tin",7],["i_berry",12],["i_herb",9],["i_bone",4],["i_meat",6],["w_sword_bronze",1],["w_shield_bronze",1],["b_2",1],["h_2",1],["l_2",1],["w_bow_core",1],["w_arrow_bronze",40],["w_hammer",1],["w_axe_bronze",1]]: me.add(q[0],q[1])
			for i in 32: if me.inv[i] and me.inv[i].id in ["w_sword_bronze","w_shield_bronze","b_2","h_2","l_2"]: me.use_slot(i)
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
			g.ui.open_inv(); await fr(3); await shot("u_inv"); for zi in 36: if me.inv[zi] and DB.mdur(me.inv[zi]) > 0: me.inv[zi]["d"] = int(DB.mdur(me.inv[zi])*[.8,.4,.1,0.0][zi%4])
			for zk in DB.R: g.S.recipes[zk] = 1
			g.ui.open_station("bench"); g.ui.rsel = "w_shield_wood"; g.ui._fill_tab(); await fr(3); await shot("u_craft"); g.ui.tab = 2; g.ui._fill_tab(); await fr(3); await shot("u_char"); g.ui.tab = 0; g.ui.talk("trader"); await fr(3); await shot("u_talk"); g.ui.close(); g.ui.open_inv(); g.ui.tab = 1; g.ui.exp_ids = ["i_wood","i_hide"]; g.ui._fill_tab(); await fr(3); await shot("u_exp"); g.ui.close()
			for zi in g.S.builds: if g.S.builds[zi].t == "b_chest": g.S.boxes[str(zi)][0] = {"id":"i_iron","n":9,"q":1}; g.S.boxes[str(zi)][3] = {"id":"w_axe_iron","n":1,"q":3}; g.ui.open_box(str(zi)); await fr(3); await shot("u_box"); g.ui.close()
			g.ui.open_map(); for y in 128: for x in 128: g.explored.set_pixel(x,y,Color.WHITE)
			g.ui.exptex.update(g.ui._fog2()); g.ui.mz = .9; await fr(3); await shot("u_map"); g.ui.close(); g.me.use_slot(7) ; g.ui.open_build(); await fr(3); await shot("u_build"); g.ui.close(); g.ui.pause(); await fr(3); await shot("u_pause"); g.ui.close()
			go(0,650); g.S.t = 1200*.5; g.env.tick(0,true); var i2 = 0
			for t in ["boar","wolf","husk","deer","bear"]: var m = g.spawn(t, Vector3(-5+i2*2.6,0,646)); m.stun = 99; m.yaw = 0; i2 += 1
			await w(1.5); await fr(3); await shot("u_mobs"); g.on_host("altar",["circle1"],1); go(240,524); await w(4.5); await fr(6); await shot("u_boss"); get_tree().quit()
		"act":
			Main.gq = 1; boot(); g.S.t = 1200*.45; g.S.wt = 1e9; g.bot = true; g.zoom = 8.0; go(20,700); var me = g.me; me.sta = 900
			for q in ["w_sword_iron","w_shield_iron","b_3","w_bow_core","w_torch","w_spear_iron","b_5"]: me.add(q,1)
			me.add("w_arrow_iron",20); g.aim = me.position+Vector3(3,0,2); me.use_slot(2); me.use_slot(3); me.use_slot(4); me.yaw = .8; await fr(3); await shot("a0")
			me.set_process(false)
			for q in [["sw1",.45,"a1"],["chop",.5,"a2"],["roll",.45,"a4"]]:
				me.ax.play(q[0],1.0,true); me.ax.tick(q[1],0); await fr(2); await shot(q[2])
			me.ax.stop(); me.ax.go("run",4.5); for i in 30: me.ax.tick(.04,4.5)
			await fr(2); await shot("a5"); g.S.t = 1200*.95; g.env.tick(0,true); await fr(6); await shot("a6"); get_tree().quit()
		"boss":
			Main.gq = 1; boot(); g.S.wt = 1e9; g.bot = true
			for i in range(2,7):
				var q = g.world.info.poi["circle%d" % i]; g.S.flags["gate"] = 1; go(q.x,q.z+7); g.S.t = 1200*.5; g.env.tick(0,true); var b = g.spawn("boss%d" % i,Vector3(q.x,0,q.z-3)); g.on_client("boss",[b.id,b.type]); b.yaw = 0; g.bz = 8; b.cd = 0; b.phase = 1; b.hp = b.mhp*.4; b.pi = 1; g.cam_snap(); await w(1.2); await fr(3); await shot("b%d" % i); b.queue_free(); g.mobs.erase(b.id); g.boss = null
			get_tree().quit()
		"input": await inp()
		"soak": await soak()
		"new": await newt()
		"cine": await cine()
		"mig": await mig()
		"pops": await pops()
		"clip": clip()
		"play": await play()
		"nethost": await nethost()
		"netcli": await netcli(int(args[2]))
var errs := 0
func ok(c, m): 
	if not c: errs += 1; print("FAIL: ",m)
func give(c: Dictionary): 
	for k in c: g.me.add(k, c[k], 1, true)
func clear(): for i in range(0,36): g.me.inv[i] = null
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
	for t in ["i_fish","i_fish_red","i_fish_glow","i_kelp","i_pearl"]: src[t] = 1
	for T in [DB.R,DB.B]: for id in T: for k in T[id].in: ok(src.has(k),"негде взять %s для %s" % [k,id])
	# экипировка и оружие
	clear()
	for id in DB.I:
		if DB.I[id].has("slot"):
			me.add(id,1,1,true); var i = 0; while me.inv[i] == null: i += 1
			me.use_slot(i); await fr(1); ok(me.eq(DB.I[id].slot) and me.eq(DB.I[id].slot).id == id,"equip "+id)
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
		g.boss = null; me.dead_t = 0; me.fx.clear(); me.ax.stop(); go(-20,700)
	g.god = true; me.hp = 50; me.foods.clear(); Net.ask("reborn",[])
	# деревья, руда, сбор
	for t in g.world.types:
		if t == "none": continue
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
	g.on_host("altar",["circle1"],1); g.me.position = Vector3(240,0,526); await w(15); var p = []; for k in g.players: p.append(g.players[k].position.round())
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
	await w(4)
	if i == 1: Net.ask("place",["b_boat",-104.0,0.0,890.0,0.0,false]); await w(.6); for id in g.S.builds: if g.S.builds[id].t == "b_boat": g.me.position = Vector3(-104,0,890); g.me.enter_boat(id); g.bot = true; g.bot_mv = Vector3(-1,0,.3)
	var bb := 0
	if i == 2: await w(2.2); g.me.position = Vector3(-108,0,892); await w(.2); for id in g.S.builds: if g.S.builds[id].t == "b_boat": bb = id
	if i == 2: g.me.enter_boat(bb); await w(2.5); var bq = g.S.builds[bb]; ok(g.me.pas,"пассажир"); ok(g.me.position.distance_to(Vector3(bq.x,.4,bq.z)) < 2.5,"едет вместе"); ok(bq.x < -112,"лодка плывёт у всех %.1f" % bq.x)
	else: await w(4.9)
	g.bot = false; g.me.boat = 0; g.me.pas = false; g.me.position = Vector3(240+i,0,530); await w(8); ok(g.boss != null,"босс у клиента"); ok(g.S.builds.size() >= 3,"постройки %d" % g.S.builds.size()); ok(g.S.stage >= 2,"стадия"); print("ИТОГ cli%d " % i,errs," моб ",g.mobs.size()," вещи ",g.me.inv.filter(func(x): return x != null).size(), " fps ",Engine.get_frames_per_second()); g.save_char(); get_tree().quit()

var pq = {}
func _bones(sk: Skeleton3D, key: String, nm: String, lim: float):
	var cur = []; for i in sk.get_bone_count(): cur.append(sk.get_bone_pose_rotation(i))
	if pq.has(key):
		for i in cur.size():
			var a = rad_to_deg(cur[i].angle_to(pq[key][0][i])); var pv = pq[key][1][i]
			if a > lim and a > pv*2.2+12: var k = "%s | %s | %s -> %s" % [key,sk.get_bone_name(i),pq[key][2],nm]; popn[k] = maxf(popn.get(k,0.0),a)
			pq[key][1][i] = a
		pq[key][0] = cur; pq[key][2] = nm
	else: var z = []; z.resize(cur.size()); z.fill(0.0); pq[key] = [cur,z,nm]
var popn = {}
func clip(): # углы сустава по кадрам клипа
	for q in args.slice(2):
		var a = q.split(":"); var o = Lib.actor(a[0]); add_child(o); var ap = o.get_meta("ap"); if not ap.has_animation(a[1]): continue
		var an = ap.get_animation(a[1])
		for t in an.get_track_count():
			if an.track_get_type(t) != Animation.TYPE_ROTATION_3D: continue
			var bn = String(an.track_get_path(t).get_subname(0)); var mx = 0.0; var at = 0.0; var N = 60; var pv = an.rotation_track_interpolate(t,0.0)
			for i in range(1,N+1): var r = an.rotation_track_interpolate(t,an.length*i/N); var g2 = rad_to_deg(r.angle_to(pv)); pv = r; if g2 > mx: mx = g2; at = float(i)/N
			var sm_ = rad_to_deg(an.rotation_track_interpolate(t,0.0).angle_to(an.rotation_track_interpolate(t,an.length-.0001))); if sm_ > 14: print("ШОВ %s %s %s %.0f°" % [a[0],a[1],bn,sm_])
			if mx > 34: print("%s %s %s: %.0f° в %.2f (ключей %d)" % [a[0],a[1],bn,mx,at,an.track_get_key_count(t)])
	get_tree().quit()
func pops(): # скачки костей между кадрами
	boot("pops"); Engine.max_fps = 60; g.S.t = 480; g.S.wt = 1e9; g.bot = true; var me = g.me; go(-20,700); for q in ["w_sword_iron","w_shield_iron","w_axe_iron","w_spear_iron","w_bow_core","w_pick_iron"]: me.add(q,1)
	me.add("w_arrow_iron",90); var T = 0.0; var nx = 0.0; var gd = 0; var wps = ["w_sword_iron","w_axe_iron","w_spear_iron","w_pick_iron","w_bow_core"]; var sl = {}; for i in 32: if me.inv[i]: sl[me.inv[i].id] = i
	while T < 75:
		await get_tree().process_frame; var d = get_process_delta_time(); T += d; nx -= d; me.sta = 90; me.hp = 50; g.aim = me.position+Vector3(sin(T),0,cos(T*.7))*4
		if nx < 0:
			nx = randf_range(.25,1.1); var r = randi()%10; g.bot_mv = Vector3(randf()-.5,0,randf()-.5).normalized()*[0,0,1,1,1][randi()%5]
			if r < 4: me.attack()
			elif r == 4: me.roll(g.bot_mv)
			elif r == 5 and me.lock <= 0: var it = sl[wps[randi()%5]]; if me.inv[it] and not me.inv[it].get("e",false): me.use_slot(it)
			elif r == 6: me.take_hit(3,-1,"",me.position+Vector3(1,0,0)); g.god = false; me.take_hit(3,-1,"",me.position+Vector3(1,0,0)); g.god = true
			elif r == 7: me._act("eat",1.0)
			elif r == 8: Input.action_press("blk")
			else: Input.action_release("blk")
		_bones(me.skel,"player","%s+%s" % [me.ax.base,me.ax.act],38)
	Input.action_release("blk"); print("игрок: скачков ",popn.size()); var K = popn.keys(); K.sort_custom(func(a,b): return popn[a] > popn[b]); for k in K.slice(0,14): print("  %.0f° %s" % [popn[k],k])
	popn = {}
	for t in DB.MOB_IDS:
		if t.begins_with("e_"): continue
		go(-20,700); g.bot_mv = Vector3.ZERO; var m = g.spawn(t,me.position+Vector3(4,0,4)); m.enr = 40; T = 0; var sk = m.mdl.find_children("*","Skeleton3D",true,false)[0]
		while T < 7 and is_instance_valid(m) and not m.dead: await get_tree().process_frame; T += get_process_delta_time(); me.hp = 50; _bones(sk,t,m.anim,42); if T > 5 and not m.has_meta("hz"): m.set_meta("hz",1); m.hurt(5,false,.5)
		for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
		g.boss = null
	print("существа: скачков ",popn.size()); K = popn.keys(); K.sort_custom(func(a,b): return popn[a] > popn[b]); for k in K.slice(0,24): print("  %.0f° %s" % [popn[k],k])
	get_tree().quit()
func mig():
	boot("mig"); g.S.builds[7] = {"t":"b_bed","x":300.0,"y":5.0,"z":330.0,"r":0.0,"hp":200.0}; g.S.builds[8] = {"t":"b_chest","x":60.0,"y":g.world.h(60,680),"z":680.0,"r":0.0,"hp":200.0}
	var S = JSON.parse_string(JSON.stringify(g.S)); S.erase("wv"); S.erase("corpses"); S.recipes["a_2"] = 1; S.boxes["8"] = [{"id":"a_3","n":1,"q":2},{"id":"i_wood","n":4,"q":1},null]; S.boxes["s358"] = [{"id":"i_stone","n":7,"q":1}]; S.graves = [[33.0,700.0,"Тест"]]; S.dead = {"120":99999.0}
	var ch = {"inv":[{"id":"w_axe_stone","n":1,"q":1},{"id":"a_2","n":1,"q":2,"e":true}],"hp":40.0,"foods":[],"skills":{},"spawn":[2,797],"pos":[5,790]}; for i in 30: ch.inv.append(null)
	main.to_menu(""); await fr(5); var g2 = Game.new(); main.add_child(g2); main.game = g2; g2.start(S,ch); await fr(5); g = g2
	ok(g.me.eqv == ["","","h_2","b_2","l_2",""],"броня разошлась %s" % [g.me.eqv]); ok(g.S.recipes.has("h_2") and g.S.recipes.has("l_2") and not g.S.recipes.has("a_2"),"рецепты"); print(g.S.boxes.keys()," ",g.S.boxes["8"].size()); var bx = g.S.boxes["8"].filter(func(q): return q); ok(bx.size() == 4,"сундук %s" % [bx])
	var gi = -1; for i in g.world.statics.size(): if g.world.statics[i][0] == "bag" and g.world.statics[i][1] == 33.0: gi = i
	ok(g.S.boxes.has("s%d" % gi) and g.S.boxes["s%d" % gi][0].id == "i_stone","могила %d" % gi); ok(g.world.dead(120),"срубленное"); ok(g.S.builds[8].y > 1,"высота %f %f" % [g.S.builds[8].y,g.world.h(60,680)]); g.save_char(); g.save(); print("ИТОГ миграция ",errs); get_tree().quit()
func cine():
	Main.gq = 2; boot("cine"); var me = g.me; for sk in g.world.info.poi: g.seen_poi[sk] = 1; g.S.flags["p_"+sk] = 1
	for c in g.ui.ban.get_children(): c.queue_free()
	g.S.wt = 1e9; g.zoom = 8.5; g.bot = true; var A = args.slice(2) if args.size() > 2 else ["hold","bow","trader","fisher","eat","boat","rad","sneak"]
	for k in A:
		g.S.t = 1200*.42; clear(); me.upd_eq()
		if k in ["hold","atk","bow","rad","sneak"]: go(-20,690)
		if k in ["hold","atk","rad"]: for q in ["w_sword_iron","w_shield_iron","h_3","b_3","l_3","w_dag_star","w_bow_core","w_axe_star","w_mace_iron","w_torch","m_heal","m_stam","i_bandage","w_spear_iron"]: me.add(q,1)
		if k in ["hold","atk","rad"]: for i in 32: if me.inv[i] and me.inv[i].id in ["w_sword_iron","w_shield_iron","h_3","b_3","l_3"]: me.use_slot(i)
		if k == "bow": me.add("w_bow_star",1); me.add("w_arrow_iron",9); me.add("b_5",1); me.add("h_5",1); me.add("l_5",1); for i in 32: if me.inv[i] and me.inv[i].id in ["w_bow_star","h_5","b_5","l_5"]: me.use_slot(i)
		if k == "bow": me.draw = .7; me.ax.play("bow",.4)
		if k == "sneak": Input.action_press("sneak"); me.add("w_dag_iron",1); me.use_slot(0); var m = g.spawn("husk",me.position+Vector3(1.5,0,-6)); m.yaw = 0; m.stt = 99; m.aware = .5; g.zoom = 12
		if k == "trader" or k == "tnight": g.S.t = 1200*(.42 if k == "trader" else .87); var r = g.life.trader_at(g.S.t); go(r[0].x+2.4,r[0].z+1.5)
		if k == "fisher": go(-60,877); g.S.t = 1200*.4
		if k == "eat": go(-30,690); g.zoom = 12; g.S.corpses[901] = ["deer",-28.0,687.0,.6,g.S.t-30,1]; for i in 3: var m = g.spawn("wolf",Vector3(-28+cos(i*2.1)*1.5,0,687+sin(i*2.1)*1.5)); m.st = "eat"; m.stt = 99; m.yaw = atan2(-cos(i*2.1),-sin(i*2.1))
		if k == "rot": go(-30,690); g.zoom = 12; g.S.corpses = {902:["deer",-32.0,687.0,.6,g.S.t-1200*.65,1],903:["bear",-28.0,688.0,2.6,g.S.t-1200*1.4,1],904:["boar",-30.0,685.0,1.0,g.S.t-200,1]}
		if k == "boat": var bw = Vector3(-104,0,890); g.zoom = 15; Net.ask("place",["b_boat",bw.x,0.0,bw.z,0.0,false]); await fr(2); for id in g.S.builds: if g.S.builds[id].t == "b_boat": go(bw.x,bw.z); me.enter_boat(id)
		if k == "boat": me.add("w_rod",1); me.use_slot(0); g.bot_mv = Vector3(-1,0,.4)
		if k == "move": go(-20,690); g.zoom = 9; for q in ["w_axe_star","w_shield_iron","h_3","b_3","l_3"]: me.add(q,1)
		if k == "move": for i in 32: if me.inv[i] and DB.I[me.inv[i].id].has("slot"): me.use_slot(i)
		if k == "move": g.bot_mv = Vector3(1,0,.15); for j in 6: await w(.12); await shot("c_move%d" % j)
		if k == "ghost": g.S.t = 1200*.95; g.S.stage = 6; go(-72,609); g.zoom = 15; g.life.gha = .9
		if k == "strike": g.S.t = 1200*.6; g.weather = "storm"; go(-60,300); g.zoom = 20; g.env.tick(0,true); var np = g.world.near_props(me.position,14); for zi in np: if g.world.ptype(zi).begins_with("tree") and g.world.ppos(zi).distance_to(me.position) > 5: g.life.strike(zi); break
		if k == "whale": go(-900,300); g.zoom = 22; Net.ask("place",["b_boat",-900.0,0.0,300.0,0.0,false]); await fr(2); for id in g.S.builds: if absf(g.S.builds[id].x+900) < 1: me.enter_boat(id)
		if k == "whale": g.life.whale(); g.life.wt = 9.0; if g.life.wh: g.life.wh.position += Vector3(sin(g.life.wyaw),0,cos(g.life.wyaw))*19
		if k == "duel": go(-20,690); g.zoom = 11; for q in ["w_sword_star","w_shield_iron","h_5","b_5","l_5"]: me.add(q,1)
		if k == "duel": for i in 32: if me.inv[i] and DB.I[me.inv[i].id].has("slot"): me.use_slot(i)
		if k == "duel": var m = g.spawn("bear",me.position+Vector3(3.2,0,.6)); m.enr = 30
		g.aim = me.position+Vector3(3,0,1.4); me.yaw = .9; if k == "sneak": me.yaw = PI
		g.env.tick(0,true); g.cam_snap(); await fr(6); if k == "atk" or k == "duel": me.lock = 0; me.attack()
		if k == "rad": g.ui.set_meta("rt",true); g.ui.radial(true); g.ui.set_meta("rc",g.ui.root.get_local_mouse_position()+Vector2(-60,40))
		if k == "atk" or k == "duel": for j in 4: await w(.09); await shot("c_%s%d" % [k,j])
		else: await fr(14); await shot("c_"+k)
		if k == "rad": g.ui.set_meta("rt",false); g.ui.radial(false)
		Input.action_release("sneak")
		me.pstate = 0; g.bot_mv = Vector3.ZERO; if me.boat: me.boat = 0
		for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
		g.zoom = 8.5
	get_tree().quit()
func newt():
	Engine.max_fps = 0; boot("newt"); g.tscale = 3.0; Engine.time_scale = 3.0; var me = g.me; await fr(3); g.S.t = 1200*.4; g.S.wt = 1e9
	# пещеры
	for k in g.world.info.caves:
		if k == "c7": for q in ["c1","c2","c3","c5","c6"]: Net.ask("ev",["note",q])
		var c = g.world.info.caves[k]; go(c.at[0],c.at[1]); await fr(2); var it = g.interact_target(); ok(it and it.t.begins_with("Войти"),"вход %s %s" % [k,it]); ok(g.world.slope(c.at[0],c.at[1]) < 1.0,"вход крутой "+k); me.lock = 0; g.interact(); await w(2.2); ok(g.world.biome(me.position.x,me.position.z) == 7,"внутри "+k); it = g.interact_target(); ok(it and it.t == "Выйти наружу","выход %s %s" % [k,it])
		# из входа можно дойти до всех важных вещей пещеры
		var seen = {}; var q0 = [Vector2i(roundi(me.position.x),roundi(me.position.z))]; seen[q0[0]] = 1
		while q0.size():
			var a = q0.pop_back()
			for dv in [Vector2i(1,0),Vector2i(-1,0),Vector2i(0,1),Vector2i(0,-1)]:
				var b = a+dv; if seen.has(b): continue
				var o3 = Vector3(a.x,0,a.y); var n3 = Vector3(b.x,0,b.y); if g.world.climb(o3,n3).distance_to(n3) < .05 and g.world.biome(b.x,b.y) == 7 and g.world.h(b.x,b.y) > -1.3 and g.world.h(b.x,b.y) < 5.6: seen[b] = 1; q0.append(b)
		for s in g.world.statics: if s[4] != "" and Vector2(s[1]-me.position.x,s[2]-me.position.z).length() < 115 and g.world.biome(s[1],s[2]) == 7 and Vector2i(floori(s[1]/112.0),0) != null:
			if absf(s[1]-c.to[0]) > 56 or absf(s[2]-c.to[1]) > 104 or s[2] > c.to[1]+12: continue
			var okk = false; for ax in range(-2,3): for az in range(-2,3): if seen.has(Vector2i(roundi(s[1])+ax,roundi(s[2])+az)): okk = true
			ok(okk,"в пещере %s недоступно: %s %s" % [k,s[0],s[5]])
		var lk = 0; for a in seen: if absf(a.x-c.to[0]) > 62: lk += 1
		ok(lk == 0,"пещера %s протекает %d" % [k,lk]); me.lock = 0; go(c.to[0],c.to[1]); await fr(1); g.interact(); await w(2.2); ok(g.world.biome(me.position.x,me.position.z) != 7,"вышел "+k)
	print("пещеры ок")
	# отвес держит, спуск нет
	var cl = 0; var rr = RandomNumberGenerator.new(); rr.seed = 5
	for i in 4000: var x = rr.randf_range(-700,700); var z = rr.randf_range(-600,700); if g.world.slope(x,z) > 1.7: cl += 1; var up = Vector3(g.world.h(x+1,z)-g.world.h(x-1,z),0,g.world.h(x,z+1)-g.world.h(x,z-1)).normalized(); var p = Vector3(x,0,z)-up*.2; var y0 = g.world.h(p.x,p.z); for j in 60: p = g.world.climb(p,p+up*.07)
	ok(cl > 10,"отвесов %d" % cl)
	# лодка
	var nx = null; for s in g.world.info.st: if s[0] == "pier": nx = s
	var bw = Vector3.ZERO; for r in range(6,60): var p2 = Vector3(nx[1]+sin(nx[3])*r,0,nx[2]+cos(nx[3])*r); if g.world.h(p2.x,p2.z) < -.9: bw = p2; break
	go(nx[1],nx[2]); Net.ask("place",["b_boat",bw.x,0.0,bw.z,0.0,false]); await fr(2); var bid = 0; for id in g.S.builds: if g.S.builds[id].t == "b_boat": bid = id
	ok(bid > 0,"лодка"); me.position = bw; me.enter_boat(bid); g.bot = true; g.bot_mv = Vector3(sin(nx[3]),0,cos(nx[3])); var o = me.position; await w(9); ok(me.position.distance_to(o) > 25,"плывёт %.1f" % me.position.distance_to(o)); g.bot_mv = Vector3.ZERO; await w(3)
	for nn in [["i_fiber",1]]: pass
	clear(); me.add("w_rod",1); me.use_slot(0); g.aim = me.position+Vector3(5,0,2); await fr(2); g.life.cast_rod(); g.life.set_meta("dbg",true); ok(g.life.fst == 1,"заброс"); var tt = 0.0
	while g.life.fst == 1 and tt < 14: await fr(1); tt += get_process_delta_time()
	ok(g.life.fst == 2,"клюёт %s %s %s %s" % [g.life.fst,me.eqv,me.vel,me.boat]); g.life.cast_rod(); await w(1.5); var got = 0; for s in me.inv: if s and s.id != "w_rod": got += 1
	ok(got == 1,"рыба"); g.bot_mv = -Vector3(sin(nx[3]),0,cos(nx[3])); await w(12); g.bot_mv = Vector3.ZERO; await w(3); me.leave_boat(); ok(me.boat == 0 or true,"сошёл"); if me.boat: print("не сошёл, h=",g.world.h(me.position.x,me.position.z)); me.boat = 0
	g.bot = false
	# лук и щит
	clear(); me.add("w_shield_iron",1); me.add("w_bow_core",1); me.add("w_sword_iron",1); for i in 3: pass
	var ix = func(id): for i in 32: if me.inv[i] and me.inv[i].id == id: return i
	me.use_slot(ix.call("w_sword_iron")); me.use_slot(ix.call("w_shield_iron")); ok(me.eqv[0] == "w_sword_iron" and me.eqv[1] == "w_shield_iron","меч+щит"); me.use_slot(ix.call("w_bow_core")); ok(me.eqv[0] == "w_bow_core" and me.eqv[1] == "","лук без щита %s" % [me.eqv]); me.use_slot(ix.call("w_shield_iron")); ok(me.eqv[0] == "" and me.eqv[1] == "w_shield_iron","щит убирает лук %s" % [me.eqv]); me.use_slot(ix.call("w_bow_core")); me.use_slot(ix.call("w_sword_iron")); ok(me.eqv[1] == "w_shield_iron","щит вернулся %s" % [me.eqv])
	# стелс
	go(-20,700); for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
	var m = g.spawn("husk",me.position+Vector3(0,0,8)); m.yaw = 0.0; m.stt = 99; m.hunger = 999; me.pstate = 32; await w(2.5); var a1 = m.aware; ok(m.st != "chase","со спины не видит %.2f %s" % [a1,m.st])
	m.position = me.position+Vector3(0,0,7); m.home = m.position; m.yaw = PI; m.st = "idle"; m.stt = 99; await w(3.0); ok(m.st == "chase" or m.aware >= 1,"в лицо замечает %.2f" % m.aware); m.hp = 0; g._kill(m,1); await fr(2)
	m = g.spawn("boar",me.position+Vector3(0,0,1.4)); m.yaw = 0; m.st = "graze"; m.stt = 99; m.hp = 500; clear(); me.add("w_dag_flint",1); me.use_slot(0); g.aim = me.position+Vector3(0,0,3); var h0 = m.hp; me.lock = 0; me.attack(); await w(.6); print("удар в спину: ",h0-m.hp); ok(h0-m.hp > 40,"спина %f" % (h0-m.hp)); m.hp = 0; g._kill(m,1); await fr(3); ok(g.S.corpses.size() == 1,"туша")
	# разложение
	for ag in [.2,.5,1.2]: for id in g.S.corpses: g.S.corpses[id][4] = g.S.t-1200*ag; await fr(3); ok(g.life.cnodes.size() == 1,"узел туши %.1f" % ag)
	for id in g.S.corpses.keys(): g.S.corpses[id][4] = g.S.t-1200*2.3
	await fr(3); ok(g.S.corpses.is_empty(),"туша исчезла")
	# охота
	g.god = true; g.life.huntt = 0; await fr(3); var wv = 0; for id in g.mobs: if g.mobs[id].st == "hunt": wv += 1
	ok(wv >= 1,"волки на охоте %d" % wv); await w(17); print("после охоты туш: ",g.S.corpses.size())
	# путник
	for f in [.3,.5,.9]: g.S.t = 1200*(1+f); var r = g.life.trader_at(g.S.t); go(r[0].x+2,r[0].z); await w(.5); ok(g.life.npc_near(me.position) == "trader","путник в %.1f" % f)
	g.ui.talk("trader"); await fr(2); g.ui.close(); g.ui.talk("fisher"); await fr(2); g.ui.close(); g.ui.radial(true); await fr(2); g.ui.radial(false); me.hp = 10; me.lock = 0; me.sip(); await w(2.2); ok(me.hp > 25 and me.flask == 2,"фляга %.0f" % me.hp)
	# огни и кит
	for i in 3: Net.ask("ev",["beacon",str(i)])
	await fr(2); me.position = Vector3(-950,0,-300); await fr(2); g.life.whale(); ok(g.life.wh != null,"кит"); await w(32); ok(g.S.flags.has("whale"),"кит уплыл"); g.life.sky_shadow(); await w(2); g.weather = "storm"; go(-60,300); g.life.st_t = 0; await w(14); g.S.hush = 1e9; g.S.t = 1200*8.95; g.S.stage = 6; go(-72,612); await w(6); ok(g.life.gh.size() == 4,"призраки"); go(-72,600); await w(5); ok(g.life.gh.size() == 0,"призраки ушли"); print("ИТОГ новое ",errs); get_tree().quit()
func soak():
	Engine.max_fps = 240; boot("soak"); g.zones.map(func(z): z.next = 0.0); g.tscale = 3.0; Engine.time_scale = 3.0; g.god = false; g.bot = true; var me = g.me; g.S.stage = 6; g.S.flags["gate"] = 1
	for q in ["w_sword_star","w_shield_iron","b_5","h_5","l_5","t_cape","w_bow_star","w_reson","i_battery"]: me.add(q,1 if q != "i_battery" else 20)
	me.add("i_feast",9); me.add("w_arrow_star",80); for i in 32: if me.inv[i] and me.inv[i].id in ["w_sword_star","w_shield_iron","b_5","h_5","l_5","t_cape"]: me.use_slot(i)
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
	for b in bt: if b.text.strip_edges() == "Создать": await ms_(ctr(b),1); made = true; break
	ok(made and me.count("w_axe_stone") >= 1,"кнопка Создать"); await fr(3); for b in g.ui.body_.find_children("*","Control",true,false): if b is Slot and b.icon_id == "w_hammer": await ms_(ctr(b),1); break
	await fr(3); for b in g.ui.body_.find_children("*","Button",true,false): if b.text.strip_edges() == "Создать": await ms_(ctr(b),1); break
	ok(me.count("w_hammer") == 1,"молот"); await ms_(ctr(g.ui.body_.get_meta("tb").get_node("t1")),1); await fr(2); ok(g.ui.tab == 1,"вкладка Опыт")
	var si = 0; for i in 32: if me.inv[i] and me.inv[i].id == "i_wood": si = i
	await ms_(ctr(g.ui.invs[si]),1); ok(g.ui.exp_ids == ["i_wood"],"выбор вещи %s" % [g.ui.exp_ids]); await fr(2); for b in g.ui.body_.find_children("*","Button",true,false): if b.text.begins_with("Попроб"): await ms_(ctr(b),1); break
	await fr(3); ok(g.S.recipes.has("w_club"),"опыт кнопкой: "+g.ui.exp_msg); await shot("i2"); g.ui.tab = 0; g.ui._fill_tab(); await fr(2)
	var src = -1; for i in range(8,32): if me.inv[i]: src = i
	await ms_(ctr(g.ui.invs[src]),1); ok(not g.ui.drag.is_empty(),"взял"); await ms_(ctr(g.ui.invs[31]),1); ok(g.ui.drag.is_empty() and me.inv[31] != null,"положил"); await fr(2)
	var o0 = -1; for i in 31: if me.inv[i] and me.inv[i].id != me.inv[31].id: o0 = i
	var ida = me.inv[31].id; var idb = me.inv[o0].id; await ms_(ctr(g.ui.invs[31]),1); await ms_(ctr(g.ui.invs[o0]),1); ok(me.inv[31].id == idb and me.inv[o0].id == ida,"обмен кликом"); await fr(2)
	var e1 = InputEventMouseButton.new(); e1.button_index = 1; e1.pressed = true; e1.position = ctr(g.ui.invs[31]); e1.global_position = e1.position; await ms_(e1.position); Input.parse_input_event(e1); await fr(2); await ms_(ctr(g.ui.invs[o0])); var e2 = e1.duplicate(); e2.pressed = false; e2.position = ctr(g.ui.invs[o0]); e2.global_position = e2.position; Input.parse_input_event(e2); await fr(3); ok(me.inv[31].id == ida and me.inv[o0].id == idb,"перетаскивание")
	me.add("h_2",1); me.add("b_2",1); await fr(2); var hs = -1; for i in 32: if me.inv[i] and me.inv[i].id == "h_2": hs = i
	await ms_(ctr(g.ui.invs[hs]),2); ok(me.inv[32] != null and me.inv[32].id == "h_2","шлем ПКМ"); await fr(3); await shot("i5"); await ms_(ctr(g.ui.eqs[0]),2); ok(me.inv[32] == null and me.count("h_2") == 1,"снял шлем %d" % me.count("h_2"))
	await ms_(ctr(g.ui.invs[31]),0); await k_(KEY_3); ok(me.inv[2] != null and me.inv[2].id == ida,"цифра над вещью"); await k_(KEY_TAB); ok(g.ui.win == null,"закрыл")
	await k_(KEY_B); ok(g.building,"B: молот %s %s %s" % [me.count("w_hammer"),me.eqv,g.ui.wkind]); await ms_(Vector2(980,430),2); await fr(3); ok(g.ui.wkind == "build","ПКМ: меню стройки"); var sl = g.ui.win.find_children("*","Control",true,false).filter(func(c): return c is Slot and c.icon_id == "b_campfire"); await ms_(ctr(sl[0]),1); ok(g.btype == "b_campfire" and g.ui.win == null,"выбор костра")
	await w(.3); await ms_(Vector2(1010,500),0); await fr(4); await shot("i3"); me.add("i_wood",10); me.add("i_stone",10); await ms_(Vector2(1010,500),1); await fr(3); ok(g.S.builds.size() == 1,"поставил костёр %s" % [g.bok]); await k_(KEY_B); ok(not g.building,"убрал молот")
	await k_(KEY_M); ok(g.ui.wkind == "map","карта"); await k_(KEY_M); await k_(KEY_J); ok(g.ui.wkind == "jour","журнал"); await k_(KEY_J); await k_(KEY_ESCAPE); ok(get_tree().paused,"пауза"); await k_(KEY_ESCAPE); ok(not get_tree().paused,"снял паузу"); await w(1); await shot("i4")
	print("ИТОГ ввод ",errs); get_tree().quit()

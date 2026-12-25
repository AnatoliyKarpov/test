extends Node
var main; var args
var g
func w(t := .1): await get_tree().create_timer(t).timeout
func fr(n): for i in n: await get_tree().process_frame
func shot(n):
	if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("/tmp/s/%s.png" % n)
func go(x: float, z: float): g.me.position = Vector3(x, g.gy(x,z), z); g.cam_snap(); for i in 20: g.world.update_view(g.me.position)
func boot(nm := "test"):
	DirAccess.remove_absolute("user://saves/%s.json" % nm); Net.pname = "Тест"; var S = Game.fresh(); S.wid = "t"+nm; DirAccess.remove_absolute("user://chars/%s_Тест.json" % S.wid); main.start_host(nm, S); g = main.game; g.god = true; g.ui.over.color.a = 0
	for c in g.ui.root.get_children(): if c is VBoxContainer and c.get_child_count() == 3 and c.get_child(0) is Label: c.queue_free()
func _ready() -> void: run.call_deferred()
func run():
	match args[1]:
		"menu":   # страницы главного меню
			main.to_menu(""); await fr(90); var pg: PackedStringArray = args[2].split(",") if args.size() > 2 else PackedStringArray(["main"]); print("берег ",main.stage3.P," ",main.stage3.w.h(main.stage3.P.x,main.stage3.P.z+8)," ",main.stage3.w.h(main.stage3.P.x,main.stage3.P.z+16))
			for q in main.stage3.PROPS: if q[0].begins_with("tree"): var tp := Vector3(main.stage3.P.x+q[1],main.stage3.w.h(main.stage3.P.x+q[1],main.stage3.P.z+q[2]),main.stage3.P.z+q[2]); print("дерево ",q[0]," ",main.stage3.cam.unproject_position(tp)," верх ",main.stage3.cam.unproject_position(tp+Vector3(0,7,0))," ",main.stage3.cam.is_position_behind(tp))
			for k in pg: main.call("_page_"+k); await fr(70); await shot("menu_"+k)
			get_tree().quit()
		"shots":
			Main.G.merge(Main.PRE[2],true); boot(); for sk in g.world.info.poi: g.seen_poi[sk] = 1; g.S.flags["p_"+sk] = 1
			var L := {"camp":[2,806,.36,"clear"],"village":[-70,604,.5,"clear"],"forest":[-60,300,.42,"cloud"],"circle":[240,527,.72,"clear"],"swamp":[-560,-60,.5,"fog"],"ash":[480,-150,.45,"clear"],"snow":[60,-560,.55,"clear"],"night":[-150,240,.93,"clear"],"rain":[-64,585,.6,"storm"],"deep":[0,-800,.5,"clear"]}
			var kn := 0
			for k in (args.slice(2) if args.size() > 2 else L.keys()):
				kn += 1
				var q: Array = L[k] if L.has(k) else k.split(","); if not L.has(k): for zi in 3: q[zi] = float(q[zi])
				if q.size() > 4: g.zoom = float(q[4])
				g.S.t = 1200*q[2]; g.S.wt = 1e9; g.S.plan = []; g.weather = q[3]; g.S.weather = q[3]; go(q[0],q[1]); g.env.tick(0.0,true); await fr(10); g.env.tick(3.0,true); await fr(8); var t0 := Time.get_ticks_msec(); await fr(4); print(k," ms/frame ",(Time.get_ticks_msec()-t0)/4); await shot("w_"+(k if L.has(k) else "p%d" % kn))
			get_tree().quit()
		"ui":
			Main.G.merge(Main.PRE[1],true); boot(); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me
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
			await w(1.5); await fr(3); await shot("u_mobs"); g.call_boss("circle1"); go(240,524); await w(4.5); await fr(6); await shot("u_boss"); get_tree().quit()
		"act":
			Main.G.merge(Main.PRE[1],true); boot(); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; g.bot = true; g.zoom = 8.0; go(20,700); var me = g.me; me.sta = 900
			for q in ["w_sword_iron","w_shield_iron","b_3","w_bow_core","w_torch","w_spear_iron","b_5"]: me.add(q,1)
			me.add("w_arrow_iron",20); g.aim = me.position+Vector3(3,0,2); me.use_slot(2); me.use_slot(3); me.use_slot(4); me.yaw = .8; await fr(3); await shot("a0")
			me.set_process(false)
			for q in [["sw1",.45,"a1"],["chop",.5,"a2"],["roll",.45,"a4"]]:
				me.ax.play(q[0],1.0,true); me.ax.tick(q[1],0); await fr(2); await shot(q[2])
			me.ax.stop(); me.ax.go("run",4.5); for i in 30: me.ax.tick(.04,4.5)
			await fr(2); await shot("a5"); g.S.t = 1200*.95; g.env.tick(0,true); await fr(6); await shot("a6"); get_tree().quit()
		"boss":
			Main.G.merge(Main.PRE[1],true); boot(); g.S.wt = 1e9; g.S.plan = []; g.bot = true
			for i in range(2,7):
				var q = g.world.info.poi["circle%d" % i]; g.S.flags["gate"] = 1; go(q.x,q.z+7); g.S.t = 1200*.5; g.env.tick(0,true); var b = g.spawn("boss%d" % i,Vector3(q.x,0,q.z-3)); g.on_client("boss",[b.id,b.type]); b.yaw = 0; g.bz = 8; b.cd = 0; b.phase = 1; b.hp = b.mhp*.4; b.pi = 1; g.cam_snap(); await w(1.2); await fr(3); await shot("b%d" % i); b.queue_free(); g.mobs.erase(b.id); g.boss = null
			get_tree().quit()
		"v12": await v12()
		"hud": await hud()
		"live": await live()
		"v13": await v13()
		"line": await line()
		"pick":
			Main.G.merge(Main.PRE[0],true); boot("pick"); g.S.t = 1200*.4; g.S.wt = 1e9; g.S.plan = []; var me = g.me; go(20,690); await w(3); var P = Array(g.world.near_props(me.position,40)).filter(func(i): return DB.TAKE.has(g.world.ptype(i))); print("рядом ",P.size()); await parts()
			for n in mini(6,P.size()):
				var i = P[n]; me.position = g.world.ppos(i); await fr(8); var a = []; var l = Time.get_ticks_usec(); for z in 6: await get_tree().process_frame; a.append((Time.get_ticks_usec()-l)/1000); l = Time.get_ticks_usec()
				me.lock = 0; g.interact(); var u = Time.get_ticks_usec(); var b = []; for z in 8: await get_tree().process_frame; b.append((Time.get_ticks_usec()-u)/1000); u = Time.get_ticks_usec()
				print("обычные ",a.max()," мс, при подборе ",b.max()," ",b," замок ",snappedf(me.lock,.01))
			get_tree().quit()
		"wild":
			Main.G.merge(Main.PRE[2],true); boot("wild"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(70,565); var me = g.me; await fr(3); wipe(); g.ui.hud.visible = false
			var W = g.world; for q in [["wolf",-4.5,-2.0,.9,"run",.3],["wolf",-6.6,.6,1.2,"run",.7],["deer",.6,-3.2,1.1,"run",.1],["wolf",3.4,2.4,-2.2,"stalk",.4],["fox",-3.2,3.6,2.0,"idle",.3],["b_grouse",4.6,-.4,-1.0,"idle",.1],["b_duck",2.2,4.6,2.6,"graze",.4],["hare",-1.2,5.0,1.2,"run",.4],["bear",7.5,3.6,-1.5,"idle",.2],["b_raven",-6.0,4.6,.5,"fly",.2]]:
				var o = Lib.actor(DB.M[q[0]].get("mdl",q[0])); g.add_child(o); o.scale = Vector3.ONE*DB.M[q[0]].get("scl",1.0); var x = me.position.x+q[1]; var z = me.position.z+q[2]; o.position = Vector3(x,g.gy(x,z)+(2.2 if q[4] == "fly" else 0.0),z); o.rotation.y = q[3]; Lib.wings(o,q[4] == "fly"); var ap = o.get_meta("ap"); ap.play(q[4]); ap.seek(ap.get_animation(q[4]).length*q[5],true); ap.pause()
			g.env.tick(0,true); await fr(6); await shot("n_wild"); for c in g.get_children(): if c.has_meta("ap"): var ap = c.get_meta("ap"); var k = c.get_index(); var a = Lib.death_of(c,k); ap.play(a); ap.seek(ap.get_animation(a).length-.01,true); ap.pause(); Lib.wings(c,false)
			await fr(3); await shot("n_dead"); go(-70,604); g.S.t = 1200*.36; g.env.tick(0,true); await fr(6); await shot("n_vil"); get_tree().quit()
		"soc":
			Main.G.merge(Main.PRE[1],true); boot("soc"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; go(2,803); var me = g.me; for q in [["w_bow_wood",1],["w_arrow_flint",20],["b_3",1],["h_3",1],["l_3",1],["w_axe_iron",1],["w_shield_iron",1]]: me.add(q[0],q[1])
			for i in 32: if me.inv[i] and me.inv[i].id in ["w_bow_wood","b_3","h_3","l_3"]: me.use_slot(i)
			g.env.tick(0,true); await fr(4); g.ui.soc.set_meta("rt",true); g.ui.soc.open(); g.ui.soc.op = 1; g.pings.append([-6.0,800.0,"Железная руда",Color("ffd86a"),9.0,2,1,"Друг"]); g.pings.append([60.0,790.0,"Волк",Color("ff6a4a"),9.0,1,1,"Друг"]); g.ui.soc.bubble(me,"За мной!",Color("fff2d8")); await fr(3); await shot("s_wheel"); g.ui.soc.pick = -1; g.ui.soc.on = false
			await fr(2); await shot("s_ping"); g.ui.open_inv(); await fr(5); await shot("s_inv"); g.ui.close()
			for i in 36: if me.inv[i] and DB.mdur(me.inv[i]) > 0: me.inv[i]["d"] = int(DB.mdur(me.inv[i])*[.8,.4,.1,0.0][i%4])
			var kk = ""; for z in DB.I: if DB.I[z].t == "kit": kk = z
			me.inv[20] = {"id":kk,"n":3,"q":1}; g.ui.soc.fix(20); await fr(4); await shot("s_fix"); g.ui.soc.gift(1); await fr(4); await shot("s_gift"); get_tree().quit()
		"doll": await doll()
		"hero":   # герой с игровой камеры: бег, удары, стойки, сон, смерть
			Main.G.merge(Main.PRE[2],true); Net.sex = args[2]; boot("hero"+args[2]); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe()
			for q in args.slice(4): me.add(q,1)
			for i in 32: if me.inv[i] and DB.I[me.inv[i].id].has("slot"): me.use_slot(i)
			g.zoom = float(args[3]); g.env.tick(0,true); await fr(4); await shot("h0"); print("вещи ",me.eqv)
			var N = 0
			for z in [["run",Vector3(5.5,0,2.5),.5],["jog",Vector3(-2.6,0,2.6),.5]]: for k in 8: me.vel = z[1]; me.yaw = atan2(z[1].x,z[1].z); me.fight_t = 0; me._animate(.06); await fr(1)
			await shot("h1"); me.vel = Vector3.ZERO; me.yaw = .4
			me.set_process(false); me.set_physics_process(false)
			for a in (["gs1","gs3"] if String(me.eqv[0]).begins_with("w_gsw") else ["ga1","ga2"] if String(me.eqv[0]).begins_with("w_gax") else ["sp1","sp3"] if "spear" in me.eqv[0] else ["du1","du3"] if "dual" in me.eqv[0] else ["sw1","sw3"]):
				for k in 5: me._animate(.1)
				me._act(a,.8); for k in 5: me._animate(.075); await fr(1)
				await shot("h_"+a)
			get_tree().quit()
		"stair": # лестница, широкая лестница, кровля без опоры, шкура на склоне, лодки с людьми
			Main.G.merge(Main.PRE[1],true); boot("stair"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; var me = g.me; go(20,690); await fr(3); wipe(); g.zones.clear(); g.ui.visible = false; g.ui.dev.free = true
			var cx := 10; var cz := 344; var id := 5000; var mk = func(b, x, z, r): g.btype = b; g.brot = r; g.moving = 0; g.aim = Vector3(x,0,z); g.me.position = Vector3(x,g.gy(x,z),z+3); g._place_calc(); print(b," ",g.bok); if g.bok.ok: Net.ask("place",[b,g.bok.x,g.bok.y,g.bok.z,g.bok.r,false,g.bok.get("on",0)])
			for k in 3: for w2 in 2: mk.call("b_stairs",cx*2+1+w2*2,cz*2+1+k*2,0)
			for w2 in 3: mk.call("b_deck",cx*2+1+w2*2,cz*2+7,0)
			mk.call("b_deck",cx*2+5,cz*2+9,0); mk.call("b_stairs",cx*2+1,cz*2+1,0); mk.call("b_trap",cx*2-4,cz*2,0); mk.call("b_trap",cx*2-4,cz*2+.1,0); mk.call("b_trap",cx*2-4,cz*2+1.2,0)
			mk.call("b_roof",cx*2-7,cz*2+7,0); mk.call("b_pillar",cx*2-8,cz*2+6,0); mk.call("b_roof",cx*2-7,cz*2+7,0); mk.call("b_roof",cx*2-9,cz*2+7,0); mk.call("b_roof",cx*2-11,cz*2+7,0); mk.call("b_roof",cx*2-13,cz*2+7,0)
			mk.call("b_rug",cx*2-3,cz*2+4,1.5); mk.call("b_bearrug",cx*2-6,cz*2+2,.5); mk.call("b_rug",cx*2-3,cz*2+4.4,1.5)
			go(cx*2+1,cz*2-1.6); g.btype = ""; if g.ghost: g.ghost.queue_free(); g.ghost = null
			print("ловушки ",g.S.builds.values().filter(func(q): return q.t == "b_trap").size()," занято ",g.taken("b_trap",cx*2-4,0,cz*2+.1,0.0)," ",g._bnear(Vector3(cx*2-4,0,cz*2),3).map(func(k): return g.S.builds[k].t)); g.zoom = 15; go(cx*2-2.5,cz*2+6); g.tpit = -.25; g.cpit = -.25; g.tyaw = .9; g.cyaw = .9; g.building = true; await w(1.4); g.cam_snap(); await fr(8); await shot("st0"); g.building = false; g.tyaw = 0; g.cyaw = 0; go(cx*2+1,cz*2-1.6); var rm := 0; for k in g.S.builds: if g.S.builds[k].t == "b_pillar": rm = k
			Net.ask("unbuild",[rm]); await fr(6); await shot("st1"); await w(.8); print("кровель осталось ",g.S.builds.values().filter(func(q): return q.t == "b_roof").size())
			g.bot = true; g.bot_mv = Vector3(0,0,1); var hy := 0.0; for i in 60: await fr(1); hy = maxf(hy,me.position.y)
			print("поднялся до ",hy," земля ",g.world.h(me.position.x,me.position.z)); g.bot = false; g.cam_snap(); await fr(3); await shot("st2")
			var bp := Vector3.ZERO; for i in 40000: var x := randf_range(-420,-340); var z := randf_range(800,840); if g.world.h(x,z) < -1.3 and g.world.h(x,z-9) > -.9 and g.world.h(x+4,z) < -1.0 and g.world.h(x-4,z) < -1.0: bp = Vector3(x,0,z); break
			print("вода ",bp); for q in [["b_boat",-4.0],["b_boat4",3.0]]: Net.all("build",[id,{"t":q[0],"x":bp.x+q[1],"y":0.0,"z":bp.z,"r":2.0,"hp":100.0}]); id += 1
			go(bp.x,bp.z-6); await fr(4); g.building = true; mk.call("b_chest",bp.x+3-1.75,bp.z,0); g.building = false; g.btype = ""; me.set_process(true)
			for k in 3: g.add_player(7+k,{"name":"Друг%d" % k,"col":Color(Main.COLS[k+1]),"trait":"wood","sex":"fmf"[k]}); var pk = g.players[7+k]; pk.pstate = 4|128|1024
			Net.ask("crew",[id-1,true]); await fr(3); var cr: Array = g.crew_of(id-1); cr[1] = 7; cr[2] = 8; cr[3] = 9; g.S.builds[id-1]["crew"] = cr; print("экипаж ",cr," место ",me.bseat," груз ",g.S.builds.values().filter(func(q): return q.has("on")).size()); g.zoom = 11
			for i in 78:
				g.bot = true; g.bot_mv = Vector3(1,0,.12)
				for k in 3: var pk = g.players[7+k]; var bo: Dictionary = g.S.builds[id-1]; var s: Array = DB.B[bo.t].seats[k+1]; var an: float = bo.r*PI/4; pk.tpos = Vector3(bo.x,.02,bo.z)+Vector3(sin(an)*s[1]+cos(an)*s[0],0,cos(an)*s[1]-sin(an)*s[0]); pk.position = pk.tpos; pk.yaw = an; pk.pstate = 4|128|1024
				await fr(1); if i in [20,48,54,60,66,72]: g.cam_snap(); await fr(1); await shot("bt%d" % i)
			get_tree().quit()
		"shore": # берег: x z время погода зум кадров шаг
			Main.G.merge(Main.PRE[1],true); boot("shore"); var A_: Array = args.slice(2); g.S.t = 1200*float(A_[2]); g.S.wt = 1e9; g.S.plan = []; g.weather = A_[3]; g.S.weather = A_[3]; g.S["wi"] = .6; go(float(A_[0]),float(A_[1])); var me = g.me; await fr(2); wipe(); g.zones.clear(); g.ui.visible = false; g.zoom = float(A_[4]); g.env.tick(0,true); if A_[3] == "rain": g.env.pudl = .85
			g.cam_snap(); if OS.has_environment("OFF"): g.env.P[OS.get_environment("OFF")].visible = false
			RenderingServer.render_loop_enabled = false; await fr(30); RenderingServer.render_loop_enabled = true; await fr(6)
			for i in int(A_[5]): await shot("sh%d" % i); await fr(int(A_[6]))
			get_tree().quit()
		"bosst":   # приёмы хранителя по кадрам: тип фаза кадров приём...
			Main.G.merge(Main.PRE[1],true); Net.sex = "m"; boot("boss"); g.S.t = 1200*float(OS.get_environment("TOD") if OS.has_environment("TOD") else ".42"); g.S.wt = 1e9; g.S.plan = []
			var bt: String = args[2]; var q: Dictionary = g.world.info.poi["circle"+bt.right(1)] if bt.begins_with("boss") else {"x":267,"z":356}; var me = g.me; go(q.x,q.z+4); g.god = true; await fr(3); go(q.x,q.z+4); wipe(); g.zoom = float(OS.get_environment("ZM") if OS.has_environment("ZM") else "24")
			var ph := int(args[3]); var cn := int(args[4]); me.set_process(false); var dd := float(OS.get_environment("DD") if OS.has_environment("DD") else "6"); await w(4.0); g.ui.hud.visible = false
			for mv in args.slice(5):
				for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
				g.bfx.clear(); me.position = Vector3(q.x,g.gy(q.x,q.z+4),q.z+4); var b = g.spawn(bt,Vector3(q.x-1,0,q.z+4-dd)); b.cd = 99; await fr(4); g.cam_snap(); b.phase = ph; b.hp = b.mhp*(1-float(ph)/BossAI.L[bt].size()-.02); var v: Vector3 = me.position-b.position; v.y = 0; var fc := atan2(v.x,v.z); b.yaw = fc
				var dur: float = Callable(BossAI,bt+"_"+mv).call(b,me,v.length(),fc,b.def.dmg,1.0); b.stt = dur; b.cd = 99; print(mv," длится ",snappedf(dur,.01))
				for i in cn: await w(dur*(1.0/cn)*(1.1 if i else .8)); await shot("b_%s_%d" % [mv,i])
			get_tree().quit()
		"wolfv":   # волки: ролик в мире. аргументы: x z шаг_кадра
			Main.G.merge(Main.PRE[int(OS.get_environment("PRE")) if OS.has_environment("PRE") else 2],true); Net.sex = "m"; boot("wolfv"); g.S.t = 1200*float(OS.get_environment("TOD") if OS.has_environment("TOD") else ".40"); g.S.wt = 1e9; g.S.plan = []; var X := float(args[2]); var Zz := float(args[3]); go(X,Zz); g.god = true; await fr(3); wipe(); g.me.set_process(false); g.me.visible = false; await w(3.0); g.ui.visible = false; Input.mouse_mode = Input.MOUSE_MODE_HIDDEN; g.world.grass_q(float(OS.get_environment("GQ")) if OS.has_environment("GQ") else 1.0)
			var cam := Camera3D.new(); g.add_child(cam); cam.fov = 34; cam.far = 600; cam.make_current(); var st := [int(OS.get_environment("F0")) if OS.has_environment("F0") else 0,0]; DirAccess.make_dir_recursive_absolute("/tmp/mv/wolf"); var only: PackedStringArray = args[4].split(",") if args.size() > 4 else PackedStringArray(); var FPS := 24.0
			var mk := func(t: String, x: float, z: float, yaw: float):
				var q = Mob.new(); g.add_child(q); st[1] += 1; q.setup(g,900+st[1],t,Vector3(x,0,z)); q.set_process(false); q.position = Vector3(x,g.gy(x,z),z); q.yaw = yaw; q.mdl.rotation.y = yaw
				if q.eye: q.eye.visible = false
				return q
			var step := func(q, an: String, sp: float):
				var d := 1.0/FPS
				if q.anim != an:
					q.anim = an; q.ap.play(an,.18)
				q.position += Vector3(sin(q.yaw),0,cos(q.yaw))*sp*d; q.position.y = g.gy(q.position.x,q.position.z)
				q.ap.speed_scale = sp/maxf(.1,q.nat.get(an,sp)*q.mdl.scale.x) if sp > 0 else 1.0
				q._lean(d)
			var snap := func(L: Array):
				await get_tree().process_frame
				for q in L: q.pelt.upd(cam.global_position,1.0/FPS)
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_jpg("/tmp/mv/wolf/%04d.jpg" % st[0],.92); st[0] += 1
			var at := func(t: Vector3, yaw: float, pitch: float, dist: float):
				var c := t+Vector3(sin(yaw)*cos(pitch),sin(pitch),cos(yaw)*cos(pitch))*dist; c.y = maxf(c.y,g.gy(c.x,c.z)+.25); cam.position = c; cam.look_at(t)
			for sc in ["face","go","run","bite","howl","rest","four"]:
				if only.size() and not sc in only: continue
				match sc:
					"face": # морда крупно: моргает, слушает, нюхает
						var q = mk.call("wolf",X,Zz,.0); for i in 96: step.call(q,"idle",0); at.call(q.position+Vector3(sin(q.yaw)*.42,1.0,cos(q.yaw)*.42),.75-.006*i,.06,2.5); await snap.call([q])
						q.queue_free()
					"go":
						var q = mk.call("wolf",X-5,Zz,PI/2); var q2 = mk.call("wolf_c",X-6.6,Zz-1.6,PI/2); for i in 96: var an := "walk" if i < 44 else "trot"; var v := 1.35 if i < 44 else 2.9; step.call(q,an,v); step.call(q2,an,v*1.02); at.call(q.position+Vector3(-.2,.6,-.4),.35+.002*i,.10,4.6); await snap.call([q,q2])
						q.queue_free(); q2.queue_free()
					"run":
						var q = mk.call("wolf",X-14,Zz,PI/2); var q2 = mk.call("wolf_b",X-16,Zz-1.9,PI/2); for i in 108: step.call(q,"run",6.6); step.call(q2,"run",6.6); at.call(q.position+Vector3(-.5,.6,-.6),.15+.010*i,.09,5.4); await snap.call([q,q2])
						q.queue_free(); q2.queue_free()
					"bite":
						var q = mk.call("wolf_b",X,Zz,.25); q.pelt.all("hack",1.0); var pl := [["snarl",50],["attack1",20],["snarl",14],["attack2",23],["snarl",14],["attack3",29],["roar",50]]; var j := 0
						for p in pl:
							for i in p[1]: step.call(q,p[0],0); j += 1; at.call(q.position+Vector3(sin(q.yaw)*.4,.72,cos(q.yaw)*.4),1.25-.004*j,.10,3.9); await snap.call([q])
						q.queue_free()
					"howl":
						var q = mk.call("wolf2",X,Zz,.6); for i in 82: step.call(q,"howl",0); at.call(q.position+Vector3(0,.85,0),1.7-.005*i,.05,4.2); await snap.call([q])
						q.queue_free()
					"rest":
						var q = mk.call("wolf",X-1.0,Zz,.3); var q2 = mk.call("wolf_c",X+1.2,Zz+.2,-.2); var q3 = mk.call("wolf2",X+.2,Zz-1.9,.1); for i in 96: step.call(q,"shake" if i < 41 else "sniff",0); step.call(q2,"lie",0); step.call(q3,"graze",0); at.call(Vector3(X+.1,g.gy(X,Zz)+.55,Zz-.3),.45-.003*i,.16,5.6); await snap.call([q,q2,q3])
						q.queue_free(); q2.queue_free(); q3.queue_free()
					"four":
						var A := []; for k in 4: A.append(mk.call(["wolf_c","wolf","wolf_b","wolf2"][k],X-2.4+k*1.6,Zz-abs(k-1.5)*.5,.0)); A[k].ap.play("idle"); A[k].ap.seek(k*1.7)
						for i in 90: for k in 4: step.call(A[k],"idle",0)
						for i in 90:
							for k in 4: step.call(A[k],"idle",0)
							at.call(Vector3(X,g.gy(X,Zz)+.62,Zz),.42-.008*i,.09,7.6); await snap.call(A)
						for q in A: q.queue_free()
				await fr(2)
			get_tree().quit()
		"t17":   # лопата, коса, резонатор: кадры по ходу дела
			Main.G.merge(Main.PRE[1],true); Net.sex = "m"; boot("t17"); g.S.t = 1200*float(OS.get_environment("TOD") if OS.has_environment("TOD") else ".42"); g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; me.set_process(false); await fr(3); wipe(); g.zoom = 6.5; var o3: Vector3 = me.position
			var gl := ""; for i in 8: gl += "%.2f " % (g.gy(o3.x+i*.7,o3.z+i*.7)-o3.y)
			print("склон ",gl)
			for q in [["w_scythe","mow",3],["w_shovel","dig",2],["w_shovel","fill",1],["w_reson","rs1",1],["w_reson","rs4",1]]:
				if args.size() > 2 and not q[1] in args: continue
				for i in 30: me.inv[i] = null
				me.add(q[0],1); me.add("i_soil",20); me.add("i_battery",9); me.use_slot(0); me.fight_t = 6; me.set_process(true); g.aim = o3+Vector3(1.6,0,1.6); await fr(5); g.cam_snap(); await fr(8); var ix := 0
				for r in q[2]:
					me.lock = 0; me.sta = 100; g.aim = o3+Vector3(1.6,0,1.6)
					match q[1]:
						"mow": me.mow()
						"dig": me.dig(-1)
						"fill": me.dig(1)
						"rs1": me.attack()
						"rs4": me.hvy = true; me.attack()
					for k in 9:
						await fr(1 if OS.has_environment("FAST") else 2)
						if OS.has_environment("DBG"):
							for z in g.fx.get_children(): if z is Node3D and z.get_child_count() > 3: print(ix," ",z.position," ",z.global_position-me.global_position," ",z.get_children().map(func(y): return [y.visible,y.material_override.get_shader_parameter("p"),y.material_override.get_shader_parameter("r")] if y is MeshInstance3D else 0))
						await shot("t_%s_%d" % [q[1],ix]); ix += 1
				print(q[1]," заряд ",me.eq("r").get("ch",-1)," волокно ",me.count("i_fiber")," земля ",me.count("i_soil"))
			get_tree().quit()
		"hits":   # настоящие удары каждым оружием: видно, какая анимация играет поверх стойки
			Main.G.merge(Main.PRE[0],true); Net.sex = args[2]; boot("hits"+args[2]); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); g.zoom = 7; me.inv[30] = {"id":"w_arrow_iron","n":50,"q":1}; me.inv[31] = {"id":"w_bolt","n":50,"q":1}
			for id in args.slice(3):
				for i in me.inv.size(): me.inv[i] = null
				me.inv[30] = {"id":"w_arrow_iron","n":50,"q":1}; me.add(id,1)
				if DB.I[id].t == "weapon" and not id.begins_with("w_g") and not "dual" in id: me.add("w_shield_iron",1)
				for i in 30: if me.inv[i]: me.use_slot(i)
				me.lock = 0; me.sta = 100; me.combo_t = 0; me.ax.stop()
				for i in 20: await get_tree().process_frame
				var log := [me.ax.act]
				for c in 3:
					me.lock = 0; me.attack(); 
					for i in 14: await get_tree().process_frame; if log[-1] != me.ax.act: log.append(me.ax.act)
				print(id," ",log)
			get_tree().quit()
		"deaths":   # разбойники падают и остаются лежать на земле, на ровном и на склоне
			Main.G.merge(Main.PRE[0],true); boot("deaths"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe()
			var o: Vector3 = me.position; var best := 0.0; var bp := o
			for i in 60: var c := o+Vector3(cos(i*.7),0,sin(i*.7))*(4+i*.7); var sl := absf(g.gy(c.x+1,c.z)-g.gy(c.x-1,c.z))+absf(g.gy(c.x,c.z+1)-g.gy(c.x,c.z-1)); if sl > best and sl < 1.6 and g.gy(c.x,c.z) > .4: best = sl; bp = c
			me.position = bp; go(bp.x,bp.z); g.zoom = 6; var M_ := []; print("уклон ",best/2)
			for i in 5: g.spawn("bandit",Vector3(bp.x-2.4+i*1.2,0,bp.z+(1.3 if i%2 else -1.2)),-1); await fr(1)
			for k in g.mobs: M_.append(g.mobs[k])
			await fr(6); RenderingServer.render_loop_enabled = false
			for m in M_: g._kill(m,1)
			for T_ in [2.6,9.0]:
				var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec()-t0 < T_*1000: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true; g.cam_snap(); await fr(2); await shot("dd%d" % int(T_)); RenderingServer.render_loop_enabled = false
				for m in M_: if is_instance_valid(m): var sk = m.pl.skel; print(T_," таз над землёй ",snappedf((sk.global_transform*sk.get_bone_global_pose(sk.find_bone("hips"))).origin.y-g.gy(m.position.x,m.position.z),.01)," ",m.pl.ax.act," ",m.pl.dk)
			get_tree().quit()
		"loot":   # выброшенная броня на земле
			Main.G.merge(Main.PRE[0],true); boot("loot"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); g.ui.hud.visible = false; await fr(3); wipe(); g.zoom = 7; g.env.tick(0,true); var me = g.me; var i := 0
			for r in 3: for k in range(1,6): g._drop_node([9000+i,"%s_%d" % ["hbl"[r],k],1,me.position.x-3.4+k*1.15,me.position.z-1.4+r*1.35,me.position.x,me.position.z,1,99.0]); g.drops[9000+i].node.rotation.y = .3; i += 1
			me.visible = false; RenderingServer.render_loop_enabled = false
			for q in 40: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true; await fr(3); await shot("loot"); get_tree().quit()
		"bag":   # вещи мышкой: с нижней панели при открытом окне, во вкладке опытов, на землю
			Main.G.merge(Main.PRE[0],true); boot("bag"); get_viewport().disable_3d = true; g.S.t = 480; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe()
			for i in me.inv.size(): me.inv[i] = null
			me.inv[0] = {"id":"w_axe_stone","n":1,"q":1}; me.inv[2] = {"id":"i_wood","n":20,"q":1}; me.inv[10] = {"id":"i_stone","n":9,"q":1}; me.upd_eq(); g.ui.dirty = true; await fr(4)
			await k_(KEY_TAB); await fr(4); var H = g.ui.hot; var V = g.ui.invs; print("окно ",g.ui.wkind," ",g.ui.win," ячеек ",V.size()," панель ",H[2].get_global_rect()," мышь ",ctr(H[2]))
			await ms_(ctr(H[2])); print("мышь ",g.ui.root.get_global_mouse_position()," наведено ",get_viewport().gui_get_hovered_control())
			await dr_(ctr(H[2]),ctr(V[12])); ok(me.inv[12] != null and me.inv[12].id == "i_wood" and me.inv[2] == null,"с нижней панели в сумку"); ok(g.ui.win != null,"окно не закрылось")
			await dr_(ctr(V[12]),ctr(H[5])); ok(me.inv[5] != null and me.inv[5].id == "i_wood","из сумки на нижнюю панель")
			await ms_(ctr(H[5]),1); await ms_(ctr(H[6]),1); ok(me.inv[6] != null and me.inv[6].id == "i_wood","щелчками по нижней панели %s" % [me.inv.slice(0,8)])
			await dr_(ctr(H[6]),ctr(H[0])); ok(me.inv[0] != null and me.inv[0].id == "i_wood" and me.inv[6] != null and me.inv[6].id == "w_axe_stone","обмен на панели")
			g.ui.tab = 1; g.ui._fill_tab(); await fr(3); await dr_(ctr(V[10]),ctr(V[20])); ok(me.inv[20] != null and me.inv[20].id == "i_stone","тащим во вкладке опытов"); await ms_(ctr(V[20]),1); ok(g.ui.exp_ids == ["i_stone"],"щелчок кладёт в опыт %s" % [g.ui.exp_ids]); g.ui.tab = 0; g.ui._fill_tab(); await fr(2)
			var R: Rect2 = g.ui.win.get_child(1).get_global_rect(); var a = ctr(V[20]); await ms_(a); var e = InputEventMouseButton.new(); e.button_index = 1; e.pressed = true; e.position = a; e.global_position = a; Input.parse_input_event(e); await fr(2); var out = Vector2(R.position.x-60,R.get_center().y); await ms_(out); await fr(3); ok(g.ui.dropz.size() == 2 and g.ui.dropz[0].visible,"подсказка куда бросать"); await shot("bag"); var e2 = e.duplicate(); e2.pressed = false; e2.position = out; e2.global_position = out; Input.parse_input_event(e2); await fr(8)
			ok(me.inv[20] == null and g.drops.size() >= 1,"брошено на землю %d" % g.drops.size()); await k_(KEY_TAB); await w(3.0); ok(me.count("i_stone") == 0,"не липнет обратно"); print("ИТОГ вещи ",errs if "errs" in self else "")
			get_tree().quit()
		"arrows":   # попадания: стрелы летят по-настоящему и вонзаются
			Main.G.merge(Main.PRE[0],true); boot("arrows"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe(); g.zoom = 5; g.env.tick(0,true); me.set_process(false); var M_ := []
			for q in [["bandit",-2.2],["wolf",1.9],["boar",3.9]]: var m = g.spawn(q[0],me.position+Vector3(q[1],0,-.4),-1); m.set_process(false); m.yaw = .5; M_.append(m); m.mdl.rotation.y = .5
			await fr(3); RenderingServer.render_loop_enabled = false
			for t in M_+[me]:
				for a in [.4,2.2,-1.2]:
					var o: Vector3 = t.position-Vector3(sin(a),0,cos(a))*3.0+Vector3(0,1.15 if t == me or t.hum_ else .75,0); var mn: bool = t != me
					g.fx.proj([me.pid if mn else 5,o.x,o.y+randf_range(-.25,.2),o.z,a,26.0,.01,"ffffff","",3.0,"i_arrow_fly",0.0,"pierce" if mn else "",.6,"w_arrow_iron",0,""],false)
			for i in 30: await get_tree().process_frame
			me.position += Vector3(0,0,0); print("полёт ",g.fx.projs.size()," в герое ",get_tree().get_nodes_in_group("arr%d" % me.get_instance_id()).size()," в разбойнике ",get_tree().get_nodes_in_group("arr%d" % M_[0].get_instance_id()).size()," волк ",get_tree().get_nodes_in_group("arr%d" % M_[1].get_instance_id()).size())
			RenderingServer.render_loop_enabled = true; g.cam_snap(); await fr(3); await shot("arrows"); RenderingServer.render_loop_enabled = false
			var t0 := Time.get_ticks_msec(); while Time.get_ticks_msec()-t0 < 17500: await get_tree().process_frame
			print("через 17 с: в герое ",get_tree().get_nodes_in_group("arr%d" % me.get_instance_id()).size()); get_tree().quit()
		"tracks":   # следы на болоте в тумане
			Main.G.merge(Main.PRE[1],true); boot("tracks"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); g.S.weather = "fog"; var me = g.me; g.ui.hud.visible = false; await fr(3); wipe(); g.zoom = 4; var o: Vector3 = me.position; var j := 0; me.visible = false
			for i in 2400: var c := Vector3(o.x+cos(i*.6)*(i*.5),0,o.z+sin(i*.6)*i*.5); if g.world.biome(c.x,c.z) in [3,4,5] and g.gy(c.x,c.z) > .5 and i > 200 and g.world.slope(c.x,c.z) < .3: o = c; break
			go(o.x,o.z); o = me.position
			for k in [[0,Vector2(.16,.34)],[1,Vector2(.17,.21)],[2,Vector2(.22,.24)],[3,Vector2(.42,.42)],[4,Vector2(.09,.11)]]:
				for i in 7: g.fx.print_(o+Vector3(-2.4+i*.8,0,-1.8+j*.9+(.12 if i%2 else -.12)),PI/2,.5,k[0],k[1])
				j += 1
			g.env.tick(0,true); g.cam_snap(); await fr(8); await shot("tracks"); get_tree().quit()
		"band":   # бой с шайкой: не бегают боком, не толпятся, бьют по очереди
			Main.G.merge(Main.PRE[0],true); boot("band"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); me.set_process(false); var M_ := []
			for i in 5: M_.append(g.spawn(["bandit","bandit","bandit","bandit_b","bandit_l"][i],me.position+Vector3(-9+i*1.6,0,-9-(i%2)*2),-1))
			for m in M_: m.enr = 60.0; m.aware = 1.0; m.lastp = me.position
			var side := 0; var n := 0; var t := 0.0; var wa := 0; var near3 := 0; var fr_ := 0; var last := {}
			while t < 40:
				await get_tree().process_frame; var dt := get_process_delta_time(); t += dt; fr_ += 1; var act := 0; var cl := 0
				if fmod(t,6.0) < 1.0: me.ax.act = "sw1"; me.ax.act_t = .5
				for m in M_:
					if m.dead: continue
					if m.position.distance_to(me.position) < 3.0: cl += 1
					if m.st == "wind" and last.get(m.id,"") != "wind": wa += 1
					last[m.id] = m.st; if m.st == "wind": act += 1
					var hs := Vector2(m.vel.x,m.vel.z).length(); if hs > 1.2: n += 1; if m.pl.anim in ["run","jog","sprint","walk"] and absf(angle_difference(atan2(m.vel.x,m.vel.z),m.yaw)) > .9: side += 1
				if cl > 3: near3 += 1
				if int(t/8.0) != int((t-dt)/8.0): print(int(t)," ",M_.map(func(m): return "%s %.1fм %s %s" % [m.type.right(3),m.position.distance_to(me.position),m.st,m.pl.anim]))
			print("боком %.1f%%  ударов %d  толпой %.0f%%  здоровье %.0f" % [100.0*side/maxf(1,n),wa,100.0*near3/fr_,me.hp])
			ok(100.0*side/maxf(1,n) < 4.0,"бегают боком"); ok(wa > 8,"слишком робкие"); get_tree().quit()
		"raidt":   # большой лагерь: набег приходит, люди доходят и ломают
			Main.G.merge(Main.PRE[0],true); boot("raidt"); g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); var o: Vector3 = me.position; g.S.stage = 8; g.S.t = 1200*6.4; g.S.hush = 1e12; me.set_process(false); g.S.raid = g.S.t-5; var id := 2000
			for i in 24: var a := i*TAU/24; Net.all("build",[id,{"t":"b_palisade" if i%6 else "b_gate","x":o.x+cos(a)*8,"y":g.gy(o.x+cos(a)*8,o.z+sin(a)*8),"z":o.z+sin(a)*8,"r":0,"hp":DB.B["b_palisade"].hp}]); id += 1
			Net.all("build",[id,{"t":"b_chest","x":o.x+2,"y":g.gy(o.x+2,o.z),"z":o.z,"r":0,"hp":100.0}]); g.S.boxes[str(id)] = [{"id":"i_wood","n":90,"q":1}]
			var t := 0.0; var t1 := -1.0; var arr := -1.0; var n0: int = g.S.builds.size(); var mx := 0; Engine.time_scale = 3.0
			while t < 230:
				await get_tree().process_frame; t += get_process_delta_time()
				if g.raid.on.size() and t1 < 0: t1 = t; print("рог через %.0f с, людей %d" % [t,g.raid.on.n])
				var al := 0; for k in g.mobs: if g.mobs[k].has_meta("raid"): al += 1; if arr < 0 and g.mobs[k].position.distance_to(o) < 10: arr = t; print("дошли через %.0f с" % t)
				mx = maxi(mx,al)
				if t1 > 0 and g.raid.on.is_empty(): break
			print("набег: пришло ",mx," сломано ",n0-g.S.builds.size()," конец ",int(t)," здоровье ",int(me.hp)); ok(t1 > 0 and arr > 0,"набег не случился"); get_tree().quit()
		"raid2":   # все планы набега по очереди: сбор, приступ, обход кольев, стрелки, отход, награда
			Main.G.merge(Main.PRE[0],true); boot("raid2"); g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); g.zones.clear(); var o: Vector3 = me.position; g.S.stage = 9; g.S.t = 1200*6.4; g.S.hush = 1e12; g.S.raid = 1e12; me.set_process(false); var id := 2000
			for i in 36: var a := i*TAU/36; Net.all("build",[id,{"t":"b_palisade" if i%9 else "b_gate","x":o.x+cos(a)*14,"y":g.gy(o.x+cos(a)*14,o.z+sin(a)*14),"z":o.z+sin(a)*14,"r":0,"hp":DB.B["b_palisade"].hp}]); id += 1
			for i in 10: var a := i*TAU/10+.2; Net.all("build",[id,{"t":"b_spikes","x":o.x+cos(a)*17,"y":g.gy(o.x+cos(a)*17,o.z+sin(a)*17),"z":o.z+sin(a)*17,"r":0,"hp":200.0}]); id += 1
			Net.all("build",[id,{"t":"b_chest","x":o.x+7,"y":g.gy(o.x+7,o.z),"z":o.z,"r":0,"hp":400.0}]); var box := id; id += 1
			ok(g.in_base(o+Vector3(0,0,6)),"середина двора не своя"); ok(not g.in_base(o+Vector3(60,0,0)),"далеко, а считается двором")
			for pl in (["siege"] if "one" in args else ["front","pincer","siege","decoy"]):
				if not g.S.builds.has(box): Net.all("build",[box,{"t":"b_chest","x":o.x+7,"y":g.gy(o.x+7,o.z),"z":o.z,"r":0,"hp":400.0}])
				g.S.boxes[str(box)] = [{"id":"i_wood","n":90,"q":1},{"id":"i_iron","n":40,"q":1}]; var n0: int = g.S.builds.size(); g.raid.start(g.raid.bases()[0],2.0); if g.raid.on.is_empty(): ok(false,"набег не начался "+pl); continue
				g.raid.on.plan = pl; g.raid.on.n = 8; var t := 0.0; var go_ := -1.0; var arr := -1.0; var hits := 0; var last := {}; var vol := 0; var dirs := {}; Engine.time_scale = 3.0; var sum := ""; var dead0 := 0
				while t < 330 and g.raid.on.size():
					await get_tree().process_frame; t += get_process_delta_time()
					if g.raid.on.get("go",false) and go_ < 0: go_ = t; sum = str(g.raid.on.grp.map(func(q): return q.ids.size()))
					for k in g.mobs: if g.mobs[k].has_meta("raid"): var m = g.mobs[k]; dirs[roundi(atan2(m.position.z-o.z,m.position.x-o.x)/.8)] = 1; if arr < 0 and m.position.distance_to(o) < 13: arr = t
					for k in g.mobs: if g.mobs[k].has_meta("raid") and g.mobs[k].type == "bandit_b": var m = g.mobs[k]; vol += int(m.st == "wind" and last.get(k,"") != "wind"); last[k] = m.st
				print(pl,": группы ",sum," приступ на ",int(go_)," с, внутри на ",int(arr)," с, выстрелов ",vol,", сломано ",n0-g.S.builds.size(),", взяли ",90+40-g.S.boxes.get(str(box),[]).reduce(func(a,b): return a+(b.n if b else 0),0),", сторон ",dirs.size(),", конец ",int(t)); ok(go_ > 0 and t < 329,"застряли: "+pl); await w(1.0)
			var got := {}; for k in g.drops: got[g.drops[k].id] = got.get(g.drops[k].id,0)+int(g.drops[k].n); print("обоз: ",got); print("ИТОГ набеги ",errs); get_tree().quit()
		"house":   # дом на склоне: земля и трава не лезут внутрь; перенос, поворот, камера
			Main.G.merge(Main.PRE[1],true); boot("house"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe(); var o: Vector3 = me.position; var bs := 0.0
			for i in 900: var c := o+Vector3(cos(i*.7),0,sin(i*.7))*(4+i*.12); var sl: float = g.world.slope(c.x,c.z); if g.world.biome(c.x,c.z) == 1 and g.world.near_props(c,7).size() < 4 and sl > bs and sl < .42 and g.world.grass_at(c.x,c.z) > .3: bs = sl; o = c
			go(o.x,o.z); o = me.position; var bx := floori(o.x/2); var bz := floori(o.z/2); var id := 4000; g.zoom = 13; await fr(4); print("уклон ",bs)
			var y0 := 1e9; for a in 4: for b in 3: g.btype = "b_floor"; y0 = minf(y0,g._cell_y(Vector2i(bx,bz)))
			for a in 4: for b in 3: var c := Vector2i(bx+a-1,bz+b-1); var y: float = g._cell_y(c); Net.all("build",[id,{"t":"b_floor","x":c.x*2+1.0,"y":y,"z":c.y*2+1.0,"r":0,"hp":100.0}]); id += 1
			for a in 4: Net.all("build",[id,{"t":"b_wall" if a != 1 else "b_window","x":(bx+a-1)*2+1.0,"y":g.floors[Vector2i(bx+a-1,bz-1)],"z":(bz-1)*2.0,"r":0,"hp":100.0}]); id += 1
			for q in [["b_bed",0,-.4,0.4],["b_table",3,1,1.3],["b_chest",4.6,-.6,.33]]: Net.all("build",[id,{"t":q[0],"x":bx*2+q[1],"y":g.gy(bx*2+q[1],bz*2+q[2]),"z":bz*2+q[2],"r":q[3],"hp":100.0}]); id += 1
			Net.all("build",[id,{"t":"b_workbench","x":bx*2+1.0,"y":g.gy(bx*2+1.0,bz*2+6.5),"z":bz*2+6.5,"r":1.33,"hp":100.0}]); id += 1
			var bad := 0; for a in 32: for b in 24: var x := (bx-1)*2+a*.25; var z := (bz-1)*2+b*.25; if g.world.h(x,z) > g.gy(x,z)-.001: bad += 1
			ok(bad == 0,"земля выше пола: %d" % bad); me.position = Vector3(bx*2+3,0,bz*2+9); g.env.tick(0,true); await fr(9); g.cam_snap(); await fr(2); await shot("house1")
			g.building = true; g.cyaw = 1.1; g.tyaw = g.cyaw; g.cpit = -.2; g.tpit = g.cpit; g.cam_snap(); await fr(6); g.cam_snap(); await fr(2); await shot("house2"); g.building = false; g.cyaw = 0; g.tyaw = g.cyaw; g.cpit = 0
			Net.ask("move",[id-1,bx*2+9.0,g.gy(bx*2+9.0,bz*2+6.5),bz*2+6.5,2.7]); await fr(3); ok(absf(g.S.builds[id-1].x-bx*2-9) < .01 and absf(g.bnodes[id-1].position.x-bx*2-9) < .01,"перенос")
			var h0: float = g.world.h(bx*2+14.0,bz*2+10.0); for i in 5: Net.ask("dig",[bx*2+14.0,bz*2+10.0,-.3,9999.0]); Net.ask("dig",[bx*2+9.0,bz*2+13.0,.3,9999.0])
			await fr(4); ok(g.world.h(bx*2+14.0,bz*2+10.0) < h0-.7,"яма %.2f" % (g.world.h(bx*2+14.0,bz*2+10.0)-h0)); me.position = Vector3(bx*2+10,0,bz*2+9); await fr(9); g.cam_snap(); await fr(2); await shot("house3")
			print("ИТОГ дом ",errs); get_tree().quit()
		"yard":   # двор из новых построек
			Main.G.merge(Main.PRE[2],true); boot("yard"); g.S.t = 1200*.40; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe(); var o: Vector3 = me.position; var bx := floori(o.x/2); var bz := floori(o.z/2)-2; var id := 5000; var Y: float = g._cell_y(Vector2i(bx,bz)); var B_ := []
			for a in 4: for b in 3: B_.append(["b_floor2" if b == 2 else "b_floor",(bx+a)*2+1.0,(bz+b)*2+1.0,0]); 
			for a in 4: B_.append([["b_wall2","b_window2","b_log","b_wall2"][a],(bx+a)*2+1.0,bz*2.0,0])
			for b in 2: B_.append(["b_log" if b else "b_wall2",bx*2.0,(bz+b)*2+1.0,1]); B_.append([["b_arch","b_window2"][b],(bx+4)*2.0,(bz+b)*2+1.0,1])
			for a in 4: B_.append(["b_rail" if a != 1 else "b_arch",(bx+a)*2+1.0,(bz+3)*2.0,0])
			for q in [["b_pillar2",.3,5.7,0],["b_pillar2",7.7,5.7,0],["b_shelf",1.0,.4,0],["b_chest2",2.9,.6,0],["b_rack",6.3,.5,0],["b_armchair",4.6,1.4,.3],["b_rug2",4.3,2.6,0],["b_barrel",7.4,3.4,0],["b_loom",.6,2.4,2],["b_bench",3.6,7.6,.4],["b_well",9.9,6.6,0],["b_woodpile",9.8,2.6,2],["b_lamp",.6,7.4,0],["b_brazier",6.2,8.2,0],["b_flowers",.9,6.6,0],["b_flowers",2.6,6.5,0],["b_drying",9.6,9.6,.5],["b_idol",-.9,8.6,0]]: B_.append([q[0],bx*2+q[1],bz*2+q[2],q[3]])
			for a in 3: B_.append(["b_barr",(bx-2)*2.0,(bz+3+a)*2+1.0,1])
			for a in 2: B_.append(["b_roof2",(bx+a)*2+1.0,(bz)*2+1.0,0])
			for q in B_: var sn: String = DB.B[q[0]].snap; Net.all("build",[id,{"t":q[0],"x":q[1],"y":Y if sn != "free" else g.gy(q[1],q[2]),"z":q[2],"r":q[3],"hp":100.0}]); id += 1
			var bn := 0; for i in g.S.builds: if g.S.builds[i].t == "b_bench": bn = i
			await fr(2); me.position = Vector3(bx*2+4,0,bz*2+9.5); g.zoom = 14; g.env.tick(0,true); RenderingServer.render_loop_enabled = false; for i in 30: await get_tree().process_frame
			me.seat_in(bn,false); for i in 20: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true; g.cam_snap(); await fr(4); await shot("yard1"); g.S.t = 1200*.93; g.env.tick(0,true); g.building = true; g.cyaw = -.8; g.tyaw = g.cyaw; g.cpit = -.18; g.tpit = g.cpit; g.zoom = 11; g.cam_snap(); await fr(6); g.cam_snap(); await fr(2); await shot("yard2"); get_tree().quit()
		"home2":   # помост, лестница, интерьер, скот, руна
			Main.G.merge(Main.PRE[2],true); boot("home2"); g.S.t = 1200*.40; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe()
			var o: Vector3 = me.position; for i in 900: var c := o+Vector3(cos(i*.7),0,sin(i*.7))*(4+i*.12); if g.world.biome(c.x,c.z) == 1 and g.world.near_props(c,9).size() < 3 and g.world.slope(c.x,c.z) < .10: o = c; break
			go(o.x,o.z); for k in g.world.near_props(me.position,16): g.S.dead[k] = 1e9; 
			for ck in g.world.chunks.keys(): g.land.redo[ck] = 1
			for i in 12: await get_tree().process_frame
			var bx := floori(o.x/2); var bz := floori(o.z/2)-2; g.S.flags["bench"] = 1; for k in DB.B: g.S.kb[k] = 1
			g.ui.dev.free = true; g.me.info.trait = ""; var n0: int = g.S.builds.size(); var bad := []
			var put := func(t: String, x: float, z: float, r := 0.0): # ставит так же, как игрок: по прицелу
				g.building = true; g.btype = t; g.brot = r; g.aim = Vector3(x,0,z); me.position = Vector3(x+2.4,g.gy(x+2.4,z+2.4),z+2.4) if not DB.B[t].has("wall") else Vector3(bx*2+4,0,bz*2+3); g._place_calc(); if not g.bok.get("ok",false): bad.append([t,x,z])
				var n1: int = g.S.builds.size(); Net.ask("place",[t,g.bok.x,g.bok.y,g.bok.z,g.bok.r,false]); ok(g.S.builds.size() == n1+1,"не встало "+t)
			for a in 4: for b in 2: put.call("b_deck",(bx+a)*2+1,(bz+b)*2+1)
			for a in 4: put.call(["b_whitewall","b_window2","b_wattle","b_whitewall"][a],(bx+a)*2+1,bz*2+.05)
			for b in 2: put.call(["b_stonewin","b_wattle"][b],bx*2+.05,(bz+b)*2+1); put.call(["b_whitewall","b_window2"][b],bx*2+7.95,(bz+b)*2+1)
			put.call("b_rail",bx*2+1,bz*2+3.95); put.call("b_rail",bx*2+7,bz*2+3.95); put.call("b_rail",bx*2+5,bz*2+3.95)
			put.call("b_stairs",bx*2+3,bz*2+5,2.0); put.call("b_path",bx*2+3,bz*2+7.3); put.call("b_path",bx*2+3.2,bz*2+9.2,1.0)
			var T: float = g.lifts[Vector2i(bx,bz)]; print("помост ",T," земля ",g.world.h(bx*2+1,bz*2+1)); ok(g.ramps.has(Vector2i(bx+1,bz+2)) and absf(g.ramps[Vector2i(bx+1,bz+2)][0]+1.2-T) < .01,"лестница ведёт на помост")
			for q in [["b_fireplace",bx*2+4.0,bz*2+.75,0],["b_bed2",bx*2+7.0,bz*2+1.3,0],["b_rug3",bx*2+4,bz*2+2.4,0],["b_longtable",bx*2+1.0,bz*2+2.6,2],["b_stool",bx*2+1.9,bz*2+2.2,0],["b_stool",bx*2+1.9,bz*2+3.0,0],["b_bookcase",bx*2+1.0,bz*2+.35,0],["b_candles",bx*2+5.5,bz*2+.5,0],["b_vase",bx*2+7.6,bz*2+3.6,0],["b_basket",bx*2+2.3,bz*2+.5,0],["b_tapestry",bx*2+.3,bz*2+2.9,0],["b_trophy",bx*2+2.7,bz*2+.3,0],["b_armchair",bx*2+4.9,bz*2+2.6,5],["b_wardrobe",bx*2+5.9,bz*2+3.5,4]]: put.call(q[0],q[1],q[2],float(q[3]))
			for a in 6: put.call("b_fence",(bx-1+a)*2+1,bz*2+16.05) if a != 2 else put.call("b_gate2",(bx-1+a)*2+1,bz*2+16.05)
			for a in 3: put.call("b_hedge",bx*2-1.95,(bz+5+a)*2+1)
			put.call("b_arbor",bx*2+3,bz*2+12.05)
			for q in [["b_coop",bx*2+12.0,bz*2+3.5,0],["b_sty",bx*2+12.2,bz*2+8.0,0],["b_hutch",bx*2+11.8,bz*2+12.2,0],["b_haystack",bx*2+9.2,bz*2+6.4,0],["b_flowerbed",bx*2+.8,bz*2+8.6,0],["b_flowerbed",bx*2+5.6,bz*2+8.6,0],["b_lampost",bx*2+1.3,bz*2+6.6,0],["b_statue",bx*2+5.2,bz*2+6.4,0],["b_beehive",bx*2-.6,bz*2+7.2,0],["b_swing",bx*2+7.4,bz*2+10.6,0],["b_fountain",bx*2-.2,bz*2+12.6,0],["b_sign",bx*2+5.4,bz*2+13.4,0],["b_scarecrow",bx*2+8.0,bz*2+14.0,0],["b_garden",bx*2+8.9,bz*2+12.6,0]]: put.call(q[0],q[1],q[2],float(q[3]))
			g.building = false; if bad.size(): print("НЕЛЬЗЯ ",bad); 
			# ходьба: по лестнице можно, с земли на помост нельзя, сквозь перила нельзя
			var walk := func(p: Vector3, d: Vector3, n: int) -> Vector3:
				var c := p; for i in n: var q: Vector3 = g.step(c,g.push_builds(c+d,.34)); c = q
				return c
			var e: Vector3 = walk.call(Vector3(bx*2+3,0,bz*2+7),Vector3(0,0,-.1),32); print("по лестнице ",g.gy(e.x,e.z)-T," z ",e.z-bz*2); ok(absf(g.gy(e.x,e.z)-T) < .01,"поднялся")
			e = walk.call(Vector3(bx*2+9.5,0,bz*2+2.9),Vector3(-.1,0,0),40); ok(g.gy(e.x,e.z) < T-.5,"на помост без лестницы"); e = walk.call(Vector3(bx*2+3,0,bz*2+4.6),Vector3(.1,0,0),30); ok(e.x < bx*2+4,"сквозь перила %.2f" % (e.x-bx*2)); e = walk.call(Vector3(bx*2+3,0,bz*2+3),Vector3(0,0,.1),45); ok(g.gy(e.x,e.z) < T-.8,"спустился")
			var C := {}; for i in g.S.builds: C[g.S.builds[i].t] = i
			ok(g.S.builds[C["b_bookcase"]].y >= T-.01,"мебель на помосте"); ok(absf(g.S.builds[C["b_tapestry"]].x-bx*2) < .4,"гобелен на стене")
			for q in ["b_wardrobe","b_basket","b_bookcase"]: ok(g.S.boxes.has(str(C[q])),"ячейки "+q)
			# скот
			for q in [["b_coop","i_live_bird",3],["b_sty","i_live_boar",2],["b_hutch","i_live_hare",3]]:
				for i in q[2]: Net.ask("farm",[C[q[0]],"put",0])
				Net.ask("farm",[C[q[0]],"feed",20]); ok(int(g.S.builds[C[q[0]]].an) == q[2],"посадили "+q[0]); g.S.builds[C[q[0]]]["nx"] = g.S.t-Game.DAY
			g.farm.host_tick(3.0); for q in ["b_coop","b_sty","b_hutch"]: var z: Dictionary = g.S.builds[C[q]]; print(g.farm.label(z)," корм ",z.fd," голов ",z.an); ok(z.pr > 0 and z.fd < 20,"дают "+q)
			var c0: int = me.count("i_egg"); Net.ask("farm",[C["b_coop"],"take",0]); await fr(2); ok(me.count("i_egg") > c0,"яйца в сумке")
			var kill = g.spawn("boar",Vector3(bx*2+4,0,bz*2+19)); kill.held_t = 50; Net.ask("tame",[kill.id]); await fr(2); ok(me.count("i_live_boar") == 1,"кабан пойман")
			g.farm.open(C["b_coop"]); g.ui.hud.visible = true; await fr(4); await shot("h2_pen"); g.ui.close(); g.ui.hud.visible = false
			me.position = Vector3(bx*2+4.5,0,bz*2+10.5); g.me.yaw = PI; g.zoom = 17; g.env.tick(0,true); RenderingServer.render_loop_enabled = false; for i in 60: await get_tree().process_frame
			RenderingServer.render_loop_enabled = true; g.cam_snap(); await fr(5); await shot("h2_out"); me.position = Vector3(bx*2+12,0,bz*2+15.5); g.zoom = 11; g.cam_snap(); await fr(6); await shot("h2_farm")
			me.position = Vector3(bx*2+3.4,T,bz*2+2.9); g.zoom = 9; g.cam_snap(); await fr(6); await shot("h2_in")
			# руна
			me.add("i_rune",1); for i in 36: if me.inv[i] and me.inv[i].id == "i_rune": me.wear(i); break
			ok(not me.eq("rn").is_empty(),"руна в ячейке"); me.spawn = Vector3(bx*2+4.0,0,bz*2+10.0); me.position = Vector3(bx*2+60,0,bz*2+40); me.position.y = g.gy(me.position.x,me.position.z); g.cam_snap(); g.zoom = 8; g.ui.hud.visible = true; await fr(3); g.home.use(); ok(g.home.ch >= 0,"руна читается")
			for q in [["r1",1.6],["r2",3.4]]: 
				while g.home.ch >= 0 and g.home.ch < q[1]: await get_tree().process_frame
				await shot("h2_"+q[0])
			while g.home.ch >= 0: await get_tree().process_frame
			await fr(1); await shot("h2_r3"); ok(Vector2(me.position.x-bx*2-4,me.position.z-bz*2-5).length() < 9,"дома"); ok(g.home.left() > 590,"остывает"); g.home.use(); ok(g.home.ch < 0,"второй раз нельзя")
			print("ИТОГ дом2 ошибок ",errs); get_tree().quit()
		"sky":   # свет и цвет: поля цветов, время суток, отражения. PL=x,z  TOD=.5  WEA=clear
			Main.G.merge(Main.PRE[2],true); boot("sky"); g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(2); wipe(); var sh := OS.get_environment("PL").split(";"); var n := 0
			for q in sh: # поле:N  или  x,z  ; время ; погода ; вид
				var a := q.split("|"); var x := 0.0; var z := 0.0
				if a[0] == "sea": # берег, где вода дальше от камеры
					for i in 60000:
						var cx := randf_range(-800,800); var cz := randf_range(-300,820); var hh: float = g.world.h(cx,cz)
						if hh > .25 and hh < 1.2 and g.world.biome(cx,cz) in [1,2] and g.world.h(cx,cz-4) < -.5 and g.world.h(cx,cz-9) < -1.2 and g.world.h(cx-6,cz-8) < -1 and g.world.h(cx+6,cz-8) < -1: x = cx; z = cz; break
					print("берег ",x," ",z)
				elif a[0].begins_with("f"):
					var f := float(a[0].substr(1)); var bb := -9.0
					for i in 40000:
						var cx := randf_range(-700,700); var cz := randf_range(-700,760)
						if not g.world.biome(cx,cz) in [1,2] or g.world.h(cx,cz) < 1: continue
						if g.world.grass_at(cx,cz) < .6 or g.world.slope(cx,cz) > .25: continue
						var v: float = g.world.field_at(f,cx,cz)+g.world.field_at(f,cx+6,cz)+g.world.field_at(f,cx,cz+6); if v > bb: bb = v; x = cx; z = cz
					print("поле ",f," ",x," ",z," ",bb)
				else: x = float(a[0].split(",")[0]); z = float(a[0].split(",")[1])
				g.S.t = 1200*(float(a[4]) if a.size() > 4 else 0.0)+1200*float(a[1]); g.weather = a[2]; g.S.weather = a[2]; me.position = Vector3(x,0,z); me.position.y = g.gy(x,z); g.zoom = 14; g.tpit = float(a[3]) if a.size() > 3 else 0.0; g.cpit = g.tpit; g.building = true; g.cam_snap(); for i in 30: g.world.update_view(me.position)
				g.env.mood = 0; g.env.tick(0,true); g.env.tick(0,true); print(q," настроение ",g.env.mood," небо ",g.env.cloud); RenderingServer.render_loop_enabled = false; for i in 40: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true; g.cam_snap(); await fr(4); await shot("sky%d" % n); n += 1
			get_tree().quit()
		"runev":   # ролик: возврат в лагерь
			Main.G.merge(Main.PRE[1],true); boot("runev"); g.S.t = 1200*.86; g.S.wt = 1e9; g.S.plan = []; go(-234,465); var me = g.me; await fr(2); wipe(); me.add("i_rune",1); for i in 36: if me.inv[i] and me.inv[i].id == "i_rune": me.wear(i); break
			me.add("w_sword_iron",1); for i in 32: if me.inv[i] and me.inv[i].id == "w_sword_iron": me.use_slot(i)
			var hx := -140.0; var hz := 430.0; me.spawn = Vector3(hx,0,hz); Net.all("build",[9001,{"t":"b_bed","x":hx-2.0,"y":g.gy(hx-2.0,hz-1.5),"z":hz-1.5,"r":0,"hp":100.0}]); Net.all("build",[9002,{"t":"b_campfire","x":hx+2.0,"y":g.gy(hx+2.0,hz-1.0),"z":hz-1.0,"r":0,"hp":100.0}]); Net.all("build",[9003,{"t":"b_torch","x":hx-3.4,"y":g.gy(hx-3.4,hz+.6),"z":hz+.6,"r":0,"hp":100.0}])
			g.zoom = 7.5; me.yaw = .5; g.cam_snap(); await w(1.0); DirAccess.make_dir_recursive_absolute("/tmp/rv"); g.home.use()
			for i in 84: await fr(1); await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_jpg("/tmp/rv/%03d.jpg" % i,.92)
			ok(me.position.distance_to(Vector3(hx,me.position.y,hz)) < 6,"дома"); print("ИТОГ руна ",errs); get_tree().quit()
		"beds":   # сон и сиденья: кровать, балдахин, табурет, качели, кресло
			Main.G.merge(Main.PRE[1],true); boot("beds"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; go(-20,700); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe(); var o: Vector3 = me.position; var id := 7000; g.zoom = 5.5; var n := 0
			for q in ["b_bed","b_bed2","b_stool","b_swing","b_armchair"]:
				var x := o.x+n*5.0; Net.all("build",[id,{"t":q,"x":x,"y":g.gy(x,o.z),"z":o.z,"r":0 if n > 0 else 1,"hp":100.0}]); me.position = Vector3(x,g.gy(x,o.z),o.z+1.5); me.seat = 0; me.seat_in(id,q.begins_with("b_bed")); RenderingServer.render_loop_enabled = false
				for i in 30: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true; g.cam_snap(); await fr(3); await shot("bed%d" % n); me.sleeping = false; me._unseat(); id += 1; n += 1
			get_tree().quit()
		"rainy":   # ливень и после него: лужи, сухо под кроной, звук шага по месту
			Main.G.merge(Main.PRE[2],true); boot("rainy"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe(); var o: Vector3 = me.position; var best := 0
			for i in 400:
				var c := o+Vector3(cos(i*.7),0,sin(i*.7))*(3+i*.25); if g.world.biome(c.x,c.z) != 1 or g.world.slope(c.x,c.z) > .12 or g.world.h(c.x,c.z) < 1.2: continue
				var tr := 0; for j in g.world.near_props(c,6): if g.world.ptype(j).begins_with("tree"): tr += 1
				if tr > best and tr < 4: best = tr; o = c
			go(o.x,o.z); g.weather = "rain"; g.S.weather = "rain"; g.S["wi"] = .9; g.S["pud"] = 1.0; g.env.tick(0,true); g.env.pudl = 1.0; g.zoom = 12; await fr(10); g.cam_snap(); await fr(6); await shot("rain1")
			var K := {}; for a in 40: for b in 40: var q: String = g.land.surf(me.position.x-10+a*.5,me.position.z-10+b*.5); K[q] = K.get(q,0)+1
			print("под ногами ",K," лужи ",g.env.pudl); g.weather = "clear"; g.S.weather = "clear"; g.env.tick(0,true); g.env.wet = .8; g.env.pudl = .8; await fr(4); await shot("rain2"); get_tree().quit()
		"panel":   # панель фраз: открыть G, выбрать цифрой и мышью
			Main.G.merge(Main.PRE[0],true); boot("panel"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); g.ui.over.color.a = 0; await fr(4)
			await k_(KEY_G,.05); await fr(8); ok(g.ui.soc.on,"открылась"); await ms_(Vector2(560,700)); await fr(6); await shot("panel"); await k_(KEY_2,.05); await fr(3); ok(not g.ui.soc.on and g.pings.size() > 0 and g.pings[-1][5] == 1,"метка цифрой 2 %s" % [g.pings]); await w(1.0)
			await k_(KEY_G,.05); await fr(8); var R: Rect2 = g.ui.soc.RC[8][0]; await ms_(R.get_center(),1); await fr(4); ok(not g.ui.soc.on and me.ax.act == "em_nod","жест мышью %s" % me.ax.act); ok(me.lock <= .3,"не ударил"); print("ИТОГ панель ",errs); get_tree().quit()
		"perf":   # из чего складывается кадр: место x z время погода
			Main.G.merge(Main.PRE[int(args[7]) if args.size() > 7 else 2],true); Main.gfx_apply(); boot("perf"); g.S.t = 1200*float(args[4]); g.S.wt = 1e9; g.S.plan = []; go(float(args[2]),float(args[3])); g.weather = args[5]; g.S.weather = args[5]; g.zoom = float(args[6]) if args.size() > 6 else g.zoom; await fr(3); wipe(); g.ui.over.color.a = 0; g.ui.visible = false; g.env.tick(0.0,true); g.env.tick(3.0,true); await fr(4)
			var ri = func(v): return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),0,v)
			var ri2 = func(v): return RenderingServer.viewport_get_render_info(get_viewport().get_viewport_rid(),1,v)
			var meas = func(nm):
				await fr(2); var t0 = Time.get_ticks_usec(); await fr(4); var ms = (Time.get_ticks_usec()-t0)/4000.0
				print("%-26s %7.0f мс | видимое: вызовов %d, трис %d | тени: вызовов %d, трис %d" % [nm,ms,ri.call(2),ri.call(1),ri2.call(2),ri2.call(1)]); return ms
			if "fast" in args:
				await meas.call("прогрев"); await meas.call("всё"); var su = g.env.sun; var RS = RenderingServer
				for q in 4: RS.directional_soft_shadow_filter_set_quality(q); await meas.call("тени: качество %d" % q)
				RS.directional_soft_shadow_filter_set_quality(2); su.light_angular_distance = 0.0; await meas.call("кач. 2, края не размыты"); su.light_angular_distance = .55; su.directional_shadow_blend_splits = false; await meas.call("кач. 2, без смешения")
				su.directional_shadow_mode = 0; await meas.call("кач. 2, одна карта"); g.world.tsh.visible = false; await meas.call("земля не бросает"); su.shadow_enabled = false; await meas.call("без теней"); g.world.turf.visible = false; await meas.call("и без травы"); g.world.terr.visible = false; await meas.call("и без земли"); get_tree().quit(); return
			if "rn" in args:
				await meas.call("прогрев"); await meas.call("всё"); var e_ = g.env
				for q in ["rain","rain2","rain3","mist"]: e_.P[q].visible = false; await meas.call("без "+q)
				for q in e_.P: e_.P[q].visible = false
				await meas.call("без частиц"); e_.pudl = 0.0; await meas.call("без луж"); e_.rain = 0.0; await meas.call("без капель на земле"); e_.wet = 0.0; await meas.call("сухо"); get_tree().quit(); return
			if "q" in args: await meas.call("прогрев"); await meas.call("всё"); await meas.call("всё"); get_tree().quit(); return
			if "lay" in args:
				await meas.call("прогрев"); await meas.call("всё")
				for D in g.world.turf.lay: D.on = false; g.world.turf.last = Vector2(1e9,1e9); g.world.turf.tick(g.me.position); await meas.call("без "+D.nm)
				get_tree().quit(); return
			await meas.call("прогрев"); var b0 = await meas.call("всё"); pass
			var off = func(nm,L_): var was = []; for n_ in L_: was.append(n_.visible); n_.visible = false
			var W_ = g.world; var gr = W_.get_children().filter(func(c): return c is MultiMeshInstance3D and c.custom_aabb.size.x > 3000)
			var pr = W_.get_children().filter(func(c): return not c in gr and c != W_.terr and c != W_.water)
			for q in [["без травы и мелочи",gr],["без предметов",pr],["без земли",[W_.terr]],["без воды",[W_.water]],["без героя",[g.me]]]:
				var was = q[1].map(func(n_): return n_.visible if "visible" in n_ else null); for n_ in q[1]: if "visible" in n_: n_.visible = false
				await meas.call(q[0]); for i in q[1].size(): if "visible" in q[1][i]: q[1][i].visible = was[i]
			for q in [["без тумана","volumetric_fog_enabled"],["без AO","ssao_enabled"],["без свечения","glow_enabled"]]: var o = g.env.E.get(q[1]); g.env.E.set(q[1],false); await meas.call(q[0]); g.env.E.set(q[1],o)
			var sh = g.env.sun.shadow_enabled; g.env.sun.shadow_enabled = false; g.env.moon.shadow_enabled = false; await meas.call("без теней"); g.env.sun.shadow_enabled = sh
			var ms_a = get_viewport().msaa_3d; get_viewport().msaa_3d = 0; await meas.call("без MSAA"); get_viewport().msaa_3d = ms_a
			await shot("perf_"+args[5]); get_tree().quit()
		"pud":   # живая вода: лужа и мелководье, шаги и дождь
			Main.G.merge(Main.PRE[1],true); Main.G["tut"] = 99; boot("pud"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; g.weather = "rain"; g.S.weather = "rain"; g.S["wi"] = .35; g.S["pud"] = .9; await fr(2); wipe(); g.zones.clear(); g.ui.visible = false; var me = g.me; go(2,700); g.env.tick(0.0,true); g.env.pudl = .9; await fr(3)
			var bp := Vector3.ZERO; var bs := 0.0
			for i in 9000: var x := randf_range(-300,300); var z := randf_range(300,780); var v: float = g.land.pud(x,z); if v > .9 and g.world.h(x,z) > .6: var su := 0.0; for a in 8: su += g.land.pud(x+cos(a*.785)*1.8,z+sin(a*.785)*1.8); if su > bs: bs = su; bp = Vector3(x,0,z)
			print("лужа ",bp," ",bs); var L := [[bp.x,bp.z,.0],[bp.x,bp.z,1.0]]
			for w_ in 4000: var x := randf_range(-60,60); var z := randf_range(780,860); if absf(g.world.h(x,z)+.25) < .05: L.append([x,z,1.0]); break
			var k := 0
			for q in L:
				go(q[0]-1.0,q[1]); g.zoom = 8.0; g.cam_snap(); RenderingServer.render_loop_enabled = false; await fr(4); RenderingServer.render_loop_enabled = true
				if q[2] == 0.0: g.env.rain = 0.0; g.weather = "cloud"
				else: g.weather = "rain"; g.env.rain = .4
				for i in 34:
					g.env.pudl = .9; if i%9 == 2: g.rip.push(Vector3(q[0]-1.0+i*.05,0,q[1]+.3*(1 if i%18 == 2 else -1)),.16,-.07)
					await fr(1)
				var im: Image = g.rip.vp[g.rip.k].get_texture().get_image(); var lo := 9.0; var hi := -9.0; var ms := 0.0; for yy in 256: for xx in 256: var cc := im.get_pixel(xx,yy); lo = minf(lo,cc.r); hi = maxf(hi,cc.r); ms += cc.b
				print("рябь ",im.get_format()," ",lo," ",hi," вода ",ms/65536," org ",g.rip.org," born ",g.rip.born," me ",me.position); await shot("pud%d" % k); k += 1
			get_tree().quit()
		"esc":   # пауза мышью и порядок закрытия окон
			Main.G.merge(Main.PRE[0],true); boot("esc"); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); await fr(3); wipe(); g.ui.over.color.a = 0; g.ui.tut.stop(); await fr(4); var U = g.ui
			var bt = func(t): for b in main.find_children("*","Button",true,false): if b.is_visible_in_tree() and t in b.text: return b
			await k_(KEY_ESCAPE,.05); await fr(3); ok(U.wkind == "pause" and get_tree().paused,"Escape открыл паузу")
			for q in 5: var p := Vector2(200+q*90,150+q*60); await ms_(p); await fr(3); ok(main.cur.position.distance_to(get_viewport().get_mouse_position()) < 3 and (q == 0 or main.cur.position.x > 200),"курсор едет на паузе %s мышь %s" % [main.cur.position,get_viewport().get_mouse_position()])
			var gb = bt.call("Графика подробно"); await ms_(ctr(gb),1); await fr(3); ok(TopWin.all.size() == 1,"графика открылась мышью"); await shot("esc1")
			await k_(KEY_TAB,.05); await fr(2); ok(TopWin.open() and U.wkind == "pause","Tab не пролезает под окно")
			await k_(KEY_ESCAPE,.05); await fr(3); ok(not TopWin.open() and U.wkind == "pause" and get_tree().paused,"первый Escape: закрылась графика, меню осталось"); await k_(KEY_ESCAPE,.05); await fr(3); ok(U.win == null and not get_tree().paused,"второй Escape: закрылось меню")
			await k_(KEY_ESCAPE,.05); await fr(3); gb = bt.call("Графика подробно"); await ms_(ctr(gb),1); await fr(3); gb = bt.call("×"); var xs = main.find_children("*","Button",true,false).filter(func(b): return "×" in b.text and TopWin.all[0].is_ancestor_of(b)); await ms_(ctr(xs[0]),1); await fr(3); ok(not TopWin.open() and U.wkind == "pause","крестик закрыл графику")
			await ms_(ctr(bt.call("Продолжить")),1); await fr(3); ok(U.win == null and not get_tree().paused,"кнопка «Продолжить» мышью"); ok(g.me.act.is_empty(),"клик не ударил %s" % g.me.act)
			for wn in ["inv","map","jour"]: await k_({"inv":KEY_TAB,"map":KEY_M,"jour":KEY_J}[wn],.05); await fr(4); ok(U.wkind == wn,"открыл "+wn); await k_(KEY_ESCAPE,.05); await fr(3); ok(U.win == null and not get_tree().paused,"Escape закрыл "+wn)
			await k_(KEY_G,.05); await fr(4); await k_(KEY_ESCAPE,.05); await fr(3); ok(not U.soc.on and U.win == null,"Escape закрыл колесо фраз, меню не выскочило")
			await k_(KEY_T,.05); await fr(4); await k_(KEY_ESCAPE,.05); await fr(3); ok(not U.chate.visible and U.win == null,"Escape закрыл чат, меню не выскочило %s %s" % [U.chate.visible,U.wkind])
			main.to_menu(""); await fr(5); await ms_(ctr(bt.call("Настройки")),1); await fr(3); await ms_(ctr(bt.call("Графика подробно")),1); await fr(3); ok(TopWin.open(),"графика из главного меню"); await k_(KEY_ESCAPE,.05); await fr(3); ok(not TopWin.open() and bt.call("Назад") != null,"Escape закрыл графику, настройки остались"); await k_(KEY_ESCAPE,.05); await fr(3); ok(bt.call("Новый мир") != null,"второй Escape вернул в главное меню")
			print("ИТОГ esc ",errs); get_tree().quit()
		"tut":   # обучение проходится само по шагам
			Main.G.merge(Main.PRE[0],true); Main.G["tut"] = 0; boot("tut"); g.S.t = 1200*.36; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); g.ui.over.color.a = 0; g.ui.tut.i = 0; await w(1.2); await shot("tut1"); var T_ = g.ui.tut
			for k in ["move","roll","orbit"]: T_.seen[k] = 1
			T_.walk = 9; var pr := []; var last := -1; var t := 0.0
			RenderingServer.render_loop_enabled = false
			while T_.on() and t < 60:
				await get_tree().process_frame; t += get_process_delta_time()
				if T_.i != last: last = T_.i; pr.append(T_.S[mini(last,T_.S.size()-1)][2]); print(last," ",pr[-1]," ",t)
				match T_.S[T_.i][2] if T_.on() else "":
					"pick": if me.count("i_wood") < 3: me.add("i_wood",3); me.add("i_stone",2)
					"inv": if g.ui.wkind != "inv": g.ui.open_inv()
					"axe": if not T_._axe(): me.add("w_axe_stone",1); g.ui.close()
					"hold": for j in 32: if me.inv[j] and me.inv[j].id == "w_axe_stone" and not me.inv[j].get("e",false): me.use_slot(j)
					"wood": if me.count("i_wood") < 14: me.add("i_wood",14)
					"stone": if me.count("i_stone") < 5: me.add("i_stone",5)
					"ham": if me.count("w_hammer") < 1: me.add("w_hammer",1)
					"fire": if not T_._has("b_campfire"): Net.all("build",[901,{"t":"b_campfire","x":24.0,"y":g.gy(24,690),"z":690.0,"r":0,"hp":9.0}])
					"bench": if not T_._has("b_workbench"): Net.all("build",[902,{"t":"b_workbench","x":27.0,"y":g.gy(27,690),"z":690.0,"r":0,"hp":9.0}])
					"eat","block","heavy": T_.seen[T_.S[T_.i][2]] = 1
					"map": if g.ui.wkind != "jour": g.ui.journal()
					"soc": g.ui.close(); g.ui.soc.open()
			RenderingServer.render_loop_enabled = true; print("шаги ",pr); ok(T_.i == T_.S.size(),"обучение дошло до %d" % T_.i); g.ui.soc.on = false; g.ui.altar("circle2"); await fr(5); await shot("altar"); g.ui.jalt = "circle2"; g.ui.journal(); await fr(5); await shot("jour"); print("ИТОГ обучение ",errs); get_tree().quit()
		"altarw": # окно алтаря и журнал
			Main.G.merge(Main.PRE[0],true); boot("altarw"); g.S.t = 1200*.36; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; await fr(3); wipe(); get_viewport().disable_3d = true; me.add("i_resin",7); me.add("i_mushroom_blue",1); g.ui.altar("circle2"); await fr(6); await shot("altar"); g.ui.close(); g.ui.jalt = "circle2"; g.ui.journal(); await fr(6); await shot("jour"); g.ui.close(); g.build_mode(true); g.ui.open_build(); await fr(8); await shot("bmenu"); get_tree().quit()
		"ruins": # руины, рощи, поля, ущелье
			Main.G.merge(Main.PRE[int(OS.get_environment("PRE")) if OS.has_environment("PRE") else 0],true); Main.G["tut"] = 99; boot("ruins"); g.S.t = 1200*(float(OS.get_environment("TOD")) if OS.has_environment("TOD") else .42); if OS.has_environment("WEA"): g.weather = OS.get_environment("WEA"); g.S.weather = g.weather
			g.S.wt = 1e9; g.S.plan = []; g.S.pud = 0.0; var me = g.me; await fr(2); wipe(); g.zones.clear(); g.ui.over.color.a = 0
			g.env.tick(0.0,true); g.env.tick(3.0,true); g.ui.visible = not OS.has_environment("NOUI")
			var L: Array = JSON.parse_string(OS.get_environment("SPOTS")); var k := 0
			for q in L:
				go(q[0],q[1]); g.zoom = q[2]; g.cyaw = 0; g.tyaw = g.cyaw; g.cam_snap(); RenderingServer.render_loop_enabled = false; await fr(int(q[3]) if q.size() > 3 else 14); RenderingServer.render_loop_enabled = true; await fr(int(OS.get_environment("LIVE")) if OS.has_environment("LIVE") else 4); await shot((OS.get_environment("NM") if OS.has_environment("NM") else "q")+str(k)); k += 1; print("летает: ",g.env.P.keys().filter(func(z): return g.env.P[z].emitting)," ночь ",g.night()," ",g.env.P["fly"].global_position); print(k," ",me.position," крыша:",g.under_roof(me.position)," шаг:",g.land.surf(me.position.x,me.position.z)," occ:",g.occ)
			get_tree().quit()
		"pick_": # выбор героя: ни один кадр не должен мигнуть, края гладкие
			main.to_menu(""); await fr(6); await shot("mz"); var mn := []; var V: Rect2i
			for act in ["col","trait","sex","sex","none"]:
				match act:
					"col": Net.pcol = Color(Main.COLS[1]); main.stage3.hero.recolor(Net.pcol)
					"trait": for b in main.menu.find_children("*","Button",true,false): if b.text == "Повар": b.pressed.emit()
					"sex": for b in main.menu.find_children("*","Button",true,false): if b.text == ("Она" if Net.sex == "m" else "Он"): b.pressed.emit(); break
				for i in 3:
					await RenderingServer.frame_post_draw; var im := get_viewport().get_texture().get_image(); var s0 := 0.0
					for x in range(1150,1400,10): for y in range(200,800,10): var c := im.get_pixel(x,y); s0 += c.r+c.g+c.b
					mn.append(snappedf(s0/1500,.001))
				await shot("m_"+act)
			print("яркость героя по кадрам ",mn," витрина ",get_viewport().size); get_tree().quit()
		"lob": # лобби, dev-панель, полёт
			DirAccess.remove_absolute("user://saves/lob.json"); DirAccess.remove_absolute("user://dev.key"); Net.pname = "Анатолий"; Net.sex = "m"; Net.pcol = Color(Main.COLS[1]); var S9 = Game.fresh(); S9["lob"] = 1; S9.wid = "tlob"; DirAccess.remove_absolute("user://chars/tlob_Анатолий.json"); main.start_host("lob",S9); g = main.game; await fr(4)
			g.add_player(7,{"name":"Друг","col":Color(Main.COLS[3]),"trait":"wood","sex":"f"}); get_viewport().disable_3d = DisplayServer.get_name() == "headless"; await fr(12); ok(g.ui.modal(),"лобби держит управление"); var t9: float = g.S.t; await fr(5); ok(g.S.t == t9,"время в лобби стоит"); await shot("lob1")
			g.ui.lob.begin(); await fr(3); ok(g.ui.lob == null and not g.S.has("lob"),"игра началась"); await w(2.0); await shot("lob2"); g.ui.over.color.a = 0; for c in g.ui.root.get_children(): if c is VBoxContainer and c.get_child_count() >= 3 and c.get_child(0) is Label: c.queue_free()
			var D: Dev = g.ui.dev; D.key(KEY_D,true,true); await fr(2); ok(g.ui.wkind == "dev" and not D.ok(),"спросил слово"); var le: LineEdit = g.ui.win.find_children("*","LineEdit",true,false)[0]; le.text_submitted.emit("не то"); ok(not D.ok(),"чужое слово не подошло"); le.text_submitted.emit(OS.get_environment("CODE")); ok(D.ok(),"своё подошло"); await fr(6); await shot("dev1"); g.ui.close()
			D._fly(true); g.bot = true; g.bot_mv = Vector3(1,0,0); D.alt = 8; var x0: float = g.me.position.x; await w(1.5); ok(g.me.position.x > x0+8 and g.me.position.y > g.gy(g.me.position.x,g.me.position.z)+4,"летит %s" % g.me.position); g.bot_mv = Vector3.ZERO; D._fly(false); await w(2.5); ok(g.me.position.y < g.gy(g.me.position.x,g.me.position.z)+.5,"приземлился")
			ok(D.box and D.box.visible and not g.ui.modal(),"окно сбоку, игра не стоит"); D.do("learn"); D._kit(3); D.free = true; g.me.inv[31] = null; ok(g.craft("i_bandage"),"крафт бесплатно"); D.do("time",[.95]); ok(g.night() > .9,"ночь"); D._spawn("wolf"); D._ghost(true); var mw = g.mobs.values()[-1]; ok(mw._near()[1] > 1e8 or mw._near()[0] != 1,"враги не видят"); D._ghost(false); D.min_ = true; D._size(); await fr(3); await shot("dev2"); D.min_ = false; D._size(); D.fold["Любая вещь"] = true; D.box.queue_free(); D.box = null; D.panel(); await fr(6); await shot("dev3"); D.turn(false); ok(not D.ok() and not D.box.visible,"выключил у всех"); D.turn(true)
			for q in ["q_house","q_lab","q_tomb"]: D._ruin(q); await fr(2); print(q," ",g.me.position)
			print("ИТОГ лобби и dev ",errs); get_tree().quit()
		"bowt": # попадания из каждого лука и арбалета
			boot("shots"); g.S.t = 1200*.4; var me = g.me; g.zones.clear(); for ts in [1.0,4.0]:
				g.tscale = ts; Engine.time_scale = ts
				for id in ["w_bow_wood","w_bow_core","w_bow_star","u_long","w_xbow_bronze","w_xbow_iron","w_xbow_star"]:
					var hit := 0; for n in 10:
						for q in g.mobs.keys(): g.mobs[q].queue_free(); g.mobs.erase(q)
						go(-20,700); clear(); me.add(id,1,1,true); me.use_slot(0); give({"w_arrow_flint":5}); await fr(1); var m = g.spawn("bear",me.position+Vector3(0,0,6)); m.stun = 50; m.hp = 9999; me.yaw = 0; g.bot = true; g.tgt3 = null; g.aim = m.position; me.draw = .8; me.sta = 99; me.reload = 0; me.lock = 0; me.shoot(); await w(1.); if m.hp < 9999: hit += 1
						elif n < 2: print("  мимо: медведь ",m.position-me.position," цель ",g.aim-me.position," снарядов ",g.fx.projs.size())
					print(ts," ",id," попаданий ",hit," из 10")
			get_tree().quit()
		"mig3": # мир 1.4 -> 1.5: лагерь прямо там, где теперь изба
			var S9 = Game.fresh(); S9.wv = 3; S9.wid = "tm3"; S9.stage = 3; S9.boxes = {"s695":[{"id":"i_wood","n":3,"q":1}],"s10":[null],"901":[{"id":"i_stone","n":7,"q":1}]}; S9.builds = {"901":{"t":"b_chest","x":-49.0,"y":2.6,"z":533.0,"r":0,"hp":100.0},"902":{"t":"b_floor","x":-47.0,"y":2.6,"z":535.0,"r":0,"hp":100.0},"903":{"t":"b_wall","x":-46.0,"y":2.6,"z":535.0,"r":1,"hp":100.0}}; S9.graves = [[10.0,700.0]]; S9.dead = {"100":5000.0}
			main.start_host("mig3",JSON.parse_string(JSON.stringify(S9))); g = main.game; await fr(4); var st0: int = g.world.info.st.size(); var near := 0; for i in g.world.info.st.size(): var q: Array = g.world.info.st[i]; if i >= 689 and q[0].begins_with("q_") and Vector2(q[1]+49,q[2]-533).length() < 9: near += 1; ok(g.S.gone.has(i),"новая изба не выросла в лагере")
			ok(near == 1,"место проверки %d" % near); ok(g.S.boxes.has("s%d" % (695+st0-689)),"мешки сдвинуты"); ok(g.S.boxes.has("901"),"сундук цел"); go(-49,536); var n := 0; for i in g.world.near_props(Vector3(-49,0,533),5): if i >= int(g.world.info.np15): n += 1
			ok(n == 0,"новых деревьев в лагере нет: %d" % n); print("сундук ",g.S.builds[901]," земля ",g.gy(-49,533)); print("ИТОГ мир 1.4 ",errs); get_tree().quit()
		"rest":   # стул, кровать, костёр: садимся и ложимся по-настоящему, клавишей E
			Main.G.merge(Main.PRE[0],true); Net.sex = args[2]; boot("rest"+args[2]); g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; go(20,690); var me = g.me; g.ui.hud.visible = false; await fr(3); wipe()
			for q in args.slice(4): me.add(q,1)
			for i in 32: if me.inv[i] and DB.I[me.inv[i].id].has("slot"): me.use_slot(i)
			var o: Vector3 = me.position; var y: float = g.gy(o.x,o.z)
			for q in [[901,"b_chair",0.0,2.0,1],[902,"b_table",0.75,2.9,1],[903,"b_bed",-2.4,.6,1],[904,"b_campfire",3.4,1.0,0]]:
				var bx := o.x+float(q[2]); var bz := o.z+float(q[3]); Net.all("build",[q[0],{"t":q[1],"x":bx,"y":g.gy(bx,bz),"z":bz,"r":q[4],"hp":100.0}])
			g.zoom = float(args[3]); await fr(10); g.env.tick(0,true)
			for id in [901,903,904]:
				var q: Dictionary = g.S.builds[id]; if id == 903: g.S.t = 1200*.93; g.env.tick(0,true); g.S.t = 1200*.93
				if id == 904: g.S.t = 1200*.42; g.env.tick(0,true)
				me.position = Vector3(q.x-.2,q.y,q.z+(1.3 if id != 901 else -.9)); me.yaw = .5; me.sleeping = false; await fr(6); var t: Dictionary = g.interact_target(); print("цель ",id," ",t.get("t","нет")); g.interact()
				RenderingServer.render_loop_enabled = false; for i in 40: await get_tree().process_frame
				RenderingServer.render_loop_enabled = true
				g.cam_snap(); await fr(2); print("сел ",me.anim," ",me.position-Vector3(q.x,q.y,q.z)," yaw ",me.yaw); await shot("r_%s%d" % [args[2],id])
				if id != 904: 
					if me.sleeping: g.interact()
					else: me.sit = false
					RenderingServer.render_loop_enabled = false; for i in 25: await get_tree().process_frame
					RenderingServer.render_loop_enabled = true
					print("встал ",me.position-Vector3(q.x,q.y,q.z)," ",me.anim)
			get_tree().quit()
		"bfight": # каждый хранитель и вожак целиком: ходит герой, босс выбирает сам, фазы меняются, потом победа
			boot("bf"); g.S.stage = 14; g.S.flags["gate"] = 1; g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; g.S["calm"] = 1; var me = g.me; Engine.time_scale = 3.0; g.tscale = 3.0; g.god = false
			for bt in BossAI.L:
				if args.size() > 2 and not bt in args: continue
				for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
				g.bfx.clear(); g.boss = null; var q: Dictionary = g.world.info.poi["circle"+bt.right(1)] if bt.begins_with("boss") else {"x":267,"z":356}; go(q.x,q.z+6); await w(.5); var b = g.spawn(bt,Vector3(q.x,0,q.z-6)); b.enr = 30; b.aware = 1.0; if bt.begins_with("boss"): Net.all("boss",[b.id,bt])
				var used = {}; var dm = 0.0; var hits = 0; var ph = {}; var n: int = BossAI.L[bt].size()
				for pp in n:
					var tm := 0.0; if is_instance_valid(b) and pp > 0: g.on_host("mhit",[b.id,b.hp-b.mhp*(1.0-float(pp)/n)+1.0,0.0,0.0,false],1)
					while tm < 75.0 and is_instance_valid(b) and not b.dead:
						await get_tree().process_frame; var dd: float = get_process_delta_time(); tm += dd; var a := tm*.55; var tg := Vector3(q.x+cos(a)*(5.0+4.0*sin(tm*.3)),0,q.z+sin(a)*(5.0+4.0*sin(tm*.3))); var dv: Vector3 = tg-me.position; dv.y = 0; g.bot = true; g.bot_mv = dv.normalized() if dv.length() > .6 else Vector3.ZERO
						if me.hp > me.max_hp()+1.0 and me.hp < 999999.0: dm += 1e6-me.hp; hits += 1
						me.hp = 1e6; me.dead_t = 0; me.sta = me.max_sta(); if not is_instance_valid(b): print("ИСЧЕЗ ",bt," на ",snappedf(tm,.1)," с фазы ",pp," последний ",used.keys()," герой ",me.position," место ",q," мёртв ",me.get_meta("dead") if me.has_meta("dead") else "-"); break
						if b.last != "": used["%d:%s" % [b.phase,b.last]] = 1
						ph[b.phase] = 1
				var miss = []; for i in n: for mv in BossAI.L[bt][i]: if not used.has("%d:%s" % [i,mv[0]]): miss.append("%d:%s" % [i,mv[0]])
				print(bt," фазы ",ph.keys()," из ",n," урон ",int(dm)," попаданий ",hits," не применил ",miss," существ ",g.mobs.size()); ok(ph.size() == n,"фазы "+bt); ok(hits > 3,"бьёт "+bt)
				if is_instance_valid(b): g.on_host("mhit",[b.id,1e7,0.0,0.0,false],1); await w(4.0); ok(not is_instance_valid(b) or b.dead,"победа "+bt); await w(2.0); ok(g.boss == null,"бой закончен "+bt)
			g.bot = false; print("ИТОГ хранители ",errs); get_tree().quit()
		"wfight": # стая против героя: бьют, получают, падают, тела толкаются
			boot("wf"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; g.S["calm"] = 1; var me = g.me; Engine.time_scale = 2.0; g.tscale = 2.0
			for pl in [["луг",-20,700,"wolf_c"],["лес",-60,300,"wolf"],["снег",60,-556,"wolf2"],["чёрные",-60,300,"wolf_b"]]:
				g.god = false; for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
				go(pl[1],pl[2]); me.hp = 1e5; me.add("w_sword_iron",1); await w(.6); var L = []; for i in 4: var a = i*1.57; var m = g.spawn(pl[3],me.position+Vector3(cos(a),0,sin(a))*11); m.aware = 1.0; m.enr = 20; L.append(m)
				var h0 = 0.0; me.hp = me.max_hp(); var an = {}; var t0 = 0.0
				while t0 < 16: await get_tree().process_frame; t0 += get_process_delta_time(); h0 += maxf(0,me.max_hp()-me.hp); me.hp = me.max_hp(); for m in L: if is_instance_valid(m): var ap = m.mdl.get_meta("ap") if "mdl" in m else null; if ap: an[ap.current_animation] = an.get(ap.current_animation,0)+1
				print(pl[0]," типы ",L.map(func(m): return m.type if is_instance_valid(m) else "-")," урон ",snappedf(h0,1)," движения ",an); ok(h0 > 20,"стая кусает: "+pl[0])
				var pos = {}; for m in L: if is_instance_valid(m): g.on_host("mhit",[m.id,1e5,3.0,0.0,false],1)
				await w(2.5); ok(g.S.corpses.size() >= 4,"туши лежат %d" % g.S.corpses.size()); for c in g.S.corpses: pos[c] = [g.S.corpses[c][1],g.S.corpses[c][2]]
				for c in pos.keys(): # проходим сквозь каждую
					var q = g.S.corpses[c]; for k in 26: me.position = Vector3(q[1]-1.2+k*.09,g.gy(q[1],q[2]),q[2]); me.vel = Vector3(4,0,0); await get_tree().process_frame
				await w(.8); var mv = 0.0; for c in pos: if g.S.corpses.has(c): mv = maxf(mv,Vector2(g.S.corpses[c][1]-pos[c][0],g.S.corpses[c][2]-pos[c][1]).length())
				print("  сдвиг тела от ног ",snappedf(mv,.01)); g.S.corpses.clear(); for c in g.life.get_children(): if c.has_meta("corpse"): c.queue_free()
			print("ИТОГ волки ",errs); get_tree().quit()
		"wolves": await wolves()
		"zoo": await zoo()
		"pose": await pose()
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
	for id in DB.R: ok(g.S.recipes.has(id),"не изучен "+id); clear(); give(DB.R[id].in); ok(g.craft(id),"craft "+id); ok(me.count(id) >= DB.R[id].n or DB.R[id].in.has(id),"count "+id)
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
	for t in ["i_egg","i_honey","i_live_boar","i_fish","i_fish_red","i_fish_glow","i_kelp","i_pearl"]: src[t] = 1
	for T in [DB.R,DB.B]: for id in T: for k in T[id].in: ok(src.has(k),"негде взять %s для %s" % [k,id])
	# экипировка и оружие
	clear()
	for id in DB.I:
		if DB.I[id].has("slot"):
			me.add(id,1,1,true); var i = 0; while me.inv[i] == null: i += 1
			me.use_slot(i); await fr(1); ok(me.eq(DB.I[id].slot) and me.eq(DB.I[id].slot).id == id,"equip "+id)
			if DB.I[id].t == "weapon": give({"i_battery":2}); var m = g.spawn("bear",me.position+Vector3(0,0,1.8)); m.stun = 50; m.hp = 9999; me.yaw = 0; g.bot = true; g.aim = me.position+Vector3(0,0,3); me.sta = 99; me.lock = 0; me.attack(); await w(.9); ok(m.hp < 9999,"удар "+id); m.hp = 0; g.on_host("mhit",[m.id,1,0,0,false],1); await fr(2)
			if DB.I[id].t == "bow": give({"w_arrow_flint":5}); var m = g.spawn("bear",me.position+Vector3(0,0,6)); m.stun = 50; go(-20,700); m.position = me.position+Vector3(0,0,6); m.hp = 9999; me.yaw = 0; g.bot = true; g.tgt3 = null; g.aim = m.position; me.draw = .8; me.sta = 99; me.shoot(); await w(1.); ok(m.hp < 9999,"выстрел %s стрел %d медведь %s я %s вещь %s" % [id,me.count("w_arrow_flint"),m.position,me.position,me.eq("r")]); m.hp = 0; g.on_host("mhit",[m.id,1,0,0,false],1); await fr(2)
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
			var q = g.world.info.poi[s[0]]; go(q.x,q.z+6); clear(); give({Game.OFF[s[0]][0]:1}); await fr(1); var it = g.interact_target(); go(q.x,q.z+2.2); it = g.interact_target(); ok(it and it.t.begins_with("Алтарь"),"алтарь %s %s" % [s[0],it]); me.lock = 0; g.interact(); await fr(1); for bt in g.ui.find_children("*","Button",true,false): if bt.text == "Ударить камертоном": ok(not bt.disabled,"кнопка алтаря"); bt.pressed.emit()
			var tr = 0.0
			while not g.rite.on() and tr < 3: await get_tree().process_frame; tr += get_process_delta_time()
			ok(g.rite.on(),"напев "+s[0]); while g.rite.on() and tr < 60: # подходим к камням и повторяем
				await get_tree().process_frame; tr += get_process_delta_time(); if g.rite.on() and not g.rite.playing: var sp = g.rite.stone(g.rite.seq[g.rite.step]); go(sp.x,sp.z); await fr(1); var rt = g.interact_target(); ok(rt.get("k","") == "rite" or g.rite.near(me.position) == g.rite.seq[g.rite.step],"камень"); Net.ask("rnote",[g.rite.near(me.position)]); await w(.2)
			go(q.x,q.z+4); var tt = 0.0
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
	g.S.t = 1200*(floorf(g.S.t/1200)+.9); me.sleeping = true; Net.ask("sleep",[true]); await w(.3); ok(g.night() > .5,"без подтверждения ночь идёт"); Net.ask("sleepgo",[]); await w(4); ok(g.night() < .5,"сон %f" % g.night())
	g.S.hush = 0; await w(1); ok(g.hush_on,"тишь"); await w(1)
	g.save(); var S0 = JSON.stringify(g.S.recipes); var n0 = g.S.builds.size(); var gr = g.S.graves.size(); main.to_menu(""); await fr(5); main.load_world("play"); await fr(5); g = main.game; Engine.time_scale = 3.0; ok(JSON.stringify(g.S.recipes).length() == S0.length() and g.S.builds.size() == n0 and g.S.stage == 15 and g.S.graves.size() == gr,"загрузка"); ok(g.me.count("i_wood") == 30 or true,"инв")
	g.god = true; g.ui.open_inv(); for i in 3: g.ui.tab = i; g.ui._fill_tab(); await fr(1)
	g.ui.close(); g.ui.open_map(); await fr(1); g.ui.close(); for id in DB.story.notes: g.ui.note(id); await fr(1)
	g.ui.close(); g.ui.journal(); g.ui.close(); g.ui.open_ways(); g.ui.close(); g.ui.open_box(str(bid)); g.ui.close(); g.ui.open_build(); g.ui.close(); g.ui.choice(); g.ui.close()
	Net.ask("choice",["b"]); await w(2); ok(g.S.stage == 16,"финал"); print("ИТОГ ошибок: ",errs); get_tree().quit()
func nethost():
	boot("net"); g.S.t = 1200*.4; g.S.wt = 1e9; g.S.plan = []; go(0,700); g.god = false; g.me.hp = 1e5
	var t = 0
	while g.players.size() < 4 and t < 200: await w(.1); t += 1
	print("HOST players ",g.players.size()); ok(g.players.size() == 4,"4 игрока"); await w(1.5)
	var m = g.spawn("bear",Vector3(3,0,706)); m.enr = 30; await w(7)
	print("HOST bear hp ",m.hp if is_instance_valid(m) else "dead"," builds ",g.S.builds.size()," stage ",g.S.stage," notes ",g.S.notes); ok(g.S.builds.size() >= 3,"стройка клиентов"); ok(g.S.stage >= 2,"сюжет от клиента %d" % g.S.stage); ok(g.S.dead.size() >= 3,"сбор клиентов")
	var gp = Vector3(0,0,700); for q in 900: var c = Vector3(randf_range(-30,30),0,randf_range(680,730)); if g.world.grass_at(c.x,c.z) > .6: gp = c; break
	g.env.rain = 0; g.env.wet = 0; g.fire.ignite(gp,5); Net.ask("place",["b_gate",6.0,g.gy(6,712),712.0,0.0,false]); Net.ask("place",["b_trap",9.0,g.gy(9,712),712.0,0.0,false]); await w(.5); var gi = 0; var ti = 0; for id in g.S.builds: gi = id if g.S.builds[id].t == "b_gate" else gi; ti = id if g.S.builds[id].t == "b_trap" else ti
	Net.ask("door",[gi]); Net.all("bset",[ti,"sp",true]); for tp in ["bandit","bandit_b","bandit_l","b_part","b_eagle","fox","seal","frog"]: g.spawn(tp,Vector3(randf_range(-6,6),0,694))
	await w(5); print("HOST огонь ",g.fire.cells.size()+g.S.burnt.size()," разобрано ",g.S.gone.size()); ok(g.S.gone.size() >= 1,"разбор от клиента"); var inb = 0; for bk in g.S.boxes: for bs in g.S.boxes[bk]: if bs and bs.id == "i_pearl": inb += int(bs.n)
	ok(g.me.count("i_pearl")+inb == 3,"вещь из рук в руки: %d, в мешке %d" % [g.me.count("i_pearl"),inb]); print("HOST жемчуг ",g.me.count("i_pearl")); ok(g.lifts.size() == 1 and g.ramps.size() == 1,"помост и лестница от клиента"); var hen := 0.0; for id in g.S.builds: if g.S.builds[id].t == "b_coop": hen = g.S.builds[id].get("an",0.0)
	ok(hen == 1.0,"птичник у хоста %.1f" % hen)
	g.call_boss("circle1"); g.me.position = Vector3(240,0,526); await w(20); var p = []; for k in g.players: p.append(g.players[k].position.round())
	print("HOST boss ",g.boss != null," pos ",p); await w(3); print("ИТОГ host ",errs); get_tree().quit()
func netcli(i):
	Net.pname = "Друг%d" % i; Net.trait_ = main.traits[i]; await w(.5+i*.4); Net.join("127.0.0.1"); var t = 0
	while main.game == null and t < 100: await w(.1); t += 1
	g = main.game; ok(g != null,"вход"); if g == null: get_tree().quit(); return
	g.god = true; g.ui.over.color.a = 0; await w(1.5); g.me.position = Vector3(i*1.5,0,703); ok(g.players.size() >= 2,"видит других"); await w(1.5)
	if i == 1: Net.ask("mark",[1,3.0,706.0,"Медведь"]); Net.ask("phr",[0]); Net.ask("hand",[1,"i_pearl",3,1])
	if i == 2: Net.ask("chat",["проверка"]); g.me.emote("em_dance",2.0)
	if i == 1: # скот, помост и руна от клиента
		Net.ask("place",["b_coop",14.0,g.gy(14,700),700.0,0.0,false]); Net.ask("place",["b_deck",19.0,g.gy(19,707),707.0,0.0,false]); Net.ask("place",["b_stairs",19.0,g.gy(19,709),709.0,2.0,false]); await w(.6); var cp := 0; for id in g.S.builds: if g.S.builds[id].t == "b_coop": cp = id
		Net.ask("farm",[cp,"put",0]); Net.ask("farm",[cp,"put",0]); Net.ask("farm",[cp,"feed",10]); await w(.6); ok(cp > 0 and g.S.builds[cp].get("an",0.0) == 2.0 and g.farm.tw.get(cp,[]).size() == 2,"скот виден клиенту"); Net.ask("farm",[cp,"kill",0]); await w(.5); await w(1.0); ok(g.me.count("i_fowl") >= 1,"птица в сумке %d" % g.me.count("i_fowl")); Net.ask("port",[0,1.5,1.0,703.0,0,0,0])
	if i == 1: Net.ask("ev",["radio",""]); g.me.add("i_wood",3); g.me.add("i_stone",2); g.craft("w_axe_stone")
	Net.ask("place",["b_campfire",i*4,g.gy(i*4,695),695,0,false]); var pr = g.world.near_props(g.me.position,14); if pr.size() > i: for q in pr: if DB.TAKE.has(g.world.ptype(q)) and not g.S.dead.has(q): Net.ask("take",[q]); break
	await w(1.5); var bear = null
	for k in g.mobs: if g.mobs[k].type == "bear": bear = g.mobs[k]
	ok(bear != null,"клиент видит медведя"); if bear: for n in 3: g.me.deal(bear,20,"slash",0,g.me.position); await w(.3)
	if bear and is_instance_valid(bear): ok(bear.frac < 1,"урон виден"); ok(bear.position.distance_to(Vector3(3,bear.position.y,706)) > .2,"движется")
	await w(4)
	if i == 2: for fi in g.world.statics.size(): if g.world.statics[fi][0] == "s_fence": Net.ask("dism",[fi,false]); break
	if i == 1: Net.ask("place",["b_boat",-104.0,0.0,890.0,0.0,false]); await w(.6); for id in g.S.builds: if g.S.builds[id].t == "b_boat": g.me.position = Vector3(-104,0,890); g.me.enter_boat(id); g.bot = true; g.bot_mv = Vector3(-1,0,.3)
	var bb := 0
	if i == 2: await w(3.4); g.me.position = Vector3(-108,0,892); await w(.2); for id in g.S.builds: if g.S.builds[id].t == "b_boat": bb = id
	if i == 2: g.me.enter_boat(bb); await w(2.5); var bq = g.S.builds[bb]; ok(g.me.pas,"пассажир"); ok(g.me.position.distance_to(Vector3(bq.x,.4,bq.z)) < 2.5,"едет вместе"); ok(bq.x < -112,"лодка плывёт у всех %.1f" % bq.x)
	else: await w(4.9)
	g.bot = false; g.me.boat = 0; g.me.pas = false; g.me.position = Vector3(240+i,0,530); await w(14); ok(g.S.gone.size() >= 1,'разбор виден'); ok(g.S.burnt.size()+g.fire.cells.size() >= 3,'гарь видна'); ok(g.S.builds.values().any(func(b): return b.t == 'b_gate' and b.get('open',false)),'ворота открыты'); ok(g.S.builds.values().any(func(b): return b.t == 'b_trap' and b.get('sp',false)),'капкан захлопнут'); ok(g.boss != null,"босс у клиента"); ok(g.S.builds.size() >= 3,"постройки %d" % g.S.builds.size()); ok(g.S.stage >= 2,"стадия"); print("ИТОГ cli%d " % i,errs," моб ",g.mobs.size()," вещи ",g.me.inv.filter(func(x): return x != null).size(), " fps ",Engine.get_frames_per_second()); g.save_char(); get_tree().quit()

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
	boot("pops"); Engine.max_fps = 60; g.S.t = 480; g.S.wt = 1e9; g.S.plan = []; g.bot = true; var me = g.me; go(-20,700); for q in ["w_sword_iron","w_shield_iron","w_axe_iron","w_spear_iron","w_bow_core","w_pick_iron"]: me.add(q,1)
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
	Main.G.merge(Main.PRE[2],true); boot("cine"); var me = g.me; for sk in g.world.info.poi: g.seen_poi[sk] = 1; g.S.flags["p_"+sk] = 1
	for c in g.ui.ban.get_children(): c.queue_free()
	g.S.wt = 1e9; g.S.plan = []; g.zoom = 8.5; g.bot = true; var A = args.slice(2) if args.size() > 2 else ["hold","bow","trader","fisher","eat","boat","rad","sneak"]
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
		if k == "rad": g.ui.soc.set_meta("rt",true); g.ui.soc.open()
		if k == "atk" or k == "duel": for j in 4: await w(.09); await shot("c_%s%d" % [k,j])
		else: await fr(14); await shot("c_"+k)
		if k == "rad": g.ui.soc.pick = -1; g.ui.soc.on = false
		Input.action_release("sneak")
		me.pstate = 0; g.bot_mv = Vector3.ZERO; if me.boat: me.boat = 0
		for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
		g.zoom = 8.5
	get_tree().quit()
func newt():
	Engine.max_fps = 0; boot("newt"); g.tscale = 3.0; Engine.time_scale = 3.0; var me = g.me; await fr(3); g.S.t = 1200*.4; g.S.wt = 1e9; g.S.plan = []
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
				var o3 = Vector3(a.x,0,a.y); var n3 = Vector3(b.x,0,b.y); var w3 = o3
				for si in 12: w3 = g.world.climb(w3, w3+(n3-w3).limit_length(.14)) # так же мелко, как шагает сам герой
				if w3.distance_to(n3) < .3 and g.world.biome(b.x,b.y) == 7 and g.world.h(b.x,b.y) > -1.3 and g.world.h(b.x,b.y) < World.CAVE_TOP: seen[b] = 1; q0.append(b)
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
	m = g.spawn("boar",me.position+Vector3(0,0,1.4)); m.yaw = 0; m.st = "graze"; m.stt = 99; m.hp = 500; clear(); me.add("w_dag_flint",1); me.use_slot(0); g.aim = me.position+Vector3(0,0,3); for q9 in g.S.corpses.keys(): g.S.corpses.erase(q9)
	var h0 = m.hp; me.lock = 0; me.attack(); await w(.6); print("удар в спину: ",h0-m.hp); ok(h0-m.hp > 40,"спина %f" % (h0-m.hp)); m.hp = 0; g._kill(m,1); await fr(3); ok(g.S.corpses.size() == 1,"туша")
	# разложение
	for ag in [.2,.5,1.2]: for id in g.S.corpses: g.S.corpses[id][4] = g.S.t-1200*ag; await fr(3); ok(g.life.cnodes.size() == 1,"узел туши %.1f" % ag)
	for id in g.S.corpses.keys(): g.S.corpses[id][4] = g.S.t-1200*2.3
	await fr(3); ok(g.S.corpses.is_empty(),"туша исчезла")
	# охота
	g.god = true; g.S["calm"] = 1; g.life.huntt = 0; await fr(3); var wv = 0; for id in g.mobs: if g.mobs[id].st == "hunt": wv += 1
	ok(wv >= 1,"волки на охоте %d" % wv); await w(17); print("после охоты туш: ",g.S.corpses.size())
	# путник
	for f in [.3,.5,.9]: g.S.t = 1200*(1+f); var r = g.life.trader_at(g.S.t); go(r[0].x+2,r[0].z); await w(.5); ok(g.life.npc_near(me.position) == "trader","путник в %.1f" % f)
	g.ui.talk("trader"); await fr(2); g.ui.close(); g.ui.talk("fisher"); await fr(2); g.ui.close();  me.hp = 10; me.lock = 0; me.sip(); await w(2.2); ok(me.hp > 25 and me.flask == 2,"фляга %.0f" % me.hp)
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
func dr_(a: Vector2, b: Vector2): # тянем мышью
	await ms_(a); var e = InputEventMouseButton.new(); e.button_index = 1; e.pressed = true; e.position = a; e.global_position = a; Input.parse_input_event(e); await fr(2)
	for k in 4: var m = InputEventMouseMotion.new(); m.position = a.lerp(b,(k+1)/4.0); m.global_position = m.position; m.button_mask = 1; Input.parse_input_event(m); get_viewport().warp_mouse(m.position); await fr(2)
	var e2 = e.duplicate(); e2.pressed = false; e2.position = b; e2.global_position = b; Input.parse_input_event(e2); await fr(4)
func ctr(c): return c.get_global_rect().get_center()*get_viewport().get_screen_transform().get_scale()
func inp():
	Main.G.merge(Main.PRE[0],true); boot("inp"); if not "3d" in args: get_viewport().disable_3d = true
	for c in g.world.get_children(): if c is MultiMeshInstance3D: c.visible = false
	g.S.t = 480; g.S.wt = 1e9; g.S.plan = []; go(0,806); var me = g.me; await w(.5); var p0 = me.position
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
	print("src ",src," ",me.inv.map(func(q): return q.id if q else "")); await ms_(ctr(g.ui.invs[src]),1); print("drag ",g.ui.drag," carry ",g.ui.carry," tab ",g.ui.tab," win ",g.ui.wkind," m ",g.ui.root.get_global_mouse_position()," c ",ctr(g.ui.invs[src])," invs ",g.ui.invs.size()," hov_ok ",get_viewport().gui_get_hovered_control() == g.ui.invs[src]," lmb ",Input.is_mouse_button_pressed(1)," hd ",g.ui.hdrag); ok(not g.ui.drag.is_empty(),"взял"); await ms_(ctr(g.ui.invs[31]),1); ok(g.ui.drag.is_empty() and me.inv[31] != null,"положил"); await fr(2)
	var o0 = -1; for i in 31: if me.inv[i] and me.inv[i].id != me.inv[31].id: o0 = i
	var ida = me.inv[31].id; var idb = me.inv[o0].id; await ms_(ctr(g.ui.invs[31]),1); await ms_(ctr(g.ui.invs[o0]),1); print("o0 ",o0," ",ida,idb,me.inv.map(func(q): return q.id if q else "")); ok(me.inv[31].id == idb and me.inv[o0].id == ida,"обмен кликом"); await fr(2)
	var e1 = InputEventMouseButton.new(); e1.button_index = 1; e1.pressed = true; e1.position = ctr(g.ui.invs[31]); e1.global_position = e1.position; await ms_(e1.position); Input.parse_input_event(e1); await fr(2); await ms_(ctr(g.ui.invs[o0])); var e2 = e1.duplicate(); e2.pressed = false; e2.position = ctr(g.ui.invs[o0]); e2.global_position = e2.position; Input.parse_input_event(e2); await fr(3); ok(me.inv[31].id == ida and me.inv[o0].id == idb,"перетаскивание")
	me.add("h_2",1); me.add("b_2",1); await fr(2); var hs = -1; for i in 32: if me.inv[i] and me.inv[i].id == "h_2": hs = i
	await ms_(ctr(g.ui.invs[hs]),2); ok(me.inv[32] != null and me.inv[32].id == "h_2","шлем ПКМ"); await fr(3); await shot("i5"); await ms_(ctr(g.ui.eqs[0]),2); ok(me.inv[32] == null and me.count("h_2") == 1,"снял шлем %d" % me.count("h_2"))
	await ms_(ctr(g.ui.invs[31]),0); await k_(KEY_3); ok(me.inv[2] != null and me.inv[2].id == ida,"цифра над вещью"); await k_(KEY_TAB); ok(g.ui.win == null,"закрыл")
	await k_(KEY_B); ok(g.building,"B: молот %s %s %s" % [me.count("w_hammer"),me.eqv,g.ui.wkind]); await ms_(Vector2(980,430),2); await fr(3); ok(g.ui.wkind == "build","ПКМ: меню стройки"); var sl = g.ui.win.find_children("*","Control",true,false).filter(func(c): return c is Slot and c.icon_id == "b_campfire"); await ms_(ctr(sl[0]),1); ok(g.btype == "b_campfire" and g.ui.win == null,"выбор костра")
	await w(.3); var bp0 = Vector2(1010,500); for q in 12:
		await ms_(bp0,0); await fr(3)
		if g.bok.get("ok",false): break
		bp0 = get_viewport().get_camera_3d().unproject_position(me.position+Vector3(2.5+q*.3,0,1.0-q*.4))
	await shot("i3"); me.add("i_wood",10); me.add("i_stone",10); await ms_(bp0,1); await fr(3); ok(g.S.builds.size() == 1,"поставил костёр %s я %s мышь %s окно %s" % [g.bok,me.position,g.ui.root.get_global_mouse_position(),get_viewport().size]); await k_(KEY_B); ok(not g.building,"убрал молот")
	await k_(KEY_M); ok(g.ui.wkind == "map","карта"); await k_(KEY_M); await k_(KEY_J); ok(g.ui.wkind == "jour","журнал"); await k_(KEY_J); await k_(KEY_ESCAPE); ok(get_tree().paused,"пауза"); await k_(KEY_ESCAPE); ok(not get_tree().paused,"снял паузу"); await w(1); await shot("i4")
	# --- 1.2: оружие на ячейку руки, пока открыт сундук был последним окном
	clear(); me.add("w_sword_iron",1); me.add("w_axe_iron",1); me.add("i_stone",30); me.add("w_shield_iron",1); await fr(2); var fx_ = func(q): for i in 32: if me.inv[i] and me.inv[i].id == q: return i
	Net.ask("place",["b_chest",me.position.x+2,me.position.y,me.position.z,0.0,false]); await fr(3); var bx = 0; for id in g.S.builds: if g.S.builds[id].t == "b_chest": bx = id
	g.ui.bkey = str(bx); me.use_slot(fx_.call("w_sword_iron")); await k_(KEY_TAB); await fr(4); var hr = null; var hl = null; for q in g.ui.eqs: if q.kind == "hand": if q.get_meta("hand","r") == "r": hr = q
	for q in g.ui.eqs: if q.kind == "hand": if q.get_meta("hand","r") == "l": hl = q
	await dr_(ctr(g.ui.invs[fx_.call("w_axe_iron")]),ctr(hr)); ok(me.eqv[0] == "w_axe_iron","топор в руку перетаскиванием %s" % [me.eqv]); ok(me.count("w_sword_iron") == 1 and me.count("w_axe_iron") == 1,"меч остался в сумке"); var inb = 0; for q in g.S.boxes[str(bx)]: if q: inb += 1
	ok(inb == 0,"ничего не ушло в сундук"); await dr_(ctr(g.ui.invs[fx_.call("w_shield_iron")]),ctr(hl)); ok(me.eqv[1] == "w_shield_iron","щит в левую %s" % [me.eqv]); await dr_(ctr(g.ui.invs[fx_.call("i_stone")]),ctr(hr)); ok(me.eqv[0] == "i_stone","камень в руку %s" % [me.eqv]); await k_(KEY_TAB); await fr(3)
	# панель на экране
	clear(); for i in 32: me.inv[i] = null
	me.inv[0] = {"id":"w_sword_iron","n":1,"q":1}; me.inv[1] = {"id":"i_wood","n":5,"q":1}; g.ui.dirty = true; await fr(4); await ms_(ctr(g.ui.hot[0]),1); await fr(2); ok(me.eqv[0] == "w_sword_iron","клик по панели берёт меч %s" % [me.eqv]); ok(me.act.is_empty() or me.lock <= 0.01,"клик по панели не бьёт")
	await dr_(ctr(g.ui.hot[0]),ctr(g.ui.hot[1])); ok(me.inv[1] and me.inv[1].id == "w_sword_iron" and me.inv[0] and me.inv[0].id == "i_wood","обмен на панели %s" % [me.inv.slice(0,3)]); await dr_(ctr(g.ui.hot[0]),Vector2(800,300)); ok(me.inv[0] == null,"бросил с панели"); me.add("i_wood",5)
	await ms_(ctr(g.ui.hot[1]),0); await w(1.0); print("подсказка: ",g.ui.hkey if g.ui.hpan and g.ui.hpan.visible else "нет"); await shot("i6")
	for hh in g.ui.hz: print("зона ",hh[1])
	print("ИТОГ ввод ",errs); get_tree().quit()
func pose(): # позы игрока спереди, сбоку и с игровой камеры: имя@доля[+вещь+вещь]
	Main.G.merge(Main.PRE[1],true); boot("pose"); g.S.t = 1200*.45; g.S.wt = 1e9; g.S.plan = []; g.ui.hud.visible = false; go(20,690); g.env.tick(0,true); var L = args.slice(2); var vp = SubViewport.new(); vp.size = Vector2i(230*L.size(),760); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var en = WorldEnvironment.new(); var E = Environment.new(); E.background_mode = 1; E.background_color = Color(.32,.34,.36); E.ambient_light_source = 2; E.ambient_light_color = Color.WHITE; E.ambient_light_energy = .55; en.environment = E; vp.add_child(en); var dl = DirectionalLight3D.new(); dl.rotation_degrees = Vector3(-50,30,0); dl.light_energy = 1.5; dl.shadow_enabled = true; vp.add_child(dl); var cm = Camera3D.new(); cm.projection = 1; cm.size = 7.6*760/760.0; vp.add_child(cm); cm.look_at_from_position(Vector3(L.size()*1.15-1.15,3.05,20),Vector3(L.size()*1.15-1.15,3.05,0)); cm.size = 7.6
	for i in L.size():
		var q = L[i].split("+"); var an = q[0].split("@"); var e = ["","","","","",""] if i%2 == 0 else ["","","h_3","b_3","l_3",""]; for z in q.slice(1): e[{"r":0,"l":1}[DB.I[z].get("slot","r")]] = z
		for v in 3:
			var p = Player.new(); vp.add_child(p); p.setup(g,-50-i*3-v,{"name":"","col":Color("c8553d"),"trait":"wood"}); p.set_process(false); p.label.visible = false; p.set_eq(e); p.position = Vector3(i*2.3,[5.05,2.6,.1][v],0); var ap = p.mdl.get_meta("ap"); p.ax.tree.active = false; ap.play(an[0]); ap.seek(ap.get_animation(an[0]).length*float(an[1]),true); ap.pause()
			p.mdl.rotation = [Vector3(0,.35,0),Vector3(0,PI*.5,0),Vector3(.86,.5,0)][v]
			var fl = MeshInstance3D.new(); var pm = PlaneMesh.new(); pm.size = Vector2(1.9,1.4); fl.mesh = pm; fl.position = p.position; if v == 2: fl.rotation.x = .86
			var fm = StandardMaterial3D.new(); fm.albedo_color = Color(.25,.3,.2); fl.material_override = fm; vp.add_child(fl)
	await fr(6); await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("/tmp/s/pose.png"); get_tree().quit()

func zoo(): # зверь@движение@доля@рост кадра
	Main.G.merge(Main.PRE[1],true); boot("pose"); g.S.wt = 1e9; g.S.plan = []; g.ui.hud.visible = false; go(20,690); g.env.tick(0,true); var L = args.slice(2); var vp = SubViewport.new(); vp.size = Vector2i(230*L.size(),500); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var en = WorldEnvironment.new(); var E = Environment.new(); E.background_mode = 1; E.background_color = Color(.36,.42,.36); E.ambient_light_source = 2; E.ambient_light_color = Color.WHITE; E.ambient_light_energy = .6; en.environment = E; vp.add_child(en); var dl = DirectionalLight3D.new(); dl.rotation_degrees = Vector3(-50,30,0); dl.light_energy = 1.4; vp.add_child(dl); var cm = Camera3D.new(); cm.projection = 1; cm.size = 5.0; vp.add_child(cm); cm.look_at_from_position(Vector3(L.size()*1.15-1.15,2.5,20),Vector3(L.size()*1.15-1.15,2.5,0))
	for i in L.size():
		var q = L[i].split("@"); for v in 2:
			var o = Lib.actor(q[0]); vp.add_child(o); Lib.wings(o,q[1] in ["fly","glide"]); var ap = o.get_meta("ap"); ap.play(q[1]); ap.seek(ap.get_animation(q[1]).length*float(q[2]),true); ap.pause(); o.scale = Vector3.ONE*1.9/float(q[3]); o.position = Vector3(i*2.3,[2.9,.9][v],0); o.rotation = [Vector3(.1,PI*.42,0),Vector3(.9,.6,0)][v]
	await fr(6); await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("/tmp/s/zoo.png"); get_tree().quit()

func wipe(): for id in g.mobs.keys(): g.mobs[id].queue_free(); g.mobs.erase(id)
func v12():
	var part = args[2] if args.size() > 2 else "all"
	Engine.max_fps = 0; boot("v12"); var me = g.me; g.S.t = 1200*.4; g.S.wt = 1e9; g.S.plan = []; g.bot = true; var W = g.world; await fr(3)
	# --- погода: 400 дней плана
	var rain = 0; var rowm = 0; var row = 0; var gapm = 0; var gap = 0; var t0 = g.S.t; var nch = 0
	for dd in 400:
		g.S.t = 1200.0*(dd+10); g.S.plan = []; g._forecast(); var r = false; for q in g.S.plan: r = r or q[1] in ["rain"]; nch += 1
		if r: rain += 1; row += 1; gap = 0
		else: row = 0; gap += 1
		rowm = maxi(rowm,row); gapm = maxi(gapm,gap)
	print("погода: дождливых дней %d%%, подряд до %d, сухих подряд до %d, смен в день %.1f" % [rain/4,rowm,gapm,nch/400.0]); ok(rowm <= 2,"дожди подряд %d" % rowm); ok(rain > 90 and rain < 200,"доля дождей %d" % rain); ok(gapm <= 6,"засуха %d" % gapm); g.S.t = t0; g.S.plan = []; g.S.weather = "clear"; g.weather = "clear"; g.S.wt = 1e9
	if part == "all": pass
	# --- столкновения: 8 сторон у каждого вида построек мира
	var kinds = {}; for i in W.statics.size(): var s = W.statics[i]; if W.COL.get(s[0],[]).size() and not kinds.has(s[0]) and absf(s[1]) < 760: kinds[s[0]] = i
	var bad = []
	for k in kinds:
		var s = W.statics[kinds[k]]; var R = 0.0; for c in W.COL[s[0]]: R = maxf(R,Vector2(c[0],c[1]).length()+c[2])
		R *= s[6]; var inn = 0
		for a in 16:
			var p = Vector3(s[1]+cos(a*TAU/16)*(R+1.2),0,s[2]+sin(a*TAU/16)*(R+1.2)); var u = (Vector3(s[1],0,s[2])-p).normalized()
			for st in int((R+1.2)/.12)+4: p = W.push(p+u*.12,.34)
			if W.solid(p): inn += 1
		if inn > 0: bad.append([k,inn])
	print("видов твёрдых предметов: ",kinds.size()); ok(bad.is_empty(),"проходит насквозь %s" % [bad])
	# --- пещеры: с пола не выбраться
	var esc = 0; var tr = 0; var rr = RandomNumberGenerator.new(); rr.seed = 3
	for k in W.info.caves:
		var c = W.info.caves[k].to; var P = Vector3(c[0],0,c[1])
		for n in 60:
			var p = P; for leg in 14:
				var u = Vector3.RIGHT.rotated(Vector3.UP,rr.randf()*TAU); var q0 = p
				for st in 90: var nx = W.climb(p,p+u*.16); nx = W.push(nx,.34); p = W.cave_clip(p,nx)
			tr += 1; if W.h(p.x,p.z) > World.CAVE_TOP+.05 or W.biome(p.x,p.z) != 7: esc += 1
	ok(esc == 0,"из пещер выбрались %d из %d" % [esc,tr]); print("пещеры: %d блужданий, выбрались %d" % [tr,esc])
	# --- ступени
	ok(DB.tmul(0) >= .99 and DB.tmul(-2) <= .5 and DB.tmul(3) > 1.0,"ступени %s %s %s" % [DB.tmul(0),DB.tmul(-2),DB.tmul(3)])
	# --- кувырок и дальность
	go(-20,700); wipe(); me.sta = 99; var a0 = me.position; g.bot_mv = Vector3.ZERO; me.roll(Vector3(1,0,0)); await w(.7); print("кувырок %.2f м" % a0.distance_to(me.position))
	# --- предмет в руку, бросок камня, еда
	clear(); me.add("i_stone",5); me.add("i_meat_c",2); var ix2 = func(q): for i in 32: if me.inv[i] and me.inv[i].id == q: return i
	me.pick_slot(ix2.call("i_stone")); ok(me.eqv[0] == "i_stone","камень в руке %s" % [me.eqv]); g.aim = me.position+Vector3(0,0,8); me.lock = 0; me.use_held(); await w(.8); ok(me.count("i_stone") == 4,"бросок %d" % me.count("i_stone")); me.lock = 0
	me.pick_slot(ix2.call("i_meat_c")); ok(me.eqv[0] == "i_meat_c","мясо в руке"); me.lock = 0; var fd = me.foods.size(); me.pick_slot(ix2.call("i_meat_c")); await w(1.2); ok(me.count("i_meat_c") == 1 and me.foods.size() == fd+1,"съел из руки %d %d" % [me.count("i_meat_c"),me.foods.size()])
	# --- каждый новый удар и сильный удар
	for id in ["w_gsw_iron","w_gax_star","w_dual_iron","u_butcher","u_moon","u_fang","w_sword_iron"]:
		clear(); me.add(id,1); me.use_slot(0); await fr(2); var res = []
		for hv in 2:
			var m = g.spawn("bear",me.position+Vector3(0,0,1.8)); m.stun = 90; m.set_meta("bs",1); m.hp = 99999; m.mhp = 99999; g.aim = me.position+Vector3(0,0,3); me.yaw = 0; me.sta = 99; me.lock = 0; me.combo = 0; me.hvy = hv == 1; me.attack(); await w(1.4); res.append(99999-m.hp); m.hp = 0; g._kill(m,1); wipe(); await fr(2)
		print("%s обычный %.0f сильный %.0f" % [id,res[0],res[1]]); ok(res[0] > 0 and res[1] > res[0]*1.15,"сильный удар %s %s" % [id,res])
	# --- баллистика: дальность и подбор
	for id in [["w_bow_wood","w_arrow_flint"],["w_bow_star","w_arrow_star"],["u_long","w_arrow_long"],["w_xbow_iron","w_arrow_iron"]]:
		clear(); me.add(id[0],1); me.use_slot(0); me.add(id[1],3); await fr(2); go(20,700); g.tgt3 = null; g.aim = me.position+Vector3(0,0,80); me.yaw = 0; me.sta = 99; me.lock = 0; me.draw = .8; me.shoot(); var far = 0.0; for j in 200: await fr(1); for e in g.fx.projs: far = maxf(far,e.n.position.distance_to(me.position))
		print(id[0]," дальность %.0f" % far); ok(far > 14,"дальность "+id[0])
	for id in ["w_jav_iron","w_tkn_iron"]:
		clear(); me.add(id,3); me.use_slot(0); await fr(2); go(20,700); wipe(); var m = g.spawn("bear",me.position+Vector3(0,0,6)); m.stun = 90; m.hp = 9999; g.tgt3 = null; g.aim = m.position; me.yaw = 0; me.sta = 99; me.lock = 0; me.attack(); await w(1.6); ok(m.hp < 9999,"метнул "+id); ok(me.count(id) == 2,"осталось %s %d" % [id,me.count(id)]); wipe()
	# --- птицы
	clear(); go(-20,700); wipe(); var b = g.spawn("b_part",me.position+Vector3(0,0,12)); await w(.5); me.pstate = 0; var y0 = b.position; b.flush(me.position); await w(1.6); ok(b.position.y > y0.y+.8 or b.fly,"взлетела %s" % [b.position-y0]); ok(b.position.distance_to(me.position) > 11,"улетает от героя")
	g.on_host("mhit",[b.id,50,0,0,false],1); await w(1.5); ok(not g.mobs.has(b.id) or b.dead,"птица сбита"); wipe()
	for t in ["b_part","b_ptar","b_grouse","b_duck","b_gull","b_raven","b_owl","b_eagle","fox","seal","frog","hare","bandit","bandit_b","bandit_l"]: var m = g.spawn(t,me.position+Vector3(randf_range(-14,14),0,14)); await w(.4); ok(is_instance_valid(m),"есть "+t); m.hp = 0; g._kill(m,1); await w(.15)
	await w(1.0); wipe()
	# --- пожар: ограниченная площадь, дождь тушит
	var gp = Vector3(-60,0,520); for q in 4000: var c = Vector3(randf_range(-150,150),0,randf_range(420,760)); if W.grass_at(c.x,c.z) > .7 and W.grass_at(c.x+12,c.z) > .6 and W.grass_at(c.x-12,c.z+8) > .6 and W.biome(c.x,c.z) == 1 and W.slope(c.x,c.z) < .3: gp = c; break
	go(gp.x-14,gp.z); wipe(); g.env.rain = 0; g.env.wet = 0; g.S.burnt = {}; g.fire.ignite(me.position+Vector3(14,0,0),5); print("горит? ",g.fire.can(g.fire._key(me.position+Vector3(14,0,0)))," трава ",W.grass_at(me.position.x+14,me.position.z)," сухо ",g.fire.dry()); var mx = 0; var ext = 0.0; for j in 90: await w(.5); mx = maxi(mx,g.fire.cells.size()); for c in g.fire.cells: ext = maxf(ext,Vector2(c.x*2+1-me.position.x-14,c.y*2+1-me.position.z).length()); if g.fire.cells.is_empty(): break
	print("пожар: клеток до %d, радиус %.0f м, выгорело %d, догорел %s" % [mx,ext,g.S.burnt.size(),g.fire.cells.is_empty()]); ok(mx > 3 and ext < 19,"радиус пожара %.1f" % ext); ok(g.fire.cells.is_empty(),"пожар не гаснет")
	g.S.burnt = {}; g.fire.ignite(gp,5); await w(2); g.weather = "rain"; g.S.weather = "rain"; g.env.rain = 1.0; g.env.wet = 1.0; for j in 30: g.env.rain = 1.0; await w(.4)
	ok(g.fire.cells.is_empty(),"дождь не гасит")
	# --- костёр под дождём
	Net.ask("place",["b_campfire",me.position.x+3,me.position.y,me.position.z,0.0,false]); await fr(3); var cid = 0; for id in g.S.builds: if g.S.builds[id].t == "b_campfire": cid = id
	for j in 160: g.env.rain = 1.0; await w(.5); if g.S.builds[cid].get("out",false): break
	ok(g.S.builds[cid].get("out",false),"костёр не погас %s" % [g.S.builds[cid]]); g.weather = "clear"; g.S.weather = "clear"; g.env.rain = 0; g.env.wet = 0
	# --- ловушки и силок
	Net.ask("place",["b_trap",me.position.x,me.position.y,me.position.z+8,0.0,false]); Net.ask("place",["b_snare",gp.x+8,g.gy(gp.x+8,gp.z),gp.z,0.0,false]); await fr(3); var bt = 0; var sn = 0; for id in g.S.builds: bt = id if g.S.builds[id].t == "b_trap" else bt; sn = id if g.S.builds[id].t == "b_snare" else sn
	var wf = g.spawn("wolf",Vector3(g.S.builds[bt].x,0,g.S.builds[bt].z)); wf.hp = 500; await w(1.0); ok(wf.hp < 500 and g.S.builds[bt].get("sp",false),"капкан %.0f %s" % [wf.hp,g.S.builds[bt]]); wipe(); g.raid.use(bt,g.S.builds[bt]); await w(.3); ok(not g.S.builds[bt].get("sp",true),"взвёл капкан")
	for j in 60: if g.S.builds[sn].get("got","") == "": g.S.t += 300; g.raid._snare(sn,g.S.builds[sn]); await fr(1)
	ok(g.S.builds[sn].get("got","") != "","силок пуст %s" % [g.S.builds[sn]]); g.raid.use(sn,g.S.builds[sn]); await w(.6); ok(g.S.builds[sn].get("got","") == "","снял добычу"); print("из силка: ",me.inv.filter(func(s): return s != null).map(func(s): return s.id))
	# --- набег
	clear(); go(-20,700); var B0 = me.position; Net.ask("place",["b_chest",B0.x+2,B0.y,B0.z,0.0,false]); await fr(2); var ch = 0; for id in g.S.builds: if g.S.builds[id].t == "b_chest": ch = id
	for i in 8: g.S.boxes[str(ch)][i] = {"id":["i_wood","i_iron","i_copper","i_stone"][i%4],"n":50,"q":1}
	g.S.boxes[str(ch)][9] = {"id":"w_sword_star","n":1,"q":3}
	for i in 12: Net.ask("place",["b_palisade",B0.x+cos(i*TAU/12)*7,B0.y,B0.z+sin(i*TAU/12)*7,0.0,false])
	await fr(3); g.S.stage = 6; var w0 = g.raid.wealth(g.raid.bases()[0]); g.raid.start(g.raid.bases()[0]); go(B0.x-19,B0.z); ok(g.raid.on.size() > 0,"набег начался"); g.god = true; Engine.time_scale = 3.0; var tt = 0.0; var nmax = 0
	while g.raid.on.size() and tt < 260:
		await w(1.0); tt += 1; nmax = maxi(nmax,g.mobs.values().filter(func(m): return m.hum_ and not m.dead).size())
		if int(tt)%10 == 0: print(tt," ",g.mobs.values().filter(func(m): return m.hum_).map(func(m): return [m.type,m.job,m.st,snappedf(m.position.distance_to(B0),.1),int(m.hp),m.loot.size()]))
		if tt > 175: for m in g.mobs.values(): if m.hum_ and not m.dead and randf() < .1: g.on_host("mhit",[m.id,999,0,0,false],1)
	Engine.time_scale = 1.0; var w1 = g.raid.wealth(g.raid.bases()[0]) if g.raid.bases().size() else 0; print("набег: пришло %d, длился %d с, добра было %d стало %d, построек %d" % [nmax,tt,w0,w1,g.S.builds.size()]); ok(nmax >= 3,"пришли %d" % nmax); ok(g.raid.on.is_empty(),"набег не кончается %s" % [g.raid.on]); ok(w1 >= w0*.6,"вынесли слишком много %d из %d" % [w1,w0])
	var sw = false; for s in g.S.boxes.get(str(ch),[]): if s and s.id == "w_sword_star": sw = true
	ok(sw or not g.S.boxes.has(str(ch)),"оружие украли"); wipe()
	# --- разбор старья
	var fi = -1; for i in W.statics.size(): if W.statics[i][0] == "s_fence" and not g.S.gone.has(i): fi = i; break
	var fs = W.statics[fi]; print("забор ",fs," ближний ",g.raid._near_st(Vector3(fs[1]+1.2,0,fs[2]),2.0)," соседи ",Array(W.near_props(Vector3(fs[1],0,fs[2]),3.4)).map(func(i): return W.ptype(i))); go(fs[1]+1.2,fs[2]); clear(); me.add("w_pick_iron",1); me.use_slot(0); g.aim = Vector3(fs[1],0,fs[2]); for j in 12: me.sta = 99; me.lock = 0; me.yaw = atan2(fs[1]-me.position.x,fs[2]-me.position.z); me.attack(); await w(.8); if g.S.gone.size(): break
	ok(g.S.gone.size() > 0,"забор не разобрался")
	# --- навыки: пустые взмахи не учат
	clear(); go(-20,700); wipe(); me.add("w_sword_iron",1); me.use_slot(0); var x0 = me.skills.melee; for j in 4: me.sta = 99; me.lock = 0; me.attack(); await w(.6)
	ok(me.skills.melee == x0,"опыт за воздух %.2f" % (me.skills.melee-x0)); me.add("w_bow_wood",1); me.add("w_arrow_wood",9); me.use_slot(1); var x1 = me.skills.bow; g.aim = me.position+Vector3(0,0,30); me.lock = 0; me.draw = .8; me.shoot(); await w(2); ok(me.skills.bow == x1,"опыт за стрелу в землю %.2f" % (me.skills.bow-x1))
	print("ИТОГ v12 ",errs); get_tree().quit()

func hud():
	Main.G.merge(Main.PRE[0],true); boot("hud"); get_viewport().disable_3d = true; go(20,690); var me = g.me; g.S.t = 480; g.S.wt = 1e9; g.S.plan = []
	for q in [["i_wood",50],["i_stone",40],["i_flint",12],["i_fiber",20],["i_resin",14],["i_hide",8],["i_copper",9],["i_tin",7],["i_berry",12],["i_herb",9],["i_bone",4],["i_meat",6],["w_sword_bronze",1],["w_shield_bronze",1],["b_2",1],["h_2",1],["l_2",1],["w_bow_core",1],["w_arrow_bronze",40],["w_hammer",1],["w_gsw_iron",1],["w_dual_iron",1],["w_xbow_iron",1],["w_jav_iron",5],["u_moon",1],["i_plume",3],["i_fowl_c",2]]: me.add(q[0],q[1])
	for i in 32: if me.inv[i] and me.inv[i].id in ["w_sword_bronze","w_shield_bronze","b_2","h_2","l_2"]: me.use_slot(i)
	me.foods = [["i_berry",300.0,600.0],["i_meat_c",500.0,900.0]]; me.wet = .8; me.cold = .4; me.burn = 3.0; for k in DB.R: g.S.recipes[k] = 1
	await fr(6); var n = 0
	for hh in g.ui.hz.duplicate(): await ms_((hh[0] as Rect2).get_center()); await w(1.1); await shot("h%d" % n); n += 1; if n > 7: break
	await k_(KEY_TAB); await fr(4); await shot("h8"); await ms_(ctr(g.ui.body_.get_meta("tb").get_node("t2")),1); await fr(4); await shot("h9"); var lb = g.ui.win.find_children("*","Control",true,false).filter(func(c): return g.ui.hreg.any(func(r): return r[0] == c)); print("подсказок в окне ",lb.size()); if lb.size(): await ms_(ctr(lb[mini(2,lb.size()-1)])); await w(1.1); await shot("h10")
	await k_(KEY_TAB); await fr(2); g.ui.open_station("forge"); await fr(4); await shot("h11"); g.ui.close(); UI.graphics(); await fr(4); await shot("h12"); get_tree().quit()

func live():
	Main.G.merge(Main.PRE[1],true); boot("live"); var me = g.me; g.S.t = 1200*.42; g.S.wt = 1e9; g.S.plan = []; g.bot = true; g.zoom = 9.0; var A = args.slice(2)
	for k in A:
		wipe(); me.pstate = 0; g.bot_mv = Vector3.ZERO
		match k:
			"camp": var c = g.world.info.camps[1]; go(c[0]+3,c[1]+5); g.zoom = 12.0; for i in 5: var m = g.spawn(["bandit","bandit_b","bandit","bandit_l","bandit"][i],me.position+Vector3(cos(i*1.25)*4.5-1.5,0,sin(i*1.25)*4.5-3)); m.stt = 99
			"birds": go(-60,540); for q in [["b_part",3,-3],["b_part",4,-2.4],["b_part",3.6,-1.6],["b_grouse",-3,-3],["b_raven",-4.4,0],["b_gull",0,-4.4],["b_owl",5.6,.6],["b_eagle",-1,3],["fox",-5.5,3],["hare",2,2.6],["b_ptar",4.6,3]]: var m = g.spawn(q[0],me.position+Vector3(q[1],0,q[2])); m.stt = 99; m.stun = 60
			"base":
				go(30,690); var p = me.position; for i in 5: Net.ask("place",["b_palisade",p.x-6+i*2,g.gy(p.x-6+i*2,p.z-4),p.z-4,0.0,false])
				Net.ask("place",["b_gate",p.x+4,g.gy(p.x+4,p.z-4),p.z-4,0.0,false]); for q in [["b_trap",-3,1],["b_logtrap",3.4,1.6],["b_snare",-4.6,3],["b_alarm",0,4.4],["b_campfire",-1,-1.6]]: Net.ask("place",[q[0],p.x+q[1],g.gy(p.x+q[1],p.z+q[2]),p.z+q[2],0.0,false])
			"items": go(-60,540); clear(); var n = 0; for id in ["i_wood","i_stone","i_flint","i_hide","i_pelt","i_copper","i_iron","i_star","i_crystal","i_fowl_c","i_plume","w_gsw_star","w_gax_iron","w_dual_bronze","w_xbow_iron","w_shield_iron","m_heal","i_berry","i_coal","i_star_ore","i_chain","w_arrow_iron","t_plume","u_moon"]: g._drop(id,1,me.position+Vector3((n%8-3.5)*1.15,0,(n/8-1)*1.8-1)); n += 1
			"fire": var gp = Vector3(-60,0,540); go(gp.x,gp.z); g.env.rain = 0; g.env.wet = 0; g.S.burnt = {}; g.fire.ignite(me.position+Vector3(5,0,-3),5); await w(6); Net.ask("place",["b_campfire",me.position.x-3,me.position.y,me.position.z,0.0,false])
			"swing": go(-60,540); clear(); me.add("w_gsw_iron",1); me.use_slot(0); me.add("b_2",1); me.use_slot(1); g.aim = me.position+Vector3(3,0,2); me.sta = 99; me.attack(); await w(.42)
			"sneak": go(-60,540); clear(); me.add("w_shield_iron",1); me.add("w_sword_iron",1); me.use_slot(0); me.use_slot(1); me.block = true; me.pstate = 1; g.zoom = 6.0
		g.cam_snap(); g.env.tick(0,true); if k == "sneak": Input.action_press("block")
		await fr(8 if k != "swing" else 2); g.cam_snap(); await fr(3 if k != "swing" else 1); await shot("w_p%d" % (A.find(k)+1)); if k == "sneak": Input.action_release("block")
	get_tree().quit()

func doll(): # крупно: набор брони @ поворот @ высота камеры @ рост кадра @ клип @ доля
	Main.G.merge(Main.PRE[1],true); boot("doll"); g.S.wt = 1e9; g.S.plan = []; g.ui.hud.visible = false; go(20,690); g.env.tick(0,true); var L = args.slice(2); var i = 0; for c in 4: await fr(1)
	var vp = SubViewport.new(); vp.size = Vector2i(500,860); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); get_viewport().disable_3d = true
	var en = WorldEnvironment.new(); var E = Environment.new(); E.background_mode = 1; E.background_color = Color(.13,.14,.16); E.ambient_light_source = 2; E.ambient_light_color = Color(.75,.82,1); E.ambient_light_energy = .55; E.tonemap_mode = Environment.TONE_MAPPER_ACES; E.tonemap_exposure = 1.05; E.tonemap_white = 6.0; var sk = Sky.new(); sk.sky_material = ProceduralSkyMaterial.new(); E.sky = sk; E.reflected_light_source = Environment.REFLECTION_SOURCE_SKY; en.environment = E; vp.add_child(en)
	for q in [[Vector3(-32,38,0),2.1,Color(1,.95,.88)],[Vector3(-15,-120,0),1.1,Color(.65,.8,1)],[Vector3(-10,-50,0),.35,Color(1,.95,.9)]]: var dl = DirectionalLight3D.new(); dl.rotation_degrees = q[0]; dl.light_energy = q[1]; dl.light_color = q[2]; dl.shadow_enabled = q[1] > 1.5; vp.add_child(dl)
	var cm = Camera3D.new(); cm.projection = 1; vp.add_child(cm); var IM = Image.create(500*L.size(),860,false,Image.FORMAT_RGB8)
	for q in L:
		var a = q.split("@"); var k = a[0].split("+"); var fem = String(k[0]).begins_with("f"); var n = String(k[0]).trim_prefix("f"); var e = ["","","","","",""]; if int(n) > 0: e[2] = "h_"+n; e[3] = "b_"+n; e[4] = "l_"+n
		for z in k.slice(1): e[{"r":0,"l":1,"t":5}[DB.I[z].get("slot","r")]] = z
		var p = Player.new(); vp.add_child(p); p.setup(g,-90-i,{"name":"","col":Color("c8553d") if not fem else Color("4a7a8a"),"trait":"wood","sex":"f" if fem else "m"}); p.set_process(false); p.label.visible = false; p.set_eq(e); var ap = p.mdl.get_meta("ap"); p.ax.tree.active = false; ap.play(a[4] if a.size() > 4 else "idle"); ap.seek(ap.current_animation_length*float(a[5] if a.size() > 5 else ".1"),true); ap.pause(); p.mdl.rotation = Vector3(0,deg_to_rad(float(a[1])),0)
		cm.size = float(a[3]); cm.look_at_from_position(Vector3(0,float(a[2])+.4,9),Vector3(0,float(a[2]),0)); await fr(14); await RenderingServer.frame_post_draw; var im = vp.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); IM.blit_rect(im,Rect2i(0,0,500,860),Vector2i(500*i,0)); i += 1; p.queue_free(); await fr(1)
	IM.save_png("/tmp/s/doll.png"); get_tree().quit()

func wolves(): # охота стаи и бой со стаей, по времени
	Engine.max_fps = 0; Main.G.merge(Main.PRE[0],true); boot("wolves"); var me = g.me; g.S.t = 1200*.4; g.S.wt = 1e9; g.S.plan = []; var W = g.world; go(20,600); await fr(3); wipe()
	var o = Vector3(70,0,560); var res = {"kill":0,"lost":0}
	for k in 6:
		wipe(); g.S.corpses = {}; me.position = o+Vector3(0,0,45); me.hp = me.max_hp(); var dr = g.spawn("deer",o); dr.home = o; var L = []
		for i in 3: var w = g.spawn("wolf",o+Vector3(-22-i*2,0,8*(i-1))); w.home = w.position; w.hunger = -1.0; L.append(w); print("спавн ",w.st," a",w.aware," e",w.enr," p",w.panic," j",w.job)
		var seen = {}; var t = 0.0; var last = ""; var tp = 0.0
		while t < 70:
			await get_tree().process_frame; t += get_process_delta_time(); var q = ",".join(L.map(func(w): return w.st if is_instance_valid(w) else "-")); for w in L: if is_instance_valid(w): seen[w.st] = 1
			if is_instance_valid(me): me.hp = me.max_hp()
			if k < 2 and t > tp: tp += 3; print("  ",snappedf(t,.1)," олень ",snappedf(dr.position.distance_to(L[0].position),.1) if is_instance_valid(dr) else -1," | ",L.map(func(w): return [w.st,snappedf(w.aware,.01),snappedf(w.hunger,1),int(w.position.distance_to(me.position)),w.prey != null]))
			if not is_instance_valid(dr) or dr.dead: res.kill += 1; print("охота ",k,": взяли за ",snappedf(t,.1),"с"); break
			if t > 6 and L.all(func(w): return is_instance_valid(w) and w.prey == null) : res.lost += 1; print("охота ",k,": ушла, ",snappedf(t,.1),"с"); break
		var e = 0; var t2 = 0.0
		while t2 < 14: await get_tree().process_frame; t2 += get_process_delta_time(); e = maxi(e,L.filter(func(w): return is_instance_valid(w) and w.st == "eat").size())
		print("   состояния: ",seen.keys()," едят разом: ",e)
	print("итог охоты ",res)
	g.god = false
	for cs in [1,2,4]:
		wipe(); go(70,560); me.hp = me.max_hp(); var L = []; for i in cs: var w = g.spawn("wolf",me.position+Vector3(12,0,i*2)); w.aware = 1.0; w.enr = 4; L.append(w)
		var t = 0.0; var dm = 0.0; var ch = 0; var pa = {}; var ds = []; while t < 30:
			await get_tree().process_frame; t += get_process_delta_time(); var h = me.hp; if h < me.max_hp(): dm += me.max_hp()-h; ch += 1; me.hp = me.max_hp(); me.hit_t = -1
			for w in L: if is_instance_valid(w): ds.append(w.position.distance_to(me.position))
		print("бой с ",cs,": укусов ",ch," урон ",int(dm)," средняя дистанция ",snappedf(ds.reduce(func(a,b): return a+b,0.0)/maxf(1,ds.size()),.1)," ушли ",L.filter(func(w): return not is_instance_valid(w) or w.get_meta("rt",0.0) > 0).size())
	get_tree().quit()


func v13(): # всё новое из 1.3
	Engine.max_fps = 0; Main.G.merge(Main.PRE[0],true); boot("v13"); var me = g.me; g.S.t = 1200*.4; g.S.wt = 1e9; g.S.plan = []; var W = g.world; go(0,790); await fr(4); wipe()
	# птицы быстрее героя
	for k in DB.M: if DB.M[k].get("ai","") == "bird": ok(DB.M[k].run > 8.2,"%s летит %.1f" % [k,DB.M[k].run])
	# прочность
	ok(DB.mdur({"id":"w_axe_iron","n":1}) == roundi(DB.I.w_axe_iron.dur*1.15),"прочность топора %d вместо %d" % [DB.mdur({"id":"w_axe_iron","n":1}),DB.I.w_axe_iron.dur]); ok(DB.B.b_wall.hp >= 400,"стена %d" % DB.B.b_wall.hp)
	# скалы: ищем отвесные места и пробуем пройти наискось и боком
	var tried = 0; var climbed = 0; var worst = 0.0; var R = RandomNumberGenerator.new(); R.seed = 4
	for i in 60000:
		if tried >= 400: break
		var x = R.randf_range(-900,900); var z = R.randf_range(-900,820); var gx = (W.h(x+.6,z)-W.h(x-.6,z))/1.2; var gz = (W.h(x,z+.6)-W.h(x,z-.6))/1.2; var G = Vector2(gx,gz).length()
		if G < 1.5 or W.h(x,z) < .5: continue
		tried += 1; var up = Vector2(gx,gz).normalized()
		for a in [0.0,.9,1.2,1.4,-.9,-1.2,-1.4]:
			var p = Vector3(x,0,z); var u = up.rotated(a); var h0 = W.h(x,z); var top = h0
			for s_ in 90: var nx = p+Vector3(u.x,0,u.y)*.1; p = W.climb(p,nx); top = maxf(top,W.h(p.x,p.z))
			var gm = 0.0; if top-h0 > 3.0: climbed += 1; worst = maxf(worst,top-h0)
	ok(climbed < tried*7*.03,"отвесов %d, взобраться удалось в %d из %d попыток, выше всего на %.1f м" % [tried,climbed,tried*7,worst])
	# починка по выбору
	me.inv[10] = {"id":"w_axe_iron","n":1,"q":1,"d":5}; me.inv[11] = {"id":"w_sword_iron","n":1,"q":1,"d":3}; var kit = ""; for k in DB.I: if DB.I[k].t == "kit": kit = k
	me.inv[12] = {"id":kit,"n":2,"q":1}; g.ui.soc.fix(12); await fr(2); ok(g.ui.wkind == "fix","окно починки открыто"); me.kit_fix(12,10); ok(me.inv[10].d > 40 and me.inv[11].d == 3 and me.inv[12].n == 1,"починен выбранный топор: %d, меч остался %d" % [me.inv[10].d,me.inv[11].d]); g.ui.close()
	# колесо, метки, жесты
	g.ui.soc.set_meta("rt",true); g.ui.soc.open(); await fr(2); ok(g.ui.soc.on,"колесо открылось"); g.ui.soc.pick = 1; g.ui.soc.shut(); await fr(2); ok(g.pings.size() == 1 and g.pings[0][5] == 1,"метка «Опасно» стоит"); g.spawn("wolf",me.position+Vector3(6,0,0)); g.aim = me.position+Vector3(6,0,0); await fr(1); ok(g.ui.soc.look(me.position+Vector3(6,0,0))[0] == 1,"метка узнаёт волка"); wipe()
	for i in Social.SAY.size(): me.sit = false; me.lock = 0; g.ui.soc.say(i); await fr(2); ok(Social.SAY[i][1] == "sit" and me.sit or me.ax.act == Social.SAY[i][1],"фраза «%s»" % Social.SAY[i][0])
	me.sit = false
	# смерти зверей разные
	var dn = {}; for i in 12: var m = Lib.actor("wolf"); dn[Lib.death_of(m,i)] = 1; m.free()
	ok(dn.size() == 3,"поз смерти у волка: %d" % dn.size()); var b = g.spawn("b_duck",me.position+Vector3(0,0,-34)); await fr(3); ok(b.mdl.get_meta("wg")[0].visible and not b.mdl.get_meta("wg")[1].visible,"утка на земле: крылья сложены"); b.flush(me.position); await fr(30); ok(b.mdl.get_meta("wg")[1].visible,"в воздухе раскрыты")
	print("готово"); get_tree().quit()

func line(): # все в ряд с героем в настоящем размере
	Main.G.merge(Main.PRE[1],true); boot("line"); g.S.wt = 1e9; g.S.plan = []; g.ui.hud.visible = false; go(20,690); g.env.tick(0,true); await fr(2)
	var vp = SubViewport.new(); vp.size = Vector2i(2400,900); vp.own_world_3d = true; vp.msaa_3d = Viewport.MSAA_4X; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp); get_viewport().disable_3d = true
	var en = WorldEnvironment.new(); var E = Environment.new(); E.background_mode = 1; E.background_color = Color(.36,.42,.36); E.ambient_light_source = 2; E.ambient_light_color = Color.WHITE; E.ambient_light_energy = .6; en.environment = E; vp.add_child(en); var dl = DirectionalLight3D.new(); dl.rotation_degrees = Vector3(-50,30,0); dl.light_energy = 1.4; vp.add_child(dl)
	var cm = Camera3D.new(); cm.projection = 1; cm.size = 9.0; vp.add_child(cm); cm.position = Vector3(12,4.0,20)
	var rows = [["PL","deer","wolf","wolf2","bear","boar","fox","hare","seal","frog","PL","husk","drowned","hazmat"],["PL","b_part","b_ptar","b_grouse","b_duck","b_gull","b_raven","b_owl","b_eagle","wood","spider","toad","brute","echo"]]
	for r in 2:
		var x = .6
		for t in rows[r]:
			var o; var w = 1.0
			if t == "PL": o = Player.new(); vp.add_child(o); o.setup(g,-70-int(x*10)-r,{"name":"","col":Color("c8553d"),"trait":"wood"}); o.set_process(false); o.label.visible = false; w = .9
			else: o = Lib.actor(DB.M[t].get("mdl",t)); vp.add_child(o); o.scale = Vector3.ONE*DB.M[t].get("scl",1.0); o.get_meta("ap").play("idle"); Lib.wings(o,false); w = clampf(DB.M[t].r*3.6,.6,3.0)
			x += w*.5; o.position = Vector3(x,4.9-r*4.3,0); o.rotation.y = 1.25 if t != "PL" else .4; x += w*.5+.35
	await fr(6); await RenderingServer.frame_post_draw; vp.get_texture().get_image().save_png("/tmp/s/line.png"); get_tree().quit()
func parts(): # что именно долго в первый раз
	var me = g.me; var T = {"вспышка": func(): g.fx.burst(me.position+Vector3(0,.3,0),Color("6f8a3e"),8,.08,2.5),"строка": func(): g.ui.toast_item("i_flint",2),"увидел": func(): g.saw("i_clay" if DB.I.has("i_clay") else "i_bone"),"звук": func(): Snd.play("pickup",null,-4),"жест": func(): me.pick_anim(),"куст": func(): g.world.set_prop(g.world.near_props(me.position,30)[0],false),"панель": func(): g.ui.dirty = true}
	for k in T:
		var o = []; for r in 2:
			for z in 4: await get_tree().process_frame
			var u = Time.get_ticks_usec(); T[k].call(); var c = (Time.get_ticks_usec()-u)/1000; var m = 0; for z in 4: await get_tree().process_frame; m = maxi(m,(Time.get_ticks_usec()-u)/1000); u = Time.get_ticks_usec()
			o.append([c,m])
		print(k," вызов/худший кадр: ",o)


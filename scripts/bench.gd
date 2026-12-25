class_name Bench extends Node
# Замер на настоящей видеокарте: выключает части картинки по одной и пишет, сколько миллисекунд стоит каждая
var game; var ui; var out := []
func _init(g, u) -> void: game = g; ui = u
func ms() -> float: # среднее время видеокарты за кадр
	var vp := get_viewport().get_viewport_rid(); var s := 0.0; var n := 0
	for i in 12: await get_tree().process_frame
	for i in 70: await get_tree().process_frame; var x := RenderingServer.viewport_get_measured_render_time_gpu(vp); if x > 0: s += x; n += 1
	return s/maxi(1,n)
func run() -> void:
	var v := get_viewport(); RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(),true); var W = game.world; var E: Environment = game.env.E; var sun: DirectionalLight3D = game.env.sun; var vs := DisplayServer.window_get_vsync_mode(); DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED); var cap := Engine.max_fps; Engine.max_fps = 0
	var S := v.get_visible_rect().size; var t0 := Time.get_ticks_usec(); var f0 := Engine.get_frames_drawn(); var all := await ms(); var fps := (Engine.get_frames_drawn()-f0)*1e6/(Time.get_ticks_usec()-t0)
	out = ["Тишь %s · %s · окно %s · набор %s" % [DB.VER,RenderingServer.get_video_adapter_name(),DisplayServer.window_get_size(),["Низкая","Средняя","Высокая","Ультра","свой"][Main.gq] if Main.gq >= 0 else "свой"],"погода %s, дождь %.1f, час %d" % [game.weather,game.env.rain,int(fposmod(game.S.t/1200.0,1.0)*24)],"всё вместе: %.1f мс, %d кадров/с" % [all,fps]]
	var sh: Array = W.get_children().filter(func(c): return c is Node3D and c != W.terr and c != W.water and c != W.turf)
	var T := [["трава и мелочь",func(on): W.turf.visible = on],["деревья, камни, руины",func(on): for c in sh: c.visible = on],["земля",func(on): W.terr.visible = on],["вода",func(on): W.water.visible = on],["тени солнца",func(on): sun.shadow_enabled = on and Main.G.shadow > 0],["объёмный туман",func(on): E.volumetric_fog_enabled = on and Main.G.fog > 0],["затенение щелей",func(on): E.ssao_enabled = on and Main.G.ao > 0],["свечение",func(on): E.glow_enabled = on and Main.G.glow > 0],["отражения",func(on): E.ssr_enabled = on and Main.G.refl > 0],["сглаживание",func(on): v.msaa_3d = [0,1,2][Main.G.aa] if on else 0],["частицы",func(on): for q in game.env.P: game.env.P[q].visible = on],["герой",func(on): game.me.visible = on]]
	for q in T: q[1].call(false); var x := await ms(); q[1].call(true); out.append("%s: %.2f мс" % [q[0],all-x])
	out.append("вызовов %d, треугольников %d тыс" % [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)/1000]); out.append("процессор: %.1f мс" % (Performance.get_monitor(Performance.TIME_PROCESS)*1000))
	RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(),false); DisplayServer.window_set_vsync_mode(vs); Engine.max_fps = cap
	var tx := "\n".join(out); DisplayServer.clipboard_set(tx); var w: VBoxContainer = ui._win("dev","Замер кадров",Vector2(620,400)); w.add_child(Th.lab(tx,17,Th.TXT)); w.add_child(Th.lab("Скопировано: просто вставь (Ctrl+V) это Claude.",16,Th.GOLD)); queue_free()

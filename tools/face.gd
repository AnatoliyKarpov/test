extends SceneTree
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var A = OS.get_cmdline_user_args(); var L = load("res://scripts/lib.gd"); L.textures(); var root = Node3D.new(); get_root().add_child(root); var env = WorldEnvironment.new(); var e = Environment.new(); e.background_mode = Environment.BG_COLOR; e.background_color = Color(.3,.33,.36); e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color = Color(.8,.85,.95); e.ambient_light_energy = .7; env.environment = e; root.add_child(env)
	var s = DirectionalLight3D.new(); s.rotation_degrees = Vector3(-35,30,0); s.light_energy = 1.3; root.add_child(s); var I := []
	for sx in ["m","f"]:
		var pl = load("res://scripts/player.gd").new(); root.add_child(pl); pl.setup(null,-1,{"name":"","col":Color("c8553d"),"trait":"wood","sex":sx}); pl.set_process(false); pl.label.visible = false; pl.position.x = -.22 if sx == "m" else .22
		if sx == "f": pl.scale = Vector3.ONE
		I.append(pl)
	var cam = Camera3D.new(); cam.fov = 14; root.add_child(cam); cam.position = Vector3(0,1.66,2.6); cam.look_at(Vector3(0,1.60,0)); get_root().size = Vector2i(500,280); RenderingServer.render_loop_enabled = false; var k := 0
	for t in 150:
		for pl in I: pl.ax.go("idle"); pl.ax.tick(1/30.0,0)
		await process_frame
		if t > 8: RenderingServer.render_loop_enabled = true; await RenderingServer.frame_post_draw; get_root().get_texture().get_image().save_png("/tmp/ey/f%03d.png" % k); k += 1; RenderingServer.render_loop_enabled = false
	quit()

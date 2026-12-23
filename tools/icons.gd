extends SceneTree
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var root=Node3D.new(); get_root().add_child(root)
	var we=WorldEnvironment.new(); var e=Environment.new(); e.background_mode=Environment.BG_CLEAR_COLOR; e.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR; e.ambient_light_color=Color(.7,.76,.9); e.ambient_light_energy=.75; e.tonemap_mode=Environment.TONE_MAPPER_FILMIC; we.environment=e; root.add_child(we)
	for q in [[Vector3(-45,40,0),1.7,Color(1,.94,.84)],[Vector3(-20,-140,0),.7,Color(.6,.75,1)]]:
		var s=DirectionalLight3D.new(); s.rotation_degrees=q[0]; s.light_energy=q[1]; s.light_color=q[2]; root.add_child(s)
	get_root().transparent_bg=true; get_root().size=Vector2i(128,128); get_root().msaa_3d=Viewport.MSAA_8X
	var cam=Camera3D.new(); cam.projection=Camera3D.PROJECTION_ORTHOGONAL; root.add_child(cam); cam.current=true
	var vm=ShaderMaterial.new(); vm.shader=load("res://shaders/vc.gdshader"); var gm=StandardMaterial3D.new(); gm.vertex_color_use_as_albedo=true; gm.shading_mode=0
	var n=0
	for f in DirAccess.get_files_at("res://models"):
		if not f.ends_with(".glb"): continue
		var m=f.get_basename()
		if not (m.begins_with("i_") or m.begins_with("w_") or m.begins_with("a_") or m.begins_with("t_") or m.begins_with("b_")): continue
		var d=GLTFDocument.new(); var st=GLTFState.new(); d.append_from_file(ProjectSettings.globalize_path("res://models/"+f),st); var nd=d.generate_scene(st); root.add_child(nd)
		var bb=AABB(); var first=true
		for mi in nd.find_children("*","MeshInstance3D",true,false):
			for i in mi.mesh.get_surface_count(): mi.set_surface_override_material(i, gm if String(mi.mesh.surface_get_material(i).resource_name)=="glow" else vm)
			bb=mi.mesh.get_aabb() if first else bb.merge(mi.mesh.get_aabb()); first=false
		var w=m.begins_with("w_")
		var dir=Vector3(.55,.62,1) if not w else Vector3(-1,.12,.25)
		if m.begins_with("w_shield"): dir=Vector3(.3,.2,1)
		var c=bb.get_center(); cam.look_at_from_position(c+dir.normalized()*20,c,Vector3.UP if not w or m.begins_with("w_shield") or m.begins_with("w_arrow") else Vector3(0,1,.9).normalized())
		var mx=0.0
		for i in 8:
			var p=cam.global_transform.affine_inverse()*bb.get_endpoint(i); mx=max(mx,abs(p.x),abs(p.y))
		cam.size=mx*(1.9 if w else 2.0)
		await process_frame; await process_frame; await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png("res://icons/"+m+".png"); nd.queue_free(); await process_frame; n+=1
	print("icons ",n); quit()

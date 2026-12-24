extends SceneTree
# стопы героев: высота подошвы над землёй, просвет между стопами, скольжение. -- клипы
func _initialize(): go.call_deferred()
func go():
	await process_frame
	var L = load("res://scripts/lib.gd"); var AN: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://data/anims.json")); var want := OS.get_cmdline_user_args()
	for sx in ["hero_m","hero_f"]:
		var o = L.actor(sx); get_root().add_child(o); var sk: Skeleton3D = o.find_children("*","Skeleton3D",true,false)[0]; var ap: AnimationPlayer = o.get_meta("ap"); var V := {"L":[],"R":[]}; var names := {}
		for mi in o.find_children("*","MeshInstance3D",true,false):
			if mi.skin == null: continue
			names[String(mi.name)] = 1
			if not String(mi.name) in ["feet","boots0","l0","legs0","body"] and not String(mi.name).contains("foot") and not String(mi.name).contains("boot"): continue
			for s in mi.mesh.get_surface_count():
				var A: Array = mi.mesh.surface_get_arrays(s); var vs: PackedVector3Array = A[Mesh.ARRAY_VERTEX]; var bs = A[Mesh.ARRAY_BONES]; var ws = A[Mesh.ARRAY_WEIGHTS]; var n: int = bs.size()/vs.size()
				for i in vs.size():
					if vs[i].y > .06: continue
					var q := []
					for k in n: if ws[i*n+k] > .02: var b := mi.skin.get_bind_bone(bs[i*n+k]) as int; if b < 0: b = sk.find_bone(mi.skin.get_bind_name(bs[i*n+k]))
					for k in n:
						if ws[i*n+k] > .02:
							var b: int = mi.skin.get_bind_bone(bs[i*n+k]); if b < 0: b = sk.find_bone(mi.skin.get_bind_name(bs[i*n+k]))
							q.append([b,ws[i*n+k],mi.skin.get_bind_pose(bs[i*n+k])*vs[i]])
					V["L" if vs[i].x > 0 else "R"].append([q,vs[i]])
		if want.is_empty(): print(sx," ",names.keys()," вершин ",V.L.size()," ",V.R.size())
		for c in ap.get_animation_list():
			if want.size() and not c in want or want.is_empty() and not c in AN.hero_loop and not c in ["roll","hurt","sw1","sw2","sw3","gs1","sp1","du1","mine","build","gather","eat","throw","bow","em_wave","em_bow","em_cheer"]: continue
			var a: Animation = ap.get_animation(c); ap.play(c); var N := 24; var lo := {"L":[],"R":[]}; var cx := {"L":[],"R":[]}; var cz := {"L":[],"R":[]}; var ya := {"L":[],"R":[]}
			for f in N:
				ap.seek(a.length*f/N,true); sk.force_update_all_bone_transforms() if sk.has_method("force_update_all_bone_transforms") else null
				for s in "LR":
					var m := 9.0; var ct := Vector3.ZERO; var toe := Vector3.ZERO; var heel := Vector3.ZERO; var tz := -9.0; var hz := 9.0
					for e in V[s]:
						var p := Vector3.ZERO
						for q in e[0]: p += (sk.get_bone_global_pose(q[0])*q[2])*q[1]
						m = minf(m,p.y); ct += p
						if e[1].z > tz: tz = e[1].z; toe = p
						if e[1].z < hz: hz = e[1].z; heel = p
					ct /= V[s].size(); lo[s].append(m); cx[s].append(ct.x); cz[s].append(ct.z); ya[s].append(rad_to_deg(atan2(toe.x-heel.x,toe.z-heel.z)))
			var fl := []; var gap := []; var sl := []; var sp: float = AN[sx].get(c,0.0)
			for f in N:
				fl.append(minf(lo.L[f],lo.R[f])); gap.append(cx.L[f]-cx.R[f])
				for s in "LR":
					var g: int = (f+1)%N
					if sp > 0 and lo[s][f] < .025 and lo[s][g] < .025: sl.append((cz[s][g]-cz[s][f])/(a.length/N)+sp*(1 if c != "walk_b" else -1))
			var ym := func(A): return "%.0f..%.0f" % [A.min(),A.max()]
			var sa := 0.0; for x in sl: sa += absf(x)
			print("%s %-9s земля %.3f..%.3f  L min %.3f R min %.3f  просвет %.2f..%.2f  носок L %s R %s  скольжение %.2f из %.2f" % [sx,c,fl.min(),fl.max(),lo.L.min(),lo.R.min(),gap.min(),gap.max(),ym.call(ya.L),ym.call(ya.R),sa/maxf(1,sl.size()),sp])
		o.free()
	quit()

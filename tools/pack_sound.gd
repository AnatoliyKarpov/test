extends SceneTree
# godot --headless --path . -s tools/pack_sound.gd -- /куда/sound.pck
func _initialize():
	var p := PCKPacker.new(); p.pck_start(OS.get_cmdline_user_args()[0]); var n := 0
	var H := "heroes" in OS.get_cmdline_user_args()[0]
	for d in (["music","sfx","vo"] if not H else []):
		for f in DirAccess.get_files_at("res://audio/"+d):
			if not f.ends_with(".ogg.import"): continue
			var c := ConfigFile.new(); c.load("res://audio/%s/%s" % [d,f]); var t: String = c.get_value("remap","path"); p.add_file("res://audio/%s/%s" % [d,f],"res://audio/%s/%s" % [d,f]); p.add_file(t,t); n += 1
	for m in ["hero_m","hero_f"] if H else ["b_duck","b_eagle","b_grouse","b_gull","b_owl","b_part","b_ptar","b_raven","bear","boar","fox","hare","wolf","boss2","boss5","boss6","brute","brute2","q_house","q_house_roof","q_burnt","q_tower","q_mill","q_chapel","q_barn","q_aqua","q_stilt","q_lab","q_lab_roof","q_dome","q_tomb","boss1","boss3","b_deck","b_stairs","b_porch","b_stonewin","b_stonearch","b_wattle","b_whitewall","b_fence","b_hedge","b_arbor","b_gate2","b_gate2door","b_roof3","b_wardrobe","b_dresser","b_bookcase","b_bed2","b_cradle","b_longtable","b_stool","b_desk","b_candles","b_chandelier","b_fireplace","b_tapestry","b_trophy","b_bearrug","b_rug3","b_vase","b_basket","b_tub","b_wallshelf","b_path","b_flowerbed","b_statue","b_fountain","b_swing","b_sign","b_scarecrow","b_haystack","b_beehive","b_lampost","b_hutch","b_coop","b_sty","log_fallen_v2","log_fallen_v3","log_fallen_v4","log_fallen_v5","mushroom_blue_v2","mushroom_v2","ore_copper_v2","ore_copper_v3","ore_copper_v4","ore_crystal_v2","ore_crystal_v3","ore_crystal_v4","ore_iron_v2","ore_iron_v3","ore_iron_v4","ore_star_v2","ore_star_v3","ore_star_v4","ore_tin_v2","ore_tin_v3","ore_tin_v4","rock1_v2","rock1_v3","rock2_v2","stump_v2","stump_v3","tree_birch_v2","tree_dead_v2","tree_fir_v2","tree_oak_v2","tree_pine_v2","tree_snow_v2","tree_spruce_v2","boat","boat4","m_elk","m_tree","deer","spider","drowned","husk","tree_oak","bx_thorn","bx_pod","bx_link","bx_snow","bx_bell","bx_root","bx_ice","bx_hook","bx_feath","bx_sap","bx_tent","bx_chafer","tree_spruce","tree_larch","tree_burn2","tree_birch","tree_dead","tree_spruce2","tree_snow","tree_aspen","tree_burn","tree_maple","tree_pine","tree_snow2","tree_willow","tree_fir","tree_birch2"]:
		var f: String = "models/%s.glb.import" % m; var c := ConfigFile.new(); c.load("res://"+f); var t: String = c.get_value("remap","path"); p.add_file("res://"+f,"res://"+f); p.add_file(t,t) # тяжёлые модели едут здесь же: архив игры должен влезть на GitHub
	for m in ([] if H else ["models/m_elk_a.webp", "models/m_elk_n.webp", "models/m_elk_r.webp", "models/boss3_a.webp", "models/boss3_n.webp", "models/boss3_r.webp", "models/boss5_a.webp", "models/boss5_n.webp", "models/boss5_r.webp", "models/fox_a.webp", "models/fox_n.webp", "models/fox_r.webp"]): # картинки крупных зверей
		var f: String = m+".import"; var c := ConfigFile.new(); c.load("res://"+f)
		for key in c.get_section_keys("remap"): if key.begins_with("path"): var t: String = c.get_value("remap",key); p.add_file(t,t)
		p.add_file("res://"+f,"res://"+f)
	if H:
		var X := ["hero_hair.webp"]; for sx in ["m","f"]: for q in "anre": X.append("hero_%s_%s.webp" % [sx,q])
		for c in "hbl": for k in range(1,6): X.append("%s_%d.glb" % [c,k])
		for m in X:
			var f: String = "models/%s.import" % m; var c := ConfigFile.new(); c.load("res://"+f)
			for key in c.get_section_keys("remap"): if key.begins_with("path"): var t: String = c.get_value("remap",key); p.add_file(t,t)
			p.add_file("res://"+f,"res://"+f)
	p.flush(); print("звуков ",n); quit()

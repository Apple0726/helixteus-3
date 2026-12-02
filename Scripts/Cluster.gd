extends Node2D

@onready var game = get_node("/root/Game")

var dimensions:float
var dimensions_temp:float

const DIST_MULT = 200.0
var obj_btns:Array = []
var overlays:Array = []
var rsrcs:Array = []
var curr_bldg_overlay:int = 0
var c_i:Dictionary
var bldgs:Dictionary = {}
var MSs:Dictionary = {}

var load_bldg_info_thread:Thread

func _ready():
	rsrcs.resize(len(game.galaxy_data))
	load_bldg_info_thread = Thread.new()
	load_bldg_info_thread.start(load_bldg_info)
	var conquered = true
	var await_counter:int = 0
	c_i = game.u_i.cluster_data[game.c_c]
	for g_i in game.galaxy_data:
		if g_i.is_empty():
			continue
		conquered = conquered and g_i.has("conquered")
		var galaxy_btn = TextureButton.new()
		galaxy_btn.texture_normal = load("res://Graphics/Galaxies/%s.png" % g_i.type)
		galaxy_btn.pivot_offset_ratio = Vector2.ONE * 0.5
		add_child(galaxy_btn)
		obj_btns.append(galaxy_btn)
		galaxy_btn.mouse_entered.connect(on_galaxy_over.bind(g_i.l_id))
		galaxy_btn.mouse_exited.connect(on_galaxy_out)
		galaxy_btn.pressed.connect(on_galaxy_click.bind(g_i.id, g_i.l_id, galaxy_btn))
		var radius = pow(g_i["system_num"] / game.GALAXY_SCALE_DIV, 0.5)
		galaxy_btn.scale = Vector2.ONE * radius * 256.0 / galaxy_btn.texture_normal.get_width()
		galaxy_btn.rotation = g_i.rotation
		galaxy_btn.modulate = g_i.get("modulate", Color.WHITE)
		galaxy_btn.material = ShaderMaterial.new()
		galaxy_btn.material.shader = preload("res://Shaders/HueShift.gdshader")
		galaxy_btn.material.set_shader_parameter("shift_amount", g_i.seed % (90 if g_i.type == 6 else 360))
		galaxy_btn.self_modulate.a = 0.0
		var tween = create_tween()
		tween.tween_property(galaxy_btn, "self_modulate:a", 1.0, 0.15)
		galaxy_btn.position = g_i["pos"] - galaxy_btn.texture_normal.get_size() / 2.0
		dimensions_temp = max(dimensions_temp, g_i.pos.length() * 2.0)
		Helper.add_overlay(galaxy_btn, self, "galaxy", g_i, overlays)
		if g_i.has("GS"):
			add_GS_marker(g_i, galaxy_btn)
		await_counter += 1
		if await_counter % int(12000.0 / Engine.get_frames_per_second()) == 0:
			await get_tree().process_frame
	game.add_space_HUD()
	if is_instance_valid(game.overlay):
		game.overlay.refresh_options(game.overlay_data[game.c_v].overlay)
	if conquered:
		if game.u_i.cluster_data_persistent[game.c_c] == null:
			game.u_i.cluster_data_persistent[game.c_c] = {}
		game.u_i.cluster_data_persistent[game.c_c]["conquered"] = true
	dimensions = dimensions_temp

func add_GS_marker(g_i:Dictionary, galaxy_btn):
	var GS_marker:Sprite2D = Sprite2D.new()
	GS_marker.scale *= 2.0
	GS_marker.texture = preload("res://Graphics/Effects/spotlight_8.png")
	GS_marker.position = galaxy_btn.texture_normal.get_size() / 2.0
	galaxy_btn.add_child(GS_marker)
	var rsrc
	var prod:float
	var rsrc_mult:float = 1.0
	var radius = pow(g_i["system_num"] / game.GALAXY_SCALE_DIV, 0.5)
	match g_i.GS:
		Building.MINERAL_EXTRACTOR:
			rsrc_mult = Helper.get_IR_mult(Building.MINERAL_EXTRACTOR) * game.u_i.time_speed
			rsrc = add_rsrc(g_i.pos, Color(0, 0.5, 0.9, 1), Data.rsrc_icons[Building.MINERAL_EXTRACTOR], g_i.l_id, radius * 10.0)
		Building.POWER_PLANT:
			rsrc_mult = Helper.get_IR_mult(Building.POWER_PLANT) * game.u_i.time_speed
			rsrc = add_rsrc(g_i.pos, Color(0, 0.8, 0, 1), Data.rsrc_icons[Building.POWER_PLANT], g_i.l_id, radius * 10.0)
		Building.RESEARCH_LAB:
			rsrc_mult = Helper.get_IR_mult(Building.RESEARCH_LAB) * game.u_i.time_speed
			rsrc = add_rsrc(g_i.pos, Color(0, 0.8, 0, 1), Data.rsrc_icons[Building.RESEARCH_LAB], g_i.l_id, radius * 10.0)
		_:
			rsrc = null
	if is_instance_valid(rsrc):
		rsrc.set_text("%s/%s" % [Helper.format_num(g_i.prod_num * rsrc_mult), tr("S_SECOND")])
	

func load_bldg_info():
	for g_i in game.galaxy_data:
		if g_i.is_empty() or g_i.has("destroyed") or g_i.has("GS") or not g_i.has("discovered"):
			continue
		var system_data:Array = game.open_obj("Galaxies", g_i.id)
		for s_i in system_data:
			if not s_i.has("discovered"):
				continue
			var planet_data:Array = game.open_obj("Systems", s_i.id)
			for p_i in planet_data:
				if p_i.is_empty() or p_i.has("destroyed"):
					continue
				if p_i.has("tile_num") and p_i.bldg.has("name"):
					if bldgs.has(g_i.l_id):
						bldgs[g_i.l_id][p_i.bldg.name] = bldgs[g_i.l_id].get(p_i.bldg.name, 0) + p_i.tile_num
					else:
						bldgs[g_i.l_id] = {p_i.bldg.name: p_i.tile_num}
				if p_i.has("MS"):
					if MSs.has(g_i.l_id):
						MSs[g_i.l_id][p_i.MS] = MSs[g_i.l_id].get(p_i.MS, 0) + 1
					else:
						MSs[g_i.l_id] = {p_i.MS: 1}
			if s_i.has("MS_count") and s_i.MS_count.has(g_i.l_id):
				for MS in s_i.MS_count[g_i.l_id]:
					if MSs.has(g_i.l_id):
						MSs[g_i.l_id][MS] = MSs[g_i.l_id].get(MS, 0) + 1
					else:
						MSs[g_i.l_id] = {MS: 1}

func add_rsrc(v:Vector2, mod:Color, icon, id:int, sc:float = 1):
	var rsrc:ResourceStored = preload("res://Scenes/ResourceStored.tscn").instantiate()
	add_child(rsrc)
	rsrc.set_current_bar_visibility(false)
	rsrc.set_icon_texture(icon)
	rsrc.scale *= 5.0
	rsrc.position = v + Vector2(0, 70 * 5.0)
	rsrc.set_panel_modulate(mod)
	rsrcs[id] = rsrc
	return rsrc

func on_galaxy_over (l_id:int):
	var g_i = game.galaxy_data[l_id]
	var tooltip:String = g_i.name if g_i.has("name") else ("%s %s" % [tr("GALAXY"), l_id])
	var icons = []
	if g_i.has("GS"):
		tooltip += "\n"
		if g_i.GS == Building.MINERAL_SILO:
			icons = [Data.minerals_icon]
			tooltip += Data.path_1[Building.MINERAL_SILO].desc % Helper.format_num(g_i.prod_num * Helper.get_IR_mult(Building.MINERAL_SILO))
		elif g_i.GS == Building.BATTERY:
			icons = [Data.energy_icon]
			tooltip += Data.path_1[Building.BATTERY].desc % Helper.format_num(g_i.prod_num * Helper.get_IR_mult(Building.BATTERY))
		elif g_i.GS == Building.MINERAL_EXTRACTOR:
			icons = [Data.minerals_icon]
			tooltip += Data.path_1[Building.MINERAL_EXTRACTOR].desc % Helper.format_num(g_i.prod_num * Helper.get_IR_mult(Building.MINERAL_EXTRACTOR) * game.u_i.time_speed)
		elif g_i.GS == Building.POWER_PLANT:
			icons = [Data.energy_icon]
			tooltip += Data.path_1[Building.POWER_PLANT].desc % Helper.format_num(g_i.prod_num * Helper.get_IR_mult(Building.POWER_PLANT) * game.u_i.time_speed)
		elif g_i.GS == Building.RESEARCH_LAB:
			icons = [Data.SP_icon]
			tooltip += Data.path_1[Building.RESEARCH_LAB].desc % Helper.format_num(g_i.prod_num * Helper.get_IR_mult(Building.RESEARCH_LAB) * game.u_i.time_speed)
	else:
		tooltip += "\n%s: %s\n%s: %s\n%s: %s nT\n%s: %s" % [tr("SYSTEMS"), g_i.system_num, tr("DIFFICULTY"), g_i.diff, tr("B_STRENGTH"), Helper.clever_round(g_i.B_strength * 1e9), tr("DARK_MATTER"), g_i.dark_matter]
	game.show_tooltip(tooltip, {"imgs": icons})
	var sc:float = pow(g_i["system_num"] / game.GALAXY_SCALE_DIV, 0.5)
	if not is_instance_valid(game.space_HUD):
		return
	var bldg_info_node = game.space_HUD.get_node("HBoxContainer/BldgInfo")
	var MS_info_node = game.space_HUD.get_node("HBoxContainer/MSInfo")
	if bldgs.has(l_id):
		for bldg in bldgs[l_id]:
			var bldg_count = preload("res://Scenes/EntityCount.tscn").instantiate()
			bldg_info_node.add_child(bldg_count)
			bldg_count.get_node("Texture2D").texture = game.bldg_textures[bldg]
			bldg_count.get_node("Label").text = "x %s" % Helper.format_num(bldgs[l_id][bldg])
	if MSs.has(l_id):
		for MS in MSs[l_id]:
			var MS_count = preload("res://Scenes/EntityCount.tscn").instantiate()
			MS_info_node.add_child(MS_count)
			MS_count.get_node("Texture2D").texture = load("res://Graphics/Megastructures/%s_0.png" % MS)
			MS_count.get_node("Label").text = "x %s" % Helper.format_num(MSs[l_id][MS])

func on_galaxy_out ():
	game.hide_tooltip()
	if is_instance_valid(game.space_HUD):
		game.space_HUD.clear_bldg_info()

func on_galaxy_click (id:int, l_id:int, galaxy_btn):
	var g_i:Dictionary = game.galaxy_data[l_id]
	var view = self.get_parent()
	if not view.dragged:
		if g_i.has("GS"):
			return
		if game.bottom_info_action == "convert_to_GS":
			if id == 0:
				game.popup(tr("GS_ERROR"), 1.5)
			elif not game.galaxy_data[l_id].has("conquered"):
				game.popup(tr("NO_GS"), 2.0)
			elif not game.galaxy_data[l_id].has("GS"):
				game.toggle_panel("gigastructures_panel", false)
				if game.get_node("UI").has_node("BottomInfo"):
					game.get_node("UI/BottomInfo").on_close_pressed()
				game.gigastructures_panel.g_i = game.galaxy_data[l_id]
				game.gigastructures_panel.galaxy_id_g = id
				game.gigastructures_panel.galaxy_btn = galaxy_btn
				game.gigastructures_panel.refresh()
		else:
			if not g_i.has("discovered") and g_i.system_num > 9000:
				game.show_YN_panel(game.op_galaxy.bind(l_id, id), tr("OP_GALAXY_DESC"))
			else:
				game.switch_view("galaxy", {"fn":"set_custom_coords", "fn_args":[["c_g", "c_g_g"], [l_id, id]]})
	view.dragged = false

func change_overlay(overlay_id:int, gradient:Gradient, object:Dictionary = {}):
	var _overlays = overlays
	if not object.is_empty():
		_overlays = [object]
	var c_vl = game.overlay_data.cluster.custom_values[overlay_id]
	match overlay_id:
		0:
			for overlay in _overlays:
				var offset = inverse_lerp(c_vl.left, c_vl.right, game.galaxy_data[overlay.id].system_num)
				Helper.set_overlay_visibility(gradient, overlay, offset)
		1:
			for overlay in _overlays:
				if game.galaxy_data[overlay.id].has("discovered"):
					overlay.obj.modulate = gradient.sample(0)
					overlay.obj.visible = true
				else:
					overlay.obj.modulate = gradient.sample(1)
					overlay.obj.visible = not game.overlay.hide_obj_btn.button_pressed
		2:
			for overlay in _overlays:
				if game.galaxy_data[overlay.id].has("explored"):
					overlay.obj.modulate = gradient.sample(0)
					overlay.obj.visible = true
				else:
					overlay.obj.modulate = gradient.sample(1)
					overlay.obj.visible = not game.overlay.hide_obj_btn.button_pressed
		3:
			for overlay in _overlays:
				if game.galaxy_data[overlay.id].has("conquered"):
					overlay.obj.modulate = gradient.sample(0)
					overlay.obj.visible = true
				else:
					overlay.obj.modulate = gradient.sample(1)
					overlay.obj.visible = not game.overlay.hide_obj_btn.button_pressed
		4:
			for overlay in _overlays:
				var offset = inverse_lerp(c_vl.left, c_vl.right, game.galaxy_data[overlay.id].diff)
				Helper.set_overlay_visibility(gradient, overlay, offset)
		5:
			for overlay in _overlays:
				var offset = inverse_lerp(c_vl.left, c_vl.right, game.galaxy_data[overlay.id].B_strength * 1.0e9)
				Helper.set_overlay_visibility(gradient, overlay, offset)
		6:
			for overlay in _overlays:
				var offset = inverse_lerp(c_vl.left, c_vl.right, game.galaxy_data[overlay.id].dark_matter)
				Helper.set_overlay_visibility(gradient, overlay, offset)
		7:
			for overlay in _overlays:
				if game.galaxy_data[overlay.id].has("GS"):
					overlay.obj.modulate = gradient.sample(0)
				else:
					overlay.obj.modulate = gradient.sample(1)
					overlay.obj.visible = not game.overlay.hide_obj_btn.button_pressed
		8:
			var matched_objs_display = []
			var matched_objs = []
			game.overlay.get_matched_objs(matched_objs_display, matched_objs)
			for overlay in _overlays:
				var found = false
				for obj in matched_objs:
					if bldgs.has(overlay.id) and bldgs[overlay.id].has(obj):
						found = true
						break
					if MSs.has(overlay.id) and MSs[overlay.id].has(obj):
						found = true
						break
				if found:
					overlay.obj.modulate = gradient.sample(0)
				else:
					overlay.obj.modulate = gradient.sample(1)
			game.overlay.update_filter_text(matched_objs_display)

func _input(event):
	if game.bottom_info_action == "convert_to_GS" and Input.is_action_just_pressed("right_click"):
		if game.get_node("UI").has_node("BottomInfo"):
			game.get_node("UI/BottomInfo").on_close_pressed()

var sorted_galaxies:Array
var galaxy_conquer_start_index:int = 0

func sort_galaxies(ascending:bool):
	sorted_galaxies = game.galaxy_data.duplicate(true)
	sorted_galaxies.sort_custom(diff_sort)
	if not ascending:
		sorted_galaxies.reverse()

func diff_sort(a:Dictionary, b:Dictionary):
	return a.diff < b.diff

func _process(delta: float) -> void:
	if not c_i.has("conquer_data"):
		set_process(false)
		return
	if sorted_galaxies.is_empty():
		galaxy_conquer_start_index = 0
		sort_galaxies(c_i.conquer_data.conquer_order)
	var curr_time = Time.get_unix_time_from_system()
	var fighters_rekt = c_i.conquer_data.combined_strength <= 0
	var cluster_conquered = true
	var breaker:int = 0
	var progress = (curr_time - c_i.conquer_data.start_date) / c_i.conquer_data.time_for_one_gal * 100.0
	while breaker < 100:
		if fighters_rekt:
			break
		breaker += 1
		if progress >= 100:
			for i in range(galaxy_conquer_start_index, len(sorted_galaxies)):
				var galaxy = game.galaxy_data[sorted_galaxies[i].l_id]
				if galaxy.is_empty() or galaxy.has("conquered"):
					galaxy_conquer_start_index = i
					continue
				cluster_conquered = false
				if c_i.conquer_data.combined_strength < galaxy.diff:
					c_i.conquer_data.combined_strength = 0
					fighters_rekt = true
					for j in len(game.fighter_data):
						if game.fighter_data[j] and game.fighter_data[j].get("c_c", -1) == game.c_c:
							game.fighter_data[j] = null
					c_i.erase("conquer_data")
					game.u_i.cluster_data_persistent[game.c_c].erase("conquer_data")
					breaker = 100
					game.popup_window(tr("ALL_FIGHTERS_REKT"))
					break
				if not galaxy.has("conquered"):
					c_i.conquer_data.combined_strength -= galaxy.diff
					galaxy.conquered = true
					game.galaxy_data_persistent[galaxy.l_id].conquered = true
					game.stats_univ.systems_conquered += galaxy.system_num
					game.stats_dim.systems_conquered += galaxy.system_num
					game.stats_global.systems_conquered += galaxy.system_num
					c_i.conquer_data.gal_conquered += 1
					c_i.conquer_data.start_date += c_i.conquer_data.time_for_one_gal
					progress = (curr_time - c_i.conquer_data.start_date) / c_i.conquer_data.time_for_one_gal * 100.0
					break
		else:
			cluster_conquered = false
			break
	if cluster_conquered:
		if not c_i.has("conquered"):
			game.stats_univ.clusters_conquered += 1
			game.stats_dim.clusters_conquered += 1
			game.stats_global.clusters_conquered += 1
			c_i.conquered = true
			c_i.erase("conquer_data")
			game.u_i.cluster_data_persistent[game.c_c].erase("conquer_data")
			if not game.bldg_unlocked.has(Building.SOLAR_PANEL):
				game.bldg_unlocked[Building.SOLAR_PANEL] = true
			for j in len(game.fighter_data):
				if game.fighter_data[j] and game.fighter_data[j].get("c_c", -1) == game.c_c:
					game.fighter_data[j].erase("exploring")
			game.popup_window(tr("CONQUERED_CLUSTER"), "", [tr("DISBAND")], [disband_fighters], tr("KEEP"))
		set_process(false)

func disband_fighters():
	for i in len(game.fighter_data):
		if game.fighter_data[i] and game.fighter_data[i].get("c_c", -1) == game.c_c:
			game.fighter_data[i] = null


func _on_tree_exited() -> void:
	load_bldg_info_thread.wait_to_finish()

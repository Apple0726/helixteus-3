extends "Panel.gd"

var slot_scene = preload("res://Scenes/RoverSlot.tscn")
var RE_scene = preload("res://Scenes/Panels/RoverEnhancements.tscn")
var select_comp
var RE_panel
var HP:float = 20.0
var atk:float = 5.0
var def:float = 2.0
var weight_cap:float = 5000.0
var inventory = [{"type":Item.Type.ROVER_WEAPON, "id":Item.RED_LASER}, {}, {}, {}, {}, {}]
var right_inventory = [{"type":Item.Type.ROVER_MINING, "id":Item.RED_MINING_LASER}]
var right_inv:bool = false
var tile
var rover_costs:Dictionary
var slot_over:int = -1
var cmp_over:int = -1
var mult:float
var engi_mult:float
var REPs:int = 0
var REPs_used:int = 0
var enhancements:Dictionary = {}
var ability:String = ""
var ability_num:int = 2
var MK:int = 1
var rover_weapons:bool = true
var rover_mining:bool = true

@onready var armor_slot = $Stats/Armor
@onready var wheels_slot = $Stats/Wheels
@onready var CC_slot = $Stats/CC#CC: Cargo Container
@onready var right_slot = $Inventory/RightSlot
var armor:int = Item.STONE_ARMOR
var wheels:int = Item.STONE_WHEELS
var CC:int = Item.STONE_CC
var HP_bonus:int
var def_bonus:int
var spd_bonus:float
var cargo_bonus:int

func _ready():
	set_polygon($GUI.size, $GUI.position)
	select_comp = preload("res://Scenes/Panels/SelectCompPanel.tscn").instantiate()
	select_comp.visible = false
	add_child(select_comp)
	RE_panel = RE_scene.instantiate()
	RE_panel.visible = false
	add_child(RE_panel)
	armor_slot.get_node("REP").mouse_entered.connect(_on_REP_mouse_entered)
	armor_slot.get_node("REP").mouse_exited.connect(_on_mouse_exited)
	armor_slot.get_node("REP").pressed.connect(_on_REP_pressed.bind("Armor"))
	armor_slot.get_node("Button").mouse_entered.connect(_on_Slot_mouse_entered.bind(Item.Type.ROVER_ARMOR))
	armor_slot.get_node("Button").mouse_exited.connect(_on_Slot_mouse_exited)
	armor_slot.get_node("Button").pressed.connect(_on_Slot_pressed.bind(Item.Type.ROVER_ARMOR))
	wheels_slot.get_node("REP").mouse_entered.connect(_on_REP_mouse_entered)
	wheels_slot.get_node("REP").mouse_exited.connect(_on_mouse_exited)
	wheels_slot.get_node("REP").pressed.connect(_on_REP_pressed.bind("Wheels"))
	wheels_slot.get_node("Button").mouse_entered.connect(_on_Slot_mouse_entered.bind(Item.Type.ROVER_WHEELS))
	wheels_slot.get_node("Button").mouse_exited.connect(_on_Slot_mouse_exited)
	wheels_slot.get_node("Button").pressed.connect(_on_Slot_pressed.bind(Item.Type.ROVER_WHEELS))
	CC_slot.get_node("REP").mouse_entered.connect(_on_REP_mouse_entered)
	CC_slot.get_node("REP").mouse_exited.connect(_on_mouse_exited)
	CC_slot.get_node("REP").pressed.connect(_on_REP_pressed.bind("CC"))
	CC_slot.get_node("Button").mouse_entered.connect(_on_Slot_mouse_entered.bind(Item.Type.ROVER_CC))
	CC_slot.get_node("Button").mouse_exited.connect(_on_Slot_mouse_exited)
	CC_slot.get_node("Button").pressed.connect(_on_Slot_pressed.bind(Item.Type.ROVER_CC))

func _on_REP_mouse_entered():
	game.show_tooltip(tr("ENHANCE"))

func _on_mouse_exited():
	game.hide_tooltip()

func _on_REP_pressed(type:String):
	for panel in ["Armor", "Wheels", "CC", "Laser"]:
		RE_panel.get_node(panel).visible = false
	RE_panel.get_node(type).visible = true
	game.sub_panel = RE_panel
	RE_panel.get_node("Label").text = tr(type.to_upper())
	RE_panel.visible = true
	game.hide_tooltip()

func _on_Slot_mouse_entered(type:int):
	var txt:String = ""
	cmp_over = type
	if type == Item.Type.ROVER_ARMOR and armor != -1:
		txt = "{armor_name}\n+{HP_bonus} {HP_bonus_text}\n+{defense_bonus} {defense_bonus_text}".format({
			"armor_name":tr("METAL_COMP").format({"metal":tr(Item.data[armor].metal.to_upper()), "comp":tr("ARMOR")}),
			"HP_bonus":Item.data[armor].HP,
			"HP_bonus_text": tr("HEALTH_POINTS"),
			"defense_bonus":Item.data[armor].defense,
			"defense_bonus_text": tr("DEFENSE"),
		})
	elif type == Item.Type.ROVER_WHEELS:
		txt = "{wheels_name}\n+{speed_bonus} {speed_bonus_text}".format({
			"wheels_name":tr("METAL_COMP").format({"metal":tr(Item.data[wheels].metal.to_upper()), "comp":tr("WHEELS")}),
			"speed_bonus":Item.data[wheels].speed,
			"speed_bonus_text": tr("MOVEMENT_SPEED"),
		})
	elif type == Item.Type.ROVER_CC and CC != -1:
		txt = "{CC_name}\n+{capacity_bonus} kg {capacity_bonus_text}".format({
			"CC_name":tr("METAL_COMP").format({"metal":tr(Item.data[CC].metal.to_upper()), "comp":tr("CC")}),
			"capacity_bonus":Helper.format_num(Item.data[CC].capacity * game.u_i.planck, true),
			"capacity_bonus_text": tr("CARGO_CAPACITY"),
		})
	if txt != "":
		game.show_tooltip(txt, {"additional_text": "{clickToChange}\n{XToRemove}".format({"clickToChange":tr("CLICK_TO_CHANGE"), "XToRemove":tr("X_TO_REMOVE")})})

func _on_InvSlot_mouse_entered(txt:String, index:int, _right_inv:bool = false):
	slot_over = index
	right_inv = _right_inv
	game.help_str = "rover_inventory_shortcuts"
	if game.help.has("rover_inventory_shortcuts"):
		if txt != "":
			game.show_tooltip(txt, {"additional_text": "{clickToChange}\n{XToRemove}".format({"clickToChange":tr("CLICK_TO_CHANGE"), "XToRemove":tr("X_TO_REMOVE")})})
		else:
			game.show_tooltip(txt, {"additional_text": "{clickToChange}".format({"clickToChange":tr("CLICK_TO_CHANGE")})})
	else:
		if txt != "":
			game.show_tooltip(txt)

func _on_Slot_mouse_exited():
	slot_over = -1
	cmp_over = -1
	game.hide_tooltip()

func _on_InvSlot_pressed(index:int):
	var inv:Dictionary = inventory[index]
	if right_inv:
		inv = right_inventory[index]
	select_comp.option_btn.clear()
	var default_type:int = inv.get("type", -1)
	if not rover_weapons or inv.has("type") and inv.type == Item.Type.ROVER_WEAPON:
		select_comp.option_btn.add_item(tr("WEAPONS"))
		if default_type == -1:
			default_type = Item.Type.ROVER_WEAPON
	if not rover_mining or inv.has("type") and inv.type == Item.Type.ROVER_MINING:
		select_comp.option_btn.add_item(tr("MINING_TOOLS"), 1)
		if default_type == -1:
			default_type = Item.Type.ROVER_MINING
	if select_comp.option_btn.get_item_count() == 0:
		return
	select_comp.visible = true
	game.sub_panel = select_comp
	select_comp.refresh(default_type, inv.id if inv.has("id") else "", true, index)

func _on_Slot_pressed(type:int):
	select_comp.visible = true
	game.sub_panel = select_comp
	if type == Item.Type.ROVER_ARMOR:
		select_comp.refresh(type, armor)
	elif type == Item.Type.ROVER_WHEELS:
		select_comp.refresh(type, wheels)
	elif type == Item.Type.ROVER_CC:
		select_comp.refresh(type, CC)

func _on_Button_pressed():
	if game.check_enough(rover_costs):
		game.deduct_resources(rover_costs)
		game.popup(tr("ROVER_CONSTRUCTED"), 1.5)
		game.u_i.xp += round(rover_costs.get("money", 0.0) / 100.0)
		var rover_data:Dictionary = {
			"c_p":game.c_p,
			"ready":true,
			"HP":round((HP + HP_bonus) * mult * engi_mult),
			"atk":round(atk * mult * engi_mult),
			"def":round(def + def_bonus),
			"weight_cap":round((weight_cap + cargo_bonus) * mult * engi_mult),
			"spd":spd_bonus,
			"inventory":inventory.duplicate(true),
			"right_inventory":right_inventory.duplicate(true),
			"i_w_w":{},
			"enhancements":enhancements.duplicate(true),
			"ability":ability,
			"ability_num":ability_num,
			"MK":MK,
		}
		var append:bool = true
		for i in len(game.rover_data):
			if game.rover_data[i] == null:
				game.rover_data[i] = rover_data
				append = false
				break
		if append:
			game.rover_data.append(rover_data)
		game.toggle_panel("RC_panel")
#		if not game.show.has("vehicles_button"):
#			game.show.vehicles_button = true
#			game.HUD.get_node("Buttons/Vehicles").visible = true
#			if game.planet_HUD:
#				game.planet_HUD.get_node("VBoxContainer/Vehicles").visible = true
		game.HUD.refresh()
		game.HUD.get_node("Buttons/Vehicles/AnimationPlayer").play("Flash")
		var tile_pos = Vector2(game.c_t % game.view.obj.wid, game.c_t / game.view.obj.wid) * 200.0 + Vector2.ONE * 100.0
		game.view.obj.add_audio_stream_player(preload("res://Audio/SFX/rover_construct.ogg"), tile_pos, -4.0)
	else:
		game.popup(tr("NOT_ENOUGH_RESOURCES"), 1.5)

func reset():
	enhancements.clear()
	armor = Item.STONE_ARMOR
	wheels = Item.STONE_WHEELS
	CC = Item.STONE_CC
	ability = ""
	REPs_used = 0
	inventory = [{"type":Item.Type.ROVER_WEAPON, "id":Item.RED_LASER}, {}, {}, {}, {}, {}]
	right_inventory = [{"type":Item.Type.ROVER_MINING, "id":Item.RED_MINING_LASER}]

func refresh():
	set_process_input(visible)
	if game.science_level[Science.ROVER_CONSTRUCTION] >= 2 and len(inventory) == 5:
		inventory.append({})
	if game.science_level[Science.ROVER_CONSTRUCTION] >= 3 and len(inventory) == 6:
		inventory.append({})
	tile = game.tile_data[game.c_t]
	REPs = tile.bldg.path_1 / 20
	if game.science_level[Science.ROVER_CONSTRUCTION] >= 3:
		$Stats/Rover.texture = preload("res://Graphics/Cave/Rover3.png")
		HP = 750.0
		atk = 70.0
		def = 200.0
		weight_cap = 400000.0 * game.u_i.planck
		REPs += 2
		ability_num = 4
		MK = 3
	elif game.science_level[Science.ROVER_CONSTRUCTION] >= 2:
		$Stats/Rover.texture = preload("res://Graphics/Cave/Rover2.png")
		HP = 50.0
		atk = 15.0
		def = 10.0
		weight_cap = 19000.0 * game.u_i.planck
		REPs += 1
		ability_num = 3
		MK = 2
	else:
		$Stats/Rover.texture = preload("res://Graphics/Cave/Rover.png")
		HP = 20.0
		atk = 5.0
		def = 2.0
		weight_cap = 3000.0 * game.u_i.planck
		ability_num = 2
		MK = 1
	$Stats/REPIcon.visible = REPs != 0
	$Stats/REPText.visible = REPs != 0
	armor_slot.get_node("REP").visible = REPs != 0
	wheels_slot.get_node("REP").visible = REPs != 0
	CC_slot.get_node("REP").visible = REPs != 0
	$Stats/Ability.visible = ability != ""
	engi_mult = game.engineering_bonus.RSM
	mult = tile.bldg.path_1_value * Helper.get_IR_mult(Building.ROVER_CONSTRUCTION_CENTER)
	rover_costs = Data.costs.rover.duplicate(true)
	if armor != -1:
		for cost_key in Item.data[armor].costs.keys():
			var cost = Item.data[armor].costs[cost_key]
			if rover_costs.has(cost_key):
				rover_costs[cost_key] += cost
			else:
				rover_costs[cost_key] = cost
		HP_bonus = Item.data[armor].HP
		def_bonus = Item.data[armor].defense
	else:
		HP_bonus = 0
		def_bonus = 0
	for cost_key in Item.data[wheels].costs.keys():
		var cost = Item.data[wheels].costs[cost_key]
		if rover_costs.has(cost_key):
			rover_costs[cost_key] += cost
		else:
			rover_costs[cost_key] = cost
	if CC != -1:
		for cost_key in Item.data[CC].costs.keys():
			var cost = Item.data[CC].costs[cost_key]
			if rover_costs.has(cost_key):
				rover_costs[cost_key] += cost
			else:
				rover_costs[cost_key] = cost
		cargo_bonus = round(Item.data[CC].capacity * game.u_i.planck)
	else:
		cargo_bonus = 0
	var i:int = 0
	var hbox = $Inventory/HBoxLeft
	for node in hbox.get_children():
		node.queue_free()
	for inv in inventory:
		var slot = slot_scene.instantiate()
		set_slot(inv, slot, i)
		hbox.add_child(slot)
		i += 1
	right_slot.queue_free()
	right_slot = slot_scene.instantiate()
	$Inventory.add_child(right_slot)
	right_slot.position = Vector2(32, 84)
	set_slot(right_inventory[0], right_slot, 0, true)
	Helper.put_rsrc($ScrollContainer/Grid, 36, rover_costs, true, true)
	spd_bonus = Item.data[wheels].speed
	$Stats/HPText.text = Helper.format_num(round((HP + HP_bonus) * mult * engi_mult)) + "  [img]Graphics/Icons/help.png[/img]"
	$Stats/AtkText.text = Helper.format_num(round(atk * mult * engi_mult)) + "  [img]Graphics/Icons/help.png[/img]"
	$Stats/DefText.text = Helper.format_num(round(def + def_bonus)) + "  [img]Graphics/Icons/help.png[/img]"
	$Stats/CargoText.text = "%s kg" % [Helper.format_num(round((weight_cap + cargo_bonus) * mult * engi_mult))] + "  [img]Graphics/Icons/help.png[/img]"
	if engi_mult == 1.0:
		$Stats/HPText.help_text = "(%s + %s) * %.2f = %s" % [HP, HP_bonus, mult, Helper.format_num(round((HP + HP_bonus) * mult * engi_mult))]
		$Stats/AtkText.help_text = "(%s + %s) * %.2f = %s" % [atk, 0, mult, Helper.format_num(round(atk * mult * engi_mult))]
		$Stats/CargoText.help_text = "(%s + %s) * %.2f = %s kg" % [weight_cap, cargo_bonus, mult, Helper.format_num(round((weight_cap + cargo_bonus) * mult * engi_mult))]
	else:
		$Stats/HPText.help_text = "(%s + %s) * %.2f * %s = %s" % [HP, HP_bonus, mult, engi_mult, Helper.format_num(round((HP + HP_bonus) * mult * engi_mult))]
		$Stats/AtkText.help_text = "(%s + %s) * %.2f * %s = %s" % [atk, 0, mult, engi_mult, Helper.format_num(round(atk * mult * engi_mult))]
		$Stats/CargoText.help_text = "(%s + %s) * %.2f * %s = %s kg" % [weight_cap, cargo_bonus, mult, engi_mult, Helper.format_num(round((weight_cap + cargo_bonus) * mult * engi_mult))]
	$Stats/DefText.help_text = "%s + %s = %s" % [def, def_bonus, round(def + def_bonus)]
	$Stats/SpeedText.text = str(Helper.clever_round(spd_bonus)) + "  [img]Graphics/Icons/help.png[/img]"
	$Stats/SpeedText.help_text = "%s + %s = %s" % [0, spd_bonus, Helper.clever_round((spd_bonus))]
	$Stats/REPText.text = str(REPs - REPs_used) + "  [img]Graphics/Icons/help.png[/img]"
	armor_slot.get_node("TextureRect").texture = null if armor == -1 else load("res://Graphics/Cave/Armor/%s.png" % [Item.data[armor].item_name])
	wheels_slot.get_node("TextureRect").texture = load("res://Graphics/Cave/Wheels/%s.png" % [Item.data[wheels].item_name])
	CC_slot.get_node("TextureRect").texture = null if CC == -1 else load("res://Graphics/Cave/CargoContainer/%s.png" % [Item.data[CC].item_name])

func set_slot(inv:Dictionary, slot, i:int, _right_inv:bool = false):
	var btn = slot.get_node("Button")
	if inv.is_empty():
		btn.mouse_entered.connect(_on_InvSlot_mouse_entered.bind("", i, _right_inv))
	elif inv.type == Item.Type.ROVER_WEAPON:
		slot.get_node("TextureRect").texture = load("res://Graphics/Cave/Weapons/%s.png" % [Item.data[inv.id].item_name])
		btn.mouse_entered.connect(_on_InvSlot_mouse_entered.bind("%s" % [Helper.get_rover_weapon_text(inv.id)], i, _right_inv))
		slot.get_node("REP").visible = REPs != 0
		slot.get_node("REP").mouse_entered.connect(_on_REP_mouse_entered)
		slot.get_node("REP").mouse_exited.connect(_on_mouse_exited)
		slot.get_node("REP").pressed.connect(_on_REP_pressed.bind("Laser"))
		for cost_key in Item.data[inv.id].costs.keys():
			var cost = Item.data[inv.id].costs[cost_key]
			if rover_costs.has(cost_key):
				rover_costs[cost_key] += cost
			else:
				rover_costs[cost_key] = cost
	elif inv.type == Item.Type.ROVER_MINING:
		slot.get_node("TextureRect").texture = load("res://Graphics/Cave/Mining/%s.png" % [Item.data[inv.id].item_name])
		btn.mouse_entered.connect(_on_InvSlot_mouse_entered.bind("%s" % [Helper.get_rover_mining_text(inv.id)], i, _right_inv))
		for cost_key in Item.data[inv.id].costs.keys():
			var cost = Item.data[inv.id].costs[cost_key]
			if rover_costs.has(cost_key):
				rover_costs[cost_key] += cost
			else:
				rover_costs[cost_key] = cost
	btn.mouse_exited.connect(_on_Slot_mouse_exited)
	btn.pressed.connect(_on_InvSlot_pressed.bind(i))

func _on_icon_mouse_entered(extra_arg_0):
	game.show_tooltip(tr(extra_arg_0))

func _on_icon_mouse_exited():
	game.hide_tooltip()

func _input(event):
	super(event)
	if Input.is_action_just_released("X"):
		if slot_over != -1:
			var inv = inventory[slot_over]
			if right_inv:
				inv = right_inventory[slot_over]
			if inv.has("type"):
				if inv.type == Item.Type.ROVER_WEAPON:
					rover_weapons = false
				elif inv.type == Item.Type.ROVER_MINING:
					rover_mining = false
				inv.clear()
				refresh()
				game.hide_tooltip()
		if cmp_over != -1:
			if cmp_over == Item.Type.ROVER_WHEELS:
				game.popup(tr("REMOVE_WHEELS_ATTEMPT"), 2.5)
			elif cmp_over == Item.Type.ROVER_ARMOR:
				armor = -1
			elif cmp_over == Item.Type.ROVER_CC:
				CC = -1
			refresh()
			game.hide_tooltip()

func _on_Ability_mouse_entered():
	game.show_tooltip(Helper.get_RE_info(ability))

func _on_AbilityInfo_mouse_entered():
	game.show_tooltip(tr("ABILITY_INFO") % OS.get_keycode_string(DisplayServer.keyboard_get_keycode_from_physical(KEY_Q)))

extends Control
@onready var game = get_node("/root/Game")
@onready var click_sound = game.get_node("click")
var on_button = false

func _ready():
	$FilterProdMults/OptionButton.get_popup().max_size.y = 500.0
	refresh()

func is_one_element_true(dict:Dictionary):
	var res = false
	for key in dict.keys():
		if dict[key]:
			res = true
			break
	return res

func refresh():
	$VBoxContainer/Terraform.visible = game.science_level[Science.TERRAFORMING]
	$VBoxContainer/Mine.visible = game.show.has("mining") and game.pickaxe.has("name")
	if $VBoxContainer/Mine.visible:
		$VBoxContainer/Mine/TextureRect.texture = load("res://Graphics/Pickaxes/" + game.pickaxe.name + ".png")

func _input(event):
	refresh()

func _on_Construct_pressed():
	click_sound.play()
	game.toggle_panel("constr_panel")

func _on_Mine_pressed():
	click_sound.play()
	game.mine_tile()

func _on_Construct_mouse_entered():
	on_button = true
	game.show_tooltip(tr("CONSTRUCT") + " (C)")

func _on_Mine_mouse_entered():
	on_button = true
	game.show_tooltip(tr("MINE") + " (N)")

func _on_mouse_exited():
	on_button = false
	game.hide_tooltip()

func _on_Terraform_pressed():
	if game.c_p_g == 2:
		game.popup(tr("NO_TF_HOME"), 1.5)
	elif game.planet_data[game.c_p].has("MS"):
		game.popup("%s (%s)" % [tr("NO_TF"), tr("MS_EXISTS")], 2.0)
	else:
		game.toggle_panel("terraform_panel")
		game.terraform_panel.pressure = game.planet_data[game.c_p]["pressure"]
		var surface = 4 * PI * pow(game.planet_data[game.c_p].size / 8.0, 2)
		game.terraform_panel.surface = round(surface)
		var lake_num:int = 0
		var ash_mult:float = 0.0
		var EE_mult:float = 0.0
		var SP_feature_mult:float = 0.0
		var energy_feature_mult:float = 0.0
		var N = len(game.tile_data)
		for tile in game.tile_data:
			ash_mult += 1.0
			EE_mult += 1.0
			SP_feature_mult += 1.0
			energy_feature_mult += 1.0
			if tile.has("lake"):
				lake_num += 1
			elif tile.has("ash"):
				ash_mult += tile.ash.richness - 1.0
			if tile.has("aurora"):
				EE_mult += tile.aurora
			if tile.resource_production_bonus.has("SP"):
				SP_feature_mult += tile.resource_production_bonus.SP - 1.0
			if tile.resource_production_bonus.has("energy"):
				energy_feature_mult += tile.resource_production_bonus.energy - 1.0
		ash_mult /= N
		EE_mult /= N
		SP_feature_mult /= N
		energy_feature_mult /= N
		game.terraform_panel.lake_num = lake_num
		game.terraform_panel.tile_num = N
		game.terraform_panel.ash_mult = ash_mult
		game.terraform_panel.EE_mult = EE_mult
		game.terraform_panel.SP_feature_mult = SP_feature_mult
		game.terraform_panel.energy_feature_mult = energy_feature_mult
		game.terraform_panel.refresh()

func _on_Terraform_mouse_entered():
	game.show_tooltip(tr("TERRAFORM"))

var mults = []
func setup_filter_prod_mult(rsrc:String, rsrc_prod_bonuses):
	$FilterProdMults.visible = rsrc_prod_bonuses.has(rsrc) and len(rsrc_prod_bonuses[rsrc]) > 1
	if $FilterProdMults.visible:
		$FilterProdMults/OptionButton.clear()
		var parts = tr("ONLY_SHOW_MULT_GREATER_THAN").split("{mult}")
		$FilterProdMults/Prefix.text = parts[0]
		$FilterProdMults/Suffix.text = parts[1]
		mults.clear()
		for mult in rsrc_prod_bonuses[rsrc]:
			$FilterProdMults/OptionButton.add_item(Helper.format_num(mult, true, 3))
			mults.append(mult)
		$FilterProdMults/OptionButton.select(len(rsrc_prod_bonuses[rsrc]) - 1)


func _on_option_button_item_selected(index: int) -> void:
	game.view.dragging = false
	var mult_selected = mults[index]
	for tile_bonus in get_tree().get_nodes_in_group("tile_bonus_nodes"):
		tile_bonus.visible = tile_bonus.rsrc_mult >= mult_selected

extends Control

signal enter_dungeon
signal enter_competitive
signal enter_online
signal return_to_menu

const CITY_BG := preload("res://assets/ui/city_background.png")
const HERO_TEXTURE := preload("res://assets/player/hero.png")
const WOOD_THEME := preload("res://addons/pixel_ui/themes/wood.tres")
const ICON_IRON := preload("res://addons/pixel_ui/icons/sword.png")
const ICON_GEM := preload("res://addons/pixel_ui/icons/gem.png")
const ICON_POTION := preload("res://addons/pixel_ui/icons/potion.png")
const ICON_STAR := preload("res://addons/pixel_ui/icons/star.png")
const ICON_COIN := preload("res://addons/pixel_ui/icons/coin.png")

var state: Node
var ui_font: SystemFont
var portal_button: Button
var selected_talent_id := "vitality"
var selected_weapon_id := ""
var city_bag_counts: Array[Label] = []
var city_bag_gold: Label
var dialog: Panel
var toast_label: Label
var city_hero: TextureRect
var skin_buttons: Dictionary = {}
var tech_check := 0.0

func _ready() -> void:
	state = get_node_or_null("/root/GameState")
	ui_font = SystemFont.new()
	ui_font.font_names = PackedStringArray(["Microsoft YaHei", "Microsoft JhengHei", "Noto Sans CJK SC"])
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build_scene()
	state.tick()
	if OS.get_cmdline_user_args().has("city_shop_demo"):
		_open_shop("weapon")
	if OS.get_cmdline_user_args().has("city_equipment_demo"):
		_open_shop("equipment")
	if OS.get_cmdline_user_args().has("city_alchemy_demo"):
		_open_shop("alchemy")
	if OS.get_cmdline_user_args().has("city_character_demo"):
		_open_shop("character")
	if OS.get_cmdline_user_args().has("city_upgrade_demo"):
		print("UPGRADE_EQ=%s CHAR=%s PILL=%s USE=%s" % [
			state.upgrade_equipment("flying_sword"),
			state.upgrade_character(),
			state.craft_pill(),
			state.use_pill()
		])

func _build_scene() -> void:
	var background := TextureRect.new()
	background.texture = CITY_BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background)
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.015, 0.025, 0.045, 0.18)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)
	# title
	var title := _label("修炼洞府", 34, Color("#ffe3a2"))
	title.position = Vector2(40, 24)
	title.size = Vector2(360, 46)
	add_child(title)
	var subtitle := _label("云海之上 · 兵甲与历练之所", 15, Color("#abc4d2"))
	subtitle.position = Vector2(42, 70)
	add_child(subtitle)
	# top-right icon-only inventory, aligned with the dungeon HUD
	var bag_root := Control.new()
	bag_root.position = Vector2(1200, 50)
	bag_root.size = Vector2(350, 44)
	add_child(bag_root)
	var gold_icon := TextureRect.new()
	gold_icon.texture = ICON_COIN
	gold_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	gold_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	gold_icon.position = Vector2(0, 4)
	gold_icon.size = Vector2(24, 24)
	bag_root.add_child(gold_icon)
	city_bag_gold = _label("0", 15, Color("#ffd36b"))
	city_bag_gold.position = Vector2(28, 4)
	city_bag_gold.size = Vector2(50, 24)
	bag_root.add_child(city_bag_gold)
	var icons := [ICON_GEM, ICON_POTION, ICON_IRON]
	var names := ["灵石", "妖丹", "玄铁"]
	for i in 3:
		var ix := 80.0 + i * 90.0
		var icon := TextureRect.new()
		icon.texture = icons[i]
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(ix, 4)
		icon.size = Vector2(32, 32)
		bag_root.add_child(icon)
		var count := _label("0", 15, Color("#ffffff"))
		count.position = Vector2(ix + 36, 6)
		count.size = Vector2(44, 24)
		bag_root.add_child(count)
		city_bag_counts.append(count)
	# character on the central floating platform
	var aura := ColorRect.new()
	aura.position = Vector2(744, 455)
	aura.size = Vector2(160, 24)
	aura.color = Color(0.35, 0.8, 1.0, 0.10)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aura)
	var hero := TextureRect.new()
	city_hero = hero
	hero.texture = _outside_skin_texture()
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.position = Vector2(744, 280)
	hero.size = Vector2(160, 160)
	hero.pivot_offset = Vector2(80, 80)
	hero.scale = Vector2(1.5, 1.5)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero)
	var bob := create_tween().set_loops()
	bob.tween_property(hero, "position:y", 276.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(hero, "position:y", 284.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_build_skin_selector()
	# facility buttons on the left
	_add_facility_button("角色", 228, "character")
	_add_facility_button("法宝", 310, "weapon")
	_add_facility_button("炼药", 392, "alchemy")
	var hint := _label("点击设施进行交互", 14, Color("#9db7c3"))
	hint.position = Vector2(1290, 560)
	hint.visible = false
	add_child(hint)
	# training portal on the lower central platform
	portal_button = Button.new()
	portal_button.position = Vector2(1278, 800)
	portal_button.size = Vector2(272, 70)
	portal_button.theme = WOOD_THEME
	portal_button.add_theme_font_override("font", ui_font)
	portal_button.add_theme_font_size_override("font_size", 17)
	portal_button.pressed.connect(_start_dungeon_direct)
	add_child(portal_button)
	var competitive_button := Button.new()
	competitive_button.position = Vector2(1278, 720)
	competitive_button.size = Vector2(272, 62)
	competitive_button.text = "竞技模式"
	competitive_button.theme = WOOD_THEME
	competitive_button.add_theme_font_override("font", ui_font)
	competitive_button.add_theme_font_size_override("font_size", 16)
	competitive_button.pressed.connect(_open_competitive_dialog)
	add_child(competitive_button)
	_update_portal()
	toast_label = _label("", 16, Color("#9fe8ff"))
	toast_label.position = Vector2(560, 810)
	toast_label.size = Vector2(480, 26)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(toast_label)
	_update_resources()

func _add_facility_button(title: String, y: float, id: String) -> void:
	var b := Button.new()
	b.position = Vector2(42, y)
	b.size = Vector2(272, 70)
	b.theme = WOOD_THEME
	b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", 20)
	b.text = title
	b.pressed.connect(_open_shop.bind(id))
	add_child(b)

func _label(text: String, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", ui_font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color("#0c1117"))
	l.add_theme_constant_override("outline_size", 3)
	return l

func _button(text: String, pos: Vector2, size: Vector2) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.theme = WOOD_THEME
	b.add_theme_font_override("font", ui_font)
	b.add_theme_font_size_override("font_size", 14)
	return b

func _build_skin_selector() -> void:
	var panel := Panel.new()
	panel.position = Vector2(686, 520)
	panel.size = Vector2(270, 108)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.015, 0.035, 0.045, 0.88)
	style.border_color = Color(0.22, 0.62, 0.72, 0.7)
	style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)
	var title := _label("外观选择", 13, Color("#ffd478"))
	title.position = Vector2(10, 4)
	panel.add_child(title)
	var options := [
		{"key": "outside_male", "text": "外·男", "pos": Vector2(8, 28)},
		{"key": "outside_female", "text": "外·女", "pos": Vector2(136, 28)},
		{"key": "inside_male", "text": "内·男", "pos": Vector2(8, 68)},
		{"key": "inside_female", "text": "内·女", "pos": Vector2(136, 68)},
	]
	for option in options:
		var key := str(option["key"])
		var b := _button(str(option["text"]), option["pos"], Vector2(122, 32))
		b.add_theme_font_size_override("font_size", 13)
		b.pressed.connect(_select_skin.bind(key))
		panel.add_child(b)
		skin_buttons[key] = b
	_refresh_skin_buttons()

func _select_skin(key: String) -> void:
	if key.begins_with("outside_"):
		state.outside_skin = key.trim_prefix("outside_")
		if is_instance_valid(city_hero):
			city_hero.texture = _outside_skin_texture()
	else:
		state.inside_skin = key.trim_prefix("inside_")
	state.save_state()
	_refresh_skin_buttons()

func _refresh_skin_buttons() -> void:
	for key in skin_buttons.keys():
		var b: Button = skin_buttons[key]
		if not is_instance_valid(b):
			continue
		var selected := false
		if key.begins_with("outside_"):
			selected = state.outside_skin == key.trim_prefix("outside_")
		else:
			selected = state.inside_skin == key.trim_prefix("inside_")
		b.modulate = Color("#8fe8ff") if selected else Color.WHITE

func _outside_skin_texture() -> Texture2D:
	var suffix := "male" if state.outside_skin == "male" else "female"
	var texture := load("res://assets/player/outside_%s.png" % suffix)
	return texture if texture else HERO_TEXTURE

func _weapon_texture(id: String) -> Texture2D:
	match id:
		"wind":
			return load("res://tiles/weapons/ink_verdant_blade.png")
		"dragon":
			return load("res://tiles/weapons/ink_blood_blade.png")
		"fire":
			return load("res://tiles/weapons/ink_flame_blade.png")
		"poison":
			return load("res://tiles/weapons/ink_thorn_blade.png")
		"thunder":
			return load("res://tiles/weapons/lei.png")
		_:
			return load("res://tiles/weapons/ink_obsidian_blade.png")

func _icon_action(icon: Texture2D, pos: Vector2, tooltip: String) -> Button:
	var b := Button.new()
	b.position = pos
	b.size = Vector2(64, 64)
	b.theme = WOOD_THEME
	b.icon = icon
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER
	b.tooltip_text = tooltip
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	return b

func _centered_hint(text: String, pos: Vector2) -> Label:
	var l := _label(text, 11, Color("#dbe8d6"))
	l.position = pos
	l.size = Vector2(64, 32)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

func _process(delta: float) -> void:
	tech_check += delta
	if tech_check >= 1.0:
		tech_check = 0.0
		if state.tick():
			_show_toast("兵器研究完成，武器等级提升")
		_update_resources()

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_close_dialog()

func _update_portal() -> void:
	if is_instance_valid(portal_button):
		portal_button.text = "开始历练"

func _update_resources() -> void:
	_update_portal()
	if is_instance_valid(city_bag_gold):
		city_bag_gold.text = str(state.gold)
	var names := ["灵石", "妖丹", "玄铁"]
	for i in mini(names.size(), city_bag_counts.size()):
		city_bag_counts[i].text = str(int(state.material_bag.get(names[i], 0)))

func _show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(1.5)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.6)

func _open_competitive_dialog() -> void:
	_close_dialog()
	dialog = Panel.new()
	dialog.theme = WOOD_THEME
	dialog.position = Vector2(500, 230)
	dialog.size = Vector2(600, 400)
	add_child(dialog)
	var shade := ColorRect.new()
	shade.color = Color("#071014f5")
	shade.position = Vector2(8, 8)
	shade.size = dialog.size - Vector2(16, 16)
	dialog.add_child(shade)
	var title := _label("竞技模式", 28, Color("#ffe3a2"))
	title.position = Vector2(30, 22)
	title.size = Vector2(540, 40)
	dialog.add_child(title)
	var sub := _label("选择对手来源", 15, Color("#9db7c3"))
	sub.position = Vector2(32, 70)
	dialog.add_child(sub)
	var ai := _button("人机模式", Vector2(40, 130), Vector2(240, 90))
	ai.add_theme_font_size_override("font_size", 22)
	ai.pressed.connect(_choose_ai_mode)
	dialog.add_child(ai)
	var online := _button("房间模式", Vector2(320, 130), Vector2(240, 90))
	online.add_theme_font_size_override("font_size", 22)
	online.pressed.connect(_choose_online_mode)
	dialog.add_child(online)
	var ai_hint := _label("本地 AI 剑士\n无需联网", 14, Color("#b8cbc6"))
	ai_hint.position = Vector2(54, 232)
	dialog.add_child(ai_hint)
	var online_hint := _label("创建 / 加入房间\n和朋友实时对战", 14, Color("#b8cbc6"))
	online_hint.position = Vector2(334, 232)
	dialog.add_child(online_hint)
	var close := _button("返回", Vector2(230, 320), Vector2(140, 42))
	close.pressed.connect(_close_dialog)
	dialog.add_child(close)

func _choose_ai_mode() -> void:
	_close_dialog()
	enter_competitive.emit()

func _choose_online_mode() -> void:
	_close_dialog()
	enter_online.emit()

func _open_shop(id: String) -> void:
	_close_dialog()
	var wide := id in ["character", "weapon", "alchemy"]
	dialog = Panel.new()
	dialog.theme = WOOD_THEME
	dialog.position = Vector2(220, 25) if wide else Vector2(430, 156)
	dialog.size = Vector2(1160, 850) if wide else Vector2(740, 590)
	add_child(dialog)
	var shade := ColorRect.new()
	shade.color = Color("#071014f5")
	shade.position = Vector2(8, 8)
	shade.size = dialog.size - Vector2(16, 16)
	dialog.add_child(shade)
	var title := _label("", 28, Color("#ffe3a2"))
	title.position = Vector2(30, 22)
	title.size = Vector2(dialog.size.x - 60, 40)
	dialog.add_child(title)
	var content := _label("", 17, Color("#dbe8d6"))
	content.position = Vector2(30, 82)
	content.size = Vector2(dialog.size.x - 60, 250)
	content.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	dialog.add_child(content)
	var close := _button("离开", Vector2(dialog.size.x - 180, dialog.size.y - 76), Vector2(140, 44))
	close.pressed.connect(_close_dialog)
	dialog.add_child(close)
	if id == "weapon":
		title.text = "法宝 · 六器阁"
		content.text = "选择法宝查看详情并强化。法宝外观随装备自动变化，等级永久保留。"
		content.size = Vector2(1080, 42)
		if not state.weapon_order().has(selected_weapon_id):
			selected_weapon_id = state.weapon_type
		var mats := _label("灵石 %d    玄铁 %d    妖丹 %d    金币 %d" % [
			int(state.material_bag.get("灵石", 0)), int(state.material_bag.get("玄铁", 0)),
			int(state.material_bag.get("妖丹", 0)), state.gold
		], 13, Color("#d9e8dd"))
		mats.position = Vector2(800, 90)
		mats.size = Vector2(330, 22)
		dialog.add_child(mats)
		for i in state.weapon_order().size():
			var wid := str(state.weapon_order()[i])
			var data: Dictionary = state.weapon_by_id(wid)
			var level: int = int(state.weapon_levels.get(wid, 1))
			var is_selected: bool = wid == selected_weapon_id
			var is_equipped: bool = state.weapon_type == wid
			var card := Button.new()
			card.position = Vector2(40 + (i % 2) * 360, 150 + int(i / 2) * 170)
			card.size = Vector2(330, 150)
			card.theme = WOOD_THEME
			card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			var style := StyleBoxFlat.new()
			style.bg_color = Color(0.035, 0.045, 0.05, 0.96)
			style.border_width_left = 2
			style.border_width_top = 2
			style.border_width_right = 2
			style.border_width_bottom = 2
			style.border_color = Color("#ffd478") if is_selected else Color(data.get("color", Color("#ffcf7a")))
			style.corner_radius_top_left = 6
			style.corner_radius_top_right = 6
			style.corner_radius_bottom_left = 6
			style.corner_radius_bottom_right = 6
			card.add_theme_stylebox_override("normal", style)
			var hover := style.duplicate() as StyleBoxFlat
			hover.bg_color = Color(0.07, 0.08, 0.09, 0.98)
			card.add_theme_stylebox_override("hover", hover)
			card.pressed.connect(_select_weapon_detail.bind(wid))
			dialog.add_child(card)
			var icon := TextureRect.new()
			icon.texture = _weapon_texture(wid)
			icon.modulate = Color.WHITE
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			icon.position = Vector2(16, 18)
			icon.size = Vector2(62, 62)
			icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(icon)
			var name := _label(str(data.get("name", wid)), 18, Color("#ffe3a2"))
			name.position = Vector2(92, 14)
			name.size = Vector2(220, 26)
			name.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(name)
			var lv := _label("Lv.%d/5%s" % [level, "  ·  已装备" if is_equipped else ""], 12, Color("#b9d8d1"))
			lv.position = Vector2(92, 42)
			lv.size = Vector2(220, 20)
			lv.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(lv)
			var desc := _label(str(data.get("desc", "")), 11, Color("#d6e5d5"))
			desc.position = Vector2(16, 92)
			desc.size = Vector2(296, 44)
			desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
			desc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			card.add_child(desc)
		_build_weapon_detail()
	elif id == "character":
		title.text = "角色 · 万法天赋"
		content.text = "点击蛛网节点查看天赋详情，右侧可激活。每个天赋最多 5 层。\n灵石：%d    已投入层数：%d / %d" % [
			int(state.material_bag.get("灵石", 0)), state.talent_count(), state.talent_order().size() * 5
		]
		content.size = Vector2(1100, 42)
		if not state.talent_by_id(selected_talent_id).size():
			selected_talent_id = str(state.talent_order()[0])
		_build_talent_web()
		_build_talent_detail()
		var reset := _button("重置全部天赋（1000 金币）", Vector2(30, 730), Vector2(330, 40))
		reset.pressed.connect(_reset_talents)
		dialog.add_child(reset)
	elif id == "equipment":
		title.text = "装备 · 强化"
		content.text = "装备等级永久保留，进入副本时生效。\n飞剑法宝提升追踪飞剑伤害；护体法宝提升绕剑；\n衣甲、裤子提升生命；鞋子提升移动速度。"
		var y := 230
		for slot in state.equipment_order():
			var lv := int(state.equipment.get(slot, 1))
			var cost: Dictionary = state.equipment_cost(slot)
			var label := "%s  Lv.%d    金币 %d  %s" % [
				state.equipment_name(slot), lv, cost["gold"], _material_text(cost["materials"])
			]
			var b := _button(label, Vector2(40, y), Vector2(650, 40))
			b.add_theme_font_size_override("font_size", 13)
			b.pressed.connect(_upgrade_equipment.bind(slot))
			dialog.add_child(b)
			y += 46
	elif id == "alchemy":
		title.text = "炼药 · 丹药"
		content.text = "破境丹：%d 枚    还魂丹：%d 枚\n当前境界：%s\n\n破境丹：服用后提升一个境界。\n还魂丹：自动携带，局内死亡时消耗 1 枚原地复活，并保留死亡前全部天赋。\n\n破境丹消耗：金币 %d，%s\n还魂丹消耗：金币 100，妖丹 50，灵石 50" % [
			state.pills, state.revive_pills, state.realm_name(), state.pill_cost()["gold"], _material_text(state.pill_cost()["materials"])
		]
		content.size = Vector2(1080, 300)
		var craft := _icon_action(ICON_POTION, Vector2(414, 650), "炼制破境丹")
		craft.pressed.connect(_craft_pill)
		dialog.add_child(craft)
		craft.add_child(_centered_hint("炼制\n破境丹", Vector2(0, 68)))
		var use := _icon_action(ICON_STAR, Vector2(548, 650), "服用破境丹提升境界")
		use.disabled = state.pills <= 0
		use.pressed.connect(_use_pill)
		dialog.add_child(use)
		use.add_child(_centered_hint("服用\n破境丹", Vector2(0, 68)))
		var revive := _icon_action(ICON_GEM, Vector2(682, 650), "炼制还魂丹（100金币 / 妖丹50 / 灵石50）")
		revive.pressed.connect(_craft_revive_pill)
		dialog.add_child(revive)
		revive.add_child(_centered_hint("炼制\n还魂丹", Vector2(0, 68)))
	else:
		title.text = "历练之门"
		content.text = "进入历练：每轮 5 个小关 + 1 个大关。\n\n• 小关：1 个小 BOSS + 大量小怪\n• 大关：2 个小 BOSS + 1 个大 BOSS\n• 开局获得 1 个天赋，每通过一关再获 1 个\n• 通关后继承天赋与战利品进入下一关\n• 每通过一个大关，敌人强度提升一档\n• 死亡后只能从第一关重来，或返回洞府\n\n当前武器：%s Lv.%d" % [state.weapon_name(), state.weapon_level]
		var b := _button("进入历练", Vector2(40, 370), Vector2(240, 50))
		b.pressed.connect(_enter_dungeon)
		dialog.add_child(b)
	_update_resources()

func _close_dialog() -> void:
	if is_instance_valid(dialog):
		dialog.queue_free()
		dialog = null

func _select_weapon(id: String) -> void:
	state.select_weapon(id)
	selected_weapon_id = id
	_open_shop("weapon")
	_update_resources()

func _upgrade_weapon_by_id(id: String) -> void:
	if state.upgrade_weapon(id):
		_show_toast("兵器强化成功")
	else:
		_show_toast("金币或材料不足，或已满级")
	_open_shop("weapon")
	_update_resources()

func _upgrade_weapon() -> void:
	if state.start_weapon_upgrade():
		_show_toast("开始研究，1 小时后完成")
	else:
		_show_toast("材料/金币不足，或研究正在进行")
	_open_shop("weapon")
	_update_resources()

func _material_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for key in cost.keys():
		parts.append("%s×%d" % [key, int(cost[key])])
	return " ".join(parts)

func _upgrade_equipment(slot: String) -> void:
	if state.upgrade_equipment(slot):
		_show_toast("装备强化成功")
	else:
		_show_toast("金币或材料不足")
	_open_shop("equipment")
	_update_resources()

func _select_weapon_detail(id: String) -> void:
	selected_weapon_id = id
	_open_shop("weapon")

func _build_weapon_detail() -> void:
	var data: Dictionary = state.weapon_by_id(selected_weapon_id)
	var level: int = int(state.weapon_levels.get(selected_weapon_id, 1))
	var color: Color = data.get("color", Color("#ffcf7a"))
	var panel := Panel.new()
	panel.theme = WOOD_THEME
	panel.position = Vector2(800, 125)
	panel.size = Vector2(330, 600)
	dialog.add_child(panel)
	var icon := TextureRect.new()
	icon.texture = _weapon_texture(selected_weapon_id)
	icon.modulate = Color.WHITE
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(130, 18)
	icon.size = Vector2(70, 70)
	panel.add_child(icon)
	var name := _label(str(data.get("name", selected_weapon_id)), 24, color)
	name.position = Vector2(20, 96)
	name.size = Vector2(290, 32)
	name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(name)
	var level_label := _label("Lv.%d / 5    %s" % [level, "已装备" if state.weapon_type == selected_weapon_id else "未装备"], 14, Color("#d9e8dd"))
	level_label.position = Vector2(20, 132)
	level_label.size = Vector2(290, 22)
	level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(level_label)
	var desc := _label(str(data.get("desc", "")), 15, Color("#eef5ea"))
	desc.position = Vector2(20, 168)
	desc.size = Vector2(290, 64)
	desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(desc)
	var stats := _label("强度 %.0f%%    转速 %.0f%%\n体积 %.0f%%    飞剑 %.0f%%" % [
		float(data.get("strength", 1.0)) * 100.0, float(data.get("spin", 1.0)) * 100.0,
		float(data.get("size", 1.0)) * 100.0, float(data.get("spirit", 1.0)) * 100.0
	], 13, Color("#b9d8d1"))
	stats.position = Vector2(20, 244)
	stats.size = Vector2(290, 48)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	panel.add_child(stats)
	var cost: Dictionary = state.weapon_upgrade_cost(selected_weapon_id)
	var cost_text := "已满级" if level >= 5 else "强化消耗：%d 金币\n灵石 %d · 玄铁 %d" % [cost["gold"], cost["materials"]["灵石"], cost["materials"]["玄铁"]]
	var cost_label := _label(cost_text, 13, Color("#ffe3a2"))
	cost_label.position = Vector2(20, 310)
	cost_label.size = Vector2(290, 50)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cost_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	panel.add_child(cost_label)
	var equip := _button("已装备" if state.weapon_type == selected_weapon_id else "装备此法宝", Vector2(20, 390), Vector2(290, 48))
	equip.disabled = state.weapon_type == selected_weapon_id
	equip.pressed.connect(_select_weapon.bind(selected_weapon_id))
	panel.add_child(equip)
	var upgrade := _button("已满级" if level >= 5 else "强化 1 级", Vector2(20, 454), Vector2(290, 48))
	upgrade.disabled = level >= 5
	upgrade.pressed.connect(_upgrade_weapon_by_id.bind(selected_weapon_id))
	panel.add_child(upgrade)
	var hint := _label("升级可提高法宝基础效果，\n专属效果随等级增强。", 12, Color("#9db7c3"))
	hint.position = Vector2(20, 520)
	hint.size = Vector2(290, 44)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	panel.add_child(hint)

func _talent_categories() -> Dictionary:
	return {
		"生存": ["vitality", "damage_reduction", "lifesteal", "dash_extra", "dash_cooldown", "move_speed", "chest_luck", "pickup_range", "level_heal"],
		"剑道": ["orbit_strength", "blade_strength", "blade_size", "initial_orbit", "crit_chance", "crit_damage", "boss_damage", "rune_mark", "scabbard_cap"],
		"灵能": ["spirit_stone", "gold_gain", "xp_gain", "initial_spirit", "orbit_spin", "orbit_gift", "sword_drop", "spirit_extra"]
	}

func _talent_category_color(category: String) -> Color:
	match category:
		"生存":
			return Color("#7fe29a")
		"剑道":
			return Color("#ffb06a")
		_:
			return Color("#8fd8ff")

func _talent_node_style(color: Color, active: bool, selected: bool) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color.darkened(0.72) if not active else color.darkened(0.38)
	style.corner_radius_top_left = 18
	style.corner_radius_top_right = 18
	style.corner_radius_bottom_left = 18
	style.corner_radius_bottom_right = 18
	style.border_width_left = 2
	style.border_width_top = 2
	style.border_width_right = 2
	style.border_width_bottom = 2
	style.border_color = Color("#ffd478") if selected else (color if active else Color(0.35, 0.42, 0.44))
	return style

func _add_talent_line(parent: Control, from: Vector2, to: Vector2, color: Color) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 2.0
	line.default_color = Color(color, 0.30)
	line.z_index = 0
	parent.add_child(line)

func _build_talent_web() -> void:
	var web := Control.new()
	web.position = Vector2(20, 125)
	web.size = Vector2(760, 600)
	dialog.add_child(web)
	var center := Vector2(380, 250)
	var categories := _talent_categories()
	var angles := {"生存": 210.0, "剑道": 330.0, "灵能": 90.0}
	var positions: Dictionary = {}
	for category_name in categories.keys():
		var ids: Array = categories[category_name]
		var base_angle: float = deg_to_rad(float(angles[category_name]))
		for i in ids.size():
			var angle: float = base_angle + (float(i) - 3.0) * 0.055
			var distance: float = 70.0 + float(i) * 32.0
			positions[str(ids[i])] = center + Vector2.RIGHT.rotated(angle) * distance
	for category_name in categories.keys():
		var ids: Array = categories[category_name]
		var color := _talent_category_color(str(category_name))
		_add_talent_line(web, center, positions[str(ids[0])], color)
		for i in range(1, ids.size()):
			_add_talent_line(web, positions[str(ids[i - 1])], positions[str(ids[i])], color)
	var category_names: Array = categories.keys()
	for i in range(1, 7):
		if i % 2 == 1:
			continue
		for c in range(category_names.size()):
			var a: Array = categories[category_names[c]]
			var b: Array = categories[category_names[(c + 1) % category_names.size()]]
			_add_talent_line(web, positions[str(a[i])], positions[str(b[i])], Color("#d7c29a"))
	var core := _label("天赋\n核心", 11, Color("#ffe3a2"))
	core.position = center - Vector2(30, 28)
	core.size = Vector2(60, 46)
	core.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	web.add_child(core)
	var legend := _label("生 = 生存    剑 = 剑道    灵 = 灵能", 11, Color("#b9d8d1"))
	legend.position = Vector2(500, 574)
	legend.size = Vector2(250, 20)
	web.add_child(legend)
	for talent_id in positions.keys():
		var id := str(talent_id)
		var data: Dictionary = state.talent_by_id(id)
		var level: int = state.talent_level(id)
		var category := ""
		for category_key in categories.keys():
			if categories[category_key].has(id):
				category = str(category_key)
				break
		var color := _talent_category_color(category)
		var node := Button.new()
		node.position = positions[id] - Vector2(17, 17)
		node.size = Vector2(34, 34)
		node.text = "生" if category == "生存" else ("剑" if category == "剑道" else "灵")
		node.tooltip_text = "%s Lv.%d/5" % [data.get("name", id), level]
		node.add_theme_font_override("font", ui_font)
		node.add_theme_font_size_override("font_size", 14)
		node.add_theme_color_override("font_color", Color("#f3f6ef"))
		node.add_theme_color_override("font_hover_color", Color.WHITE)
		node.add_theme_stylebox_override("normal", _talent_node_style(color, level > 0, id == selected_talent_id))
		node.add_theme_stylebox_override("hover", _talent_node_style(color, level > 0, true))
		node.add_theme_stylebox_override("pressed", _talent_node_style(color, level > 0, true))
		node.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		node.pressed.connect(_select_talent_node.bind(id))
		web.add_child(node)
		var level_label := _label("Lv.%d" % level, 9, Color("#d9e8dd"))
		level_label.position = positions[id] + Vector2(-20, 17)
		level_label.size = Vector2(40, 14)
		level_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		web.add_child(level_label)

func _build_talent_detail() -> void:
	var panel := Panel.new()
	panel.theme = WOOD_THEME
	panel.position = Vector2(800, 125)
	panel.size = Vector2(330, 600)
	dialog.add_child(panel)
	var data: Dictionary = state.talent_by_id(selected_talent_id)
	var level: int = state.talent_level(selected_talent_id)
	var category := ""
	for category_key in _talent_categories().keys():
		if _talent_categories()[category_key].has(selected_talent_id):
			category = str(category_key)
			break
	var color := _talent_category_color(category)
	var name_label := _label(str(data.get("name", selected_talent_id)), 24, color)
	name_label.position = Vector2(20, 18)
	name_label.size = Vector2(290, 34)
	panel.add_child(name_label)
	var info := _label("%s系 · Lv.%d/5" % [category, level], 14, Color("#c9d8d2"))
	info.position = Vector2(20, 54)
	info.size = Vector2(290, 22)
	panel.add_child(info)
	var desc := _label("每层效果\n%s" % str(data.get("desc", "")), 15, Color("#eef5ea"))
	desc.position = Vector2(20, 90)
	desc.size = Vector2(290, 130)
	desc.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	panel.add_child(desc)
	var cost: int = int(state.talent_cost(selected_talent_id))
	var cost_label := _label("下一层消耗：灵石 %d" % cost, 14, Color("#ffe3a2"))
	cost_label.position = Vector2(20, 238)
	cost_label.size = Vector2(290, 22)
	panel.add_child(cost_label)
	var layer_label := _label("当前累计：%d / 5 层" % level, 14, Color("#b9d8d1"))
	layer_label.position = Vector2(20, 270)
	layer_label.size = Vector2(290, 22)
	panel.add_child(layer_label)
	var next_label := _label("激活后提升 1 层，永久生效。", 13, Color("#9db7c3"))
	next_label.position = Vector2(20, 304)
	next_label.size = Vector2(290, 40)
	next_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	panel.add_child(next_label)
	var activate := _button("已满层" if level >= 5 else "激活 1 层", Vector2(20, 380), Vector2(290, 50))
	activate.disabled = level >= 5
	activate.add_theme_font_size_override("font_size", 18)
	activate.pressed.connect(_activate_talent.bind(selected_talent_id))
	panel.add_child(activate)
	var reset_hint := _label("蛛网节点越亮，代表当前层数越高", 12, Color("#829b9b"))
	reset_hint.position = Vector2(20, 474)
	reset_hint.size = Vector2(290, 36)
	reset_hint.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	panel.add_child(reset_hint)

func _select_talent_node(id: String) -> void:
	selected_talent_id = id
	_open_shop("character")

func _activate_talent(id: String) -> void:
	if state.activate_talent(id):
		_show_toast("天赋提升 1 层")
	else:
		_show_toast("灵石不足，或该天赋已满层")
	_open_shop("character")
	_update_resources()

func _reset_talents() -> void:
	if state.reset_talents():
		_show_toast("天赋已重置")
	else:
		_show_toast("金币不足")
	_open_shop("character")
	_update_resources()

func _upgrade_character() -> void:
	if state.upgrade_character():
		_show_toast("角色等级提升")
	else:
		_show_toast("金币或材料不足")
	_open_shop("character")
	_update_resources()

func _craft_revive_pill() -> void:
	if state.craft_revive_pill():
		_show_toast("炼制成功，还魂丹自动携带")
	else:
		_show_toast("金币或材料不足")
	_open_shop("alchemy")
	_update_resources()

func _craft_pill() -> void:
	if state.craft_pill():
		_show_toast("炼制成功，获得一枚丹药")
	else:
		_show_toast("金币或材料不足")
	_open_shop("alchemy")
	_update_resources()

func _use_pill() -> void:
	if state.use_pill():
		_show_toast("破境成功：%s" % state.realm_name())
	else:
		_show_toast("没有丹药")
	_open_shop("alchemy")
	_update_resources()

func _start_dungeon_direct() -> void:
	enter_dungeon.emit()

func _enter_dungeon() -> void:
	_close_dialog()
	enter_dungeon.emit()

extends Control

signal enter_dungeon
signal return_to_menu

const CITY_BG := preload("res://assets/ui/city_background.png")
const HERO_TEXTURE := preload("res://assets/player/hero.png")
const WOOD_THEME := preload("res://addons/pixel_ui/themes/wood.tres")
const ICON_IRON := preload("res://addons/pixel_ui/icons/sword.png")
const ICON_GEM := preload("res://addons/pixel_ui/icons/gem.png")
const ICON_POTION := preload("res://addons/pixel_ui/icons/potion.png")
const ICON_COIN := preload("res://addons/pixel_ui/icons/coin.png")

var state: Node
var ui_font: SystemFont
var portal_button: Button
var talent_scroll: ScrollContainer
var talent_scroll_memory := 0
var city_bag_counts: Array[Label] = []
var city_bag_gold: Label
var dialog: Panel
var toast_label: Label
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
	aura.position = Vector2(714, 455)
	aura.size = Vector2(160, 24)
	aura.color = Color(0.35, 0.8, 1.0, 0.10)
	aura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(aura)
	var hero := TextureRect.new()
	hero.texture = HERO_TEXTURE
	hero.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hero.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hero.position = Vector2(714, 300)
	hero.size = Vector2(160, 160)
	hero.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hero)
	var bob := create_tween().set_loops()
	bob.tween_property(hero, "position:y", 296.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	bob.tween_property(hero, "position:y", 304.0, 0.9).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var hero_hint := _label("城主", 14, Color("#d7edf2"))
	hero_hint.position = Vector2(749, 478)
	hero_hint.size = Vector2(90, 20)
	hero_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(hero_hint)
	# facility buttons on the right
	var menu_title := _label("城中设施", 22, Color("#ffe3a2"))
	menu_title.position = Vector2(54, 188)
	menu_title.size = Vector2(260, 32)
	add_child(menu_title)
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
		portal_button.text = "历练之门 · 五小关一大关"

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

func _open_shop(id: String) -> void:
	_close_dialog()
	dialog = Panel.new()
	dialog.theme = WOOD_THEME
	dialog.position = Vector2(430, 156)
	dialog.size = Vector2(740, 590)
	add_child(dialog)
	var shade := ColorRect.new()
	shade.color = Color("#071014f5")
	shade.position = Vector2(8, 8)
	shade.size = Vector2(724, 574)
	dialog.add_child(shade)
	var title := _label("", 28, Color("#ffe3a2"))
	title.position = Vector2(30, 22)
	title.size = Vector2(680, 40)
	dialog.add_child(title)
	var content := _label("", 17, Color("#dbe8d6"))
	content.position = Vector2(30, 82)
	content.size = Vector2(680, 250)
	content.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	dialog.add_child(content)
	var close := _button("离开", Vector2(560, 514), Vector2(140, 44))
	close.pressed.connect(_close_dialog)
	dialog.add_child(close)
	if id == "weapon":
		title.text = "法宝 · 六器"
		content.text = "选择一把兵器并强化。兵器外观随选择变化，等级永久保留。\n当前：%s  Lv.%d  ·  %s" % [
			state.weapon_name(), state.weapon_level, str(state.weapon_data()["desc"])
		]
		content.size = Vector2(680, 80)
		var y := 196
		for wid in state.weapon_order():
			var data: Dictionary = state.weapon_by_id(wid)
			var level: int = int(state.weapon_levels.get(wid, 1))
			var selected: bool = state.weapon_type == wid
			var equip := _button("%s%s  Lv.%d/5  ·  %s" % ["◆ " if selected else "", data["name"], level, data["desc"]], Vector2(40, y), Vector2(430, 38))
			equip.add_theme_font_size_override("font_size", 12)
			if selected:
				equip.modulate = Color(1.0, 0.92, 0.55)
			equip.pressed.connect(_select_weapon.bind(wid))
			dialog.add_child(equip)
			var cost: Dictionary = state.weapon_upgrade_cost(wid)
			var upgrade_text := "已满级" if level >= 5 else "强化 %dG·灵石%d·玄铁%d" % [cost["gold"], cost["materials"]["灵石"], cost["materials"]["玄铁"]]
			var upgrade := _button(upgrade_text, Vector2(480, y), Vector2(200, 38))
			upgrade.add_theme_font_size_override("font_size", 10)
			upgrade.disabled = level >= 5
			upgrade.pressed.connect(_upgrade_weapon_by_id.bind(wid))
			dialog.add_child(upgrade)
			y += 44
	elif id == "character":
		title.text = "角色 · 天赋"
		content.text = "消耗灵石激活永久天赋，每个天赋最多 5 层。\n灵石：%d    已投入层数：%d / %d\n重置全部天赋需要 1000 金币。滚轮查看更多。" % [
			int(state.material_bag.get("灵石", 0)), state.talent_count(), state.talent_order().size() * 5
		]
		content.size = Vector2(680, 90)
		var scroll := ScrollContainer.new()
		scroll.position = Vector2(30, 178)
		scroll.size = Vector2(680, 300)
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_ALWAYS
		talent_scroll = scroll
		dialog.add_child(scroll)
		var list := VBoxContainer.new()
		list.custom_minimum_size = Vector2(650, 0)
		list.add_theme_constant_override("separation", 4)
		scroll.add_child(list)
		for tid in state.talent_order():
			var data: Dictionary = state.talent_by_id(tid)
			var level: int = state.talent_level(tid)
			var active: bool = level > 0
			var cost: int = state.talent_cost(tid)
			var text := "%s  Lv.%d/5  ·  %s（每层）  ·  灵石 %d" % [data["name"], level, data["desc"], cost]
			if level >= 5:
				text += "  [满层]"
			var b := _button(text, Vector2.ZERO, Vector2(640, 34))
			b.custom_minimum_size = Vector2(640, 34)
			b.add_theme_font_size_override("font_size", 12)
			b.disabled = level >= 5
			if active:
				b.modulate = Color(0.7, 1.0, 0.75)
			b.pressed.connect(_activate_talent.bind(tid))
			list.add_child(b)
		scroll.scroll_vertical = talent_scroll_memory
		var reset := _button("重置全部天赋（1000 金币）", Vector2(30, 500), Vector2(360, 40))
		reset.pressed.connect(_reset_talents)
		dialog.add_child(reset)
		var up := _button("▲", Vector2(400, 500), Vector2(70, 40))
		up.pressed.connect(_scroll_talent_list.bind(scroll, -300))
		dialog.add_child(up)
		var down := _button("▼", Vector2(478, 500), Vector2(70, 40))
		down.pressed.connect(_scroll_talent_list.bind(scroll, 300))
		dialog.add_child(down)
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
		title.text = "炼药 · 破境丹"
		content.text = "丹药：%d 枚\n当前境界：%s\n\n炼制需要金币与妖丹、灵石。\n服用一枚丹药可直接提升一个境界。\n\n炼制消耗：金币 %d，%s" % [
			state.pills, state.realm_name(), state.pill_cost()["gold"], _material_text(state.pill_cost()["materials"])
		]
		var craft := _button("炼制丹药", Vector2(40, 350), Vector2(240, 48))
		craft.pressed.connect(_craft_pill)
		dialog.add_child(craft)
		var use := _button("服用丹药", Vector2(320, 350), Vector2(200, 48))
		use.pressed.connect(_use_pill)
		dialog.add_child(use)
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

func _scroll_talent_list(scroll: ScrollContainer, amount: int) -> void:
	if is_instance_valid(scroll):
		scroll.scroll_vertical = maxi(0, scroll.scroll_vertical + amount)

func _activate_talent(id: String) -> void:
	if is_instance_valid(talent_scroll):
		talent_scroll_memory = talent_scroll.scroll_vertical
	if state.activate_talent(id):
		_show_toast("天赋提升 1 层")
	else:
		_show_toast("灵石不足，或该天赋已满层")
	_open_shop("character")
	_update_resources()

func _reset_talents() -> void:
	if state.reset_talents():
		_show_toast("天赋已重置")
		talent_scroll_memory = 0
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

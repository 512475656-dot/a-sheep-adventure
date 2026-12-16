extends Node

const SAVE_PATH := "user://ember_city_save.json"
const WEAPON_ORDER := ["treasure", "wind", "dragon", "fire", "poison", "thunder"]
const MATERIAL_ORDER := ["玄铁", "灵石", "妖丹"]
const MATERIAL_COLORS := {
	"玄铁": Color("#aeb8c2"), "灵石": Color("#8fd8ff"), "妖丹": Color("#ff8e6b")
}
const EQUIPMENT_ORDER := ["flying_sword", "guardian", "armor", "pants", "shoes"]
const EQUIPMENT_NAMES := {
	"flying_sword": "飞剑法宝", "guardian": "护体法宝", "armor": "衣服护甲",
	"pants": "裤子", "shoes": "鞋子"
}
const REALMS := ["炼气", "筑基", "金丹", "元婴", "化神", "炼虚", "合体", "大乘"]
const TALENT_RESET_COST := 10
const TALENT_ORDER := [
	"dash_extra", "vitality", "sword_drop", "orbit_strength", "boss_damage",
	"spirit_stone", "move_speed", "orbit_spin", "initial_orbit", "initial_spirit",
	"gold_gain", "xp_gain", "crit_chance", "crit_damage", "blade_strength",
	"lifesteal", "dash_cooldown", "blade_size", "damage_reduction", "chest_luck", "orbit_gift",
	"spirit_extra", "pickup_range", "level_heal", "rune_mark", "scabbard_cap", "revive"
]
const TALENTS := {
	"dash_extra": {"name": "幻影步", "desc": "局内冲刺次数 +1，最多 2 层（共 +2 次冲刺）", "cost": 4},
	"vitality": {"name": "厚土身", "desc": "生命上限 +20%", "cost": 4},
	"sword_drop": {"name": "御剑机缘", "desc": "紫色天赋出现概率 +3%", "cost": 5},
	"orbit_strength": {"name": "护体真意", "desc": "绕剑强度 +12%", "cost": 6},
	"boss_damage": {"name": "屠戮", "desc": "对 BOSS 伤害 +15%", "cost": 8},
	"spirit_stone": {"name": "灵石亲和", "desc": "灵石掉落概率 +5%", "cost": 6},
	"move_speed": {"name": "踏云", "desc": "移动速度 +5%", "cost": 4},
	"orbit_spin": {"name": "疾旋", "desc": "绕剑旋转速度 +10%", "cost": 5},
	"initial_orbit": {"name": "起手剑", "desc": "初始绕剑 +1", "cost": 6},
	"initial_spirit": {"name": "起手飞剑", "desc": "初始追踪飞剑 +1", "cost": 8},
	"gold_gain": {"name": "聚财", "desc": "金币获取 +20%", "cost": 5},
	"xp_gain": {"name": "悟性", "desc": "蓝色天赋出现概率 +3%", "cost": 5},
	"crit_chance": {"name": "锋锐", "desc": "暴击率 +5%", "cost": 7},
	"crit_damage": {"name": "破军", "desc": "暴击伤害 +20%", "cost": 7},
	"blade_strength": {"name": "御剑术", "desc": "追踪飞剑数量 +1", "cost": 6},
	"scabbard_cap": {"name": "剑匣扩容", "desc": "剑匣容量 +8/层，最高 50 把", "cost": 9},
	"revive": {"name": "涅槃", "desc": "局内死亡时消耗 1 层原地复活，每层可复活 1 次", "cost": 12},
	"lifesteal": {"name": "虹吸", "desc": "生命汲取 +2%", "cost": 10},
	"dash_cooldown": {"name": "轻身", "desc": "冲刺充能恢复速度 +20%~80%（每层递增）", "cost": 7},
	"blade_size": {"name": "剑术", "desc": "绕剑伤害 +1%", "cost": 8},
	"damage_reduction": {"name": "护体", "desc": "受到伤害 -8%", "cost": 10},
	"chest_luck": {"name": "寻宝", "desc": "开局宝箱数量 +1", "cost": 7},
	"orbit_gift": {"name": "天选之人", "desc": "金色天赋出现概率 +3%", "cost": 8},
	"spirit_extra": {"name": "万剑归宗", "desc": "初始追踪飞剑 +1", "cost": 9},
	"pickup_range": {"name": "纳物", "desc": "自动拾取范围 +1 米", "cost": 5},
	"level_heal": {"name": "回春", "desc": "进入下一关回复 2 点生命", "cost": 7},
	"rune_mark": {"name": "符文刻印", "desc": "符文法术球标记目标 5 秒；每层使绕剑/飞剑对其伤害 +10%", "cost": 8}
}
const WEAPONS := {
	"treasure": {"name": "多宝", "skin": "default", "color": Color("#ffd36b"), "desc": "灵石掉落 +20%；每层妖丹/玄铁掉落 +2%", "strength": 0.95, "spin": 1.00, "size": 1.00, "spirit": 1.00},
	"wind": {"name": "风剑", "skin": "wind", "color": Color("#7fe6b0"), "desc": "每层绕剑转速 +20%", "strength": 0.95, "spin": 1.15, "size": 0.90, "spirit": 0.95},
	"dragon": {"name": "青龙刀", "skin": "dragon", "color": Color("#5fe0b0"), "desc": "绕剑基础生命值翻倍", "strength": 1.05, "spin": 0.85, "size": 1.15, "spirit": 0.90},
	"fire": {"name": "火剑", "skin": "fire", "color": Color("#ff7048"), "desc": "命中附加火焰；对有火焰目标每层暴击+1%、伤害+30%", "strength": 1.00, "spin": 1.00, "size": 1.00, "spirit": 1.00},
	"poison": {"name": "毒剑", "skin": "poison", "color": Color("#8ee36b"), "desc": "绕剑和追剑使敌人中毒 5 秒", "strength": 1.00, "spin": 0.95, "size": 1.00, "spirit": 0.90},
	"thunder": {"name": "雷剑", "skin": "thunder", "color": Color("#7fd8ff"), "desc": "每层追踪剑弹射 +1 次", "strength": 0.95, "spin": 1.10, "size": 0.95, "spirit": 1.05}
}

var gold := 120
var materials := 5
var material_bag := {}
var weapon_type := "treasure"
var blade_skin := "default"
var weapon_level := 1
var weapon_levels := {}
var tech_end_time := 0.0
var equipment := {}
var character_level := 1
var realm := 0
var pills := 0
var revive_pills := 0
var dungeon_stage := 1
var talents := {}
var outside_skin := "male"
var inside_skin := "male"

func _ready() -> void:
	_ensure_defaults()
	load_state()
	tick()

func _ensure_defaults() -> void:
	if material_bag.is_empty():
		for key in MATERIAL_ORDER:
			material_bag[key] = 0
		material_bag["玄铁"] = 5
		material_bag["灵石"] = 8
		material_bag["妖丹"] = 2
		sync_material_total()
	if equipment.is_empty():
		for key in EQUIPMENT_ORDER:
			equipment[key] = 1
	if weapon_levels.is_empty():
		for key in WEAPON_ORDER:
			weapon_levels[key] = 1

func weapon_data() -> Dictionary:
	return WEAPONS.get(weapon_type, WEAPONS["treasure"])

func weapon_order() -> Array:
	return WEAPON_ORDER.duplicate()

func weapon_by_id(id: String) -> Dictionary:
	return WEAPONS.get(id, WEAPONS["treasure"])

func weapon_name() -> String:
	return str(weapon_data()["name"])

func weapon_color() -> Color:
	return weapon_data()["color"]

func total_materials() -> int:
	var total := 0
	for key in MATERIAL_ORDER:
		total += int(material_bag.get(key, 0))
	return total

func sync_material_total() -> void:
	materials = total_materials()

func upgrade_cost() -> Dictionary:
	return {"gold": 40 + weapon_level * 20, "materials": 3 + weapon_level * 2}

func is_tech_upgrading() -> bool:
	return tech_end_time > 0.0

func tech_remaining() -> int:
	if tech_end_time <= 0.0:
		return 0
	return maxi(0, int(ceil(tech_end_time - Time.get_unix_time_from_system())))

func tech_remaining_text() -> String:
	if not is_tech_upgrading():
		return "可研究"
	var sec := tech_remaining()
	return "%02d:%02d:%02d" % [sec / 3600, (sec % 3600) / 60, sec % 60]

func tick() -> bool:
	var now := Time.get_unix_time_from_system()
	var changed := false
	if tech_end_time > 0.0 and now >= tech_end_time:
		weapon_level += 1
		tech_end_time = 0.0
		changed = true
	if changed:
		save_state()
	return changed

func weapon_upgrade_cost(id: String) -> Dictionary:
	var lv := int(weapon_levels.get(id, 1))
	return {"gold": 50 + lv * 25, "materials": {"灵石": 1 + lv / 2, "玄铁": 1 + lv / 2}}

func upgrade_weapon(id: String) -> bool:
	if not WEAPONS.has(id) or int(weapon_levels.get(id, 1)) >= 5:
		return false
	var cost := weapon_upgrade_cost(id)
	if not _pay(cost):
		return false
	weapon_levels[id] = int(weapon_levels.get(id, 1)) + 1
	if weapon_type == id:
		weapon_level = int(weapon_levels[id])
	save_state()
	return true

func select_weapon(id: String) -> bool:
	if not WEAPONS.has(id):
		return false
	weapon_type = id
	weapon_level = int(weapon_levels.get(id, 1))
	blade_skin = str(WEAPONS[id]["skin"])
	save_state()
	return true

func select_blade_skin(id: String) -> bool:
	if not id in ["default", "flame", "wind", "thunder"]:
		return false
	blade_skin = id
	save_state()
	return true

func spend_total_materials(amount: int) -> bool:
	amount = maxi(0, amount)
	if total_materials() < amount:
		return false
	var left := amount
	for key in MATERIAL_ORDER:
		var take: int = mini(left, int(material_bag.get(key, 0)))
		material_bag[key] = int(material_bag.get(key, 0)) - take
		left -= take
		if left <= 0:
			break
	sync_material_total()
	return true

func _can_pay(cost: Dictionary) -> bool:
	if gold < int(cost.get("gold", 0)):
		return false
	var need: Dictionary = cost.get("materials", {})
	for key in need.keys():
		if int(material_bag.get(key, 0)) < int(need[key]):
			return false
	return true

func _pay(cost: Dictionary) -> bool:
	if not _can_pay(cost):
		return false
	gold -= int(cost.get("gold", 0))
	var need: Dictionary = cost.get("materials", {})
	for key in need.keys():
		material_bag[key] = int(material_bag.get(key, 0)) - int(need[key])
	sync_material_total()
	return true

func start_weapon_upgrade() -> bool:
	if is_tech_upgrading():
		return false
	var cost := upgrade_cost()
	if gold < int(cost["gold"]) or not spend_total_materials(int(cost["materials"])):
		return false
	gold -= int(cost["gold"])
	tech_end_time = Time.get_unix_time_from_system() + 3600.0
	save_state()
	return true

func equipment_order() -> Array:
	return EQUIPMENT_ORDER.duplicate()

func talent_order() -> Array:
	return TALENT_ORDER.duplicate()

func talent_by_id(id: String) -> Dictionary:
	return TALENTS.get(id, {})

# Per-talent layer caps; anything not listed caps at 5.
# 幻影步 (dash_extra) is limited to 2 layers => +2 dash charges, the rest of the
# pool comes from the in-run 连续冲刺 talent.
const TALENT_MAX_LEVEL := {"dash_extra": 2}

func talent_max_level(id: String) -> int:
	return int(TALENT_MAX_LEVEL.get(id, 5))

func talent_capacity() -> int:
	var total := 0
	for key in TALENT_ORDER:
		total += talent_max_level(key)
	return total

func talent_level(id: String) -> int:
	return clampi(int(talents.get(id, 0)), 0, talent_max_level(id))

func talent_active(id: String) -> bool:
	return talent_level(id) > 0

func talent_cost(id: String) -> int:
	if not TALENTS.has(id):
		return 0
	return int(TALENTS[id]["cost"]) + talent_level(id) * 2

func talent_count() -> int:
	var total := 0
	for key in TALENT_ORDER:
		total += talent_level(key)
	return total

func activate_talent(id: String) -> bool:
	if not TALENTS.has(id) or talent_level(id) >= talent_max_level(id):
		return false
	var cost := talent_cost(id)
	if int(material_bag.get("灵石", 0)) < cost:
		return false
	material_bag["灵石"] = int(material_bag["灵石"]) - cost
	sync_material_total()
	talents[id] = talent_level(id) + 1
	save_state()
	return true

func reset_talents() -> bool:
	if gold < TALENT_RESET_COST:
		return false
	gold -= TALENT_RESET_COST
	talents.clear()
	save_state()
	return true

func equipment_name(slot: String) -> String:
	return str(EQUIPMENT_NAMES.get(slot, slot))

func equipment_cost(slot: String) -> Dictionary:
	var lv := int(equipment.get(slot, 1))
	match slot:
		"flying_sword":
			return {"gold": 50 + lv * 25, "materials": {"玄铁": 1 + lv, "灵石": 1 + lv / 2}}
		"guardian":
			return {"gold": 50 + lv * 25, "materials": {"玄铁": 1 + lv, "妖丹": 1 + lv / 2}}
		"armor":
			return {"gold": 40 + lv * 20, "materials": {"妖丹": 1 + lv, "灵石": 1 + lv / 2}}
		"pants":
			return {"gold": 40 + lv * 20, "materials": {"妖丹": 1 + lv, "灵石": 1 + lv / 2}}
		_:
			return {"gold": 40 + lv * 20, "materials": {"玄铁": 1 + lv, "灵石": 1 + lv / 2}}

func upgrade_equipment(slot: String) -> bool:
	if not equipment.has(slot):
		return false
	var cost := equipment_cost(slot)
	if not _pay(cost):
		return false
	equipment[slot] = int(equipment.get(slot, 1)) + 1
	save_state()
	return true

func character_cost() -> Dictionary:
	return {"gold": 60 + character_level * 30, "materials": {"妖丹": 1 + character_level / 2, "灵石": 1 + character_level}}

func upgrade_character() -> bool:
	var cost := character_cost()
	if not _pay(cost):
		return false
	character_level += 1
	save_state()
	return true

func pill_cost() -> Dictionary:
	return {"gold": 80 + realm * 25, "materials": {"妖丹": 2 + realm / 2, "灵石": 2 + realm / 2}}

func craft_pill() -> bool:
	var cost := pill_cost()
	if not _pay(cost):
		return false
	pills += 1
	save_state()
	return true

func use_pill() -> bool:
	if pills <= 0 or realm >= REALMS.size() - 1:
		return false
	pills -= 1
	realm += 1
	save_state()
	return true

func revive_pill_cost() -> Dictionary:
	return {"gold": 100, "materials": {"妖丹": 50, "灵石": 50}}

func craft_revive_pill() -> bool:
	if not _pay(revive_pill_cost()):
		return false
	revive_pills += 1
	save_state()
	return true

func consume_revive_pill() -> bool:
	if revive_pills <= 0:
		return false
	revive_pills -= 1
	save_state()
	return true

func realm_name() -> String:
	return REALMS[clampi(realm, 0, REALMS.size() - 1)]

func complete_stage() -> void:
	dungeon_stage += 1
	save_state()

func add_gold(amount: int) -> void:
	gold += maxi(0, amount)

func add_material(kind: String, amount: int) -> void:
	if not material_bag.has(kind):
		material_bag[kind] = 0
	material_bag[kind] = int(material_bag[kind]) + maxi(0, amount)
	sync_material_total()

func add_materials(amount: int) -> void:
	add_material("玄铁", amount)

func bank_run(bag: Dictionary, run_gold: int, ratio: float) -> void:
	gold += int(floor(run_gold * ratio))
	for key in MATERIAL_ORDER:
		var count := int(bag.get(key, 0))
		if count > 0:
			add_material(key, int(floor(count * ratio)))
	save_state()

func run_reward() -> void:
	gold += 180 + weapon_level * 20
	for key in MATERIAL_ORDER:
		add_material(key, 2 + weapon_level)
	save_state()

func stats() -> Dictionary:
	var data := weapon_data()
	var lv := float(weapon_level - 1)
	var guardian := float(int(equipment.get("guardian", 1)) - 1)
	var armor := float(int(equipment.get("armor", 1)) - 1)
	var pants := float(int(equipment.get("pants", 1)) - 1)
	var shoes := float(int(equipment.get("shoes", 1)) - 1)
	var flying := float(int(equipment.get("flying_sword", 1)) - 1)
	return {
		"strength": float(data["strength"]) * (1.0 + lv * 0.04 + guardian * 0.05 + realm * 0.05 + float(character_level - 1) * 0.02),
		"spin": float(data["spin"]) * (1.0 + lv * 0.015 + shoes * 0.015),
		"size": float(data["size"]) * (1.0 + lv * 0.02 + guardian * 0.02),
		"spirit": float(data["spirit"]) * (1.0 + lv * 0.03 + flying * 0.06 + realm * 0.04),
		"hp": float(character_level - 1) * 12.0 + armor * 14.0 + pants * 8.0 + float(realm) * 18.0,
		"speed": shoes * 7.0 + float(realm) * 6.0,
		"realm": realm
	}

func apply_to_player(player) -> void:
	var s := stats()
	player.orbit_speed *= float(s["spin"])
	player.blade_size_mult *= float(s["size"])
	player.spirit_damage_mult *= float(s["spirit"])
	player.blade_strength_max += float(s["strength"]) * 2.0
	player.max_hp += float(s["hp"])
	player.speed += float(s["speed"])
	player.scabbard_bonus = talent_level("scabbard_cap") * 8
	player.revive_charges = talent_level("revive")
	var vitality_lv := talent_level("vitality")
	var move_lv := talent_level("move_speed")
	var spin_lv := talent_level("orbit_spin")
	var crit_lv := talent_level("crit_chance")
	var crit_dmg_lv := talent_level("crit_damage")
	var strength_lv := talent_level("blade_strength")
	var leech_lv := talent_level("lifesteal")
	var size_lv := talent_level("blade_size")
	var dash_lv := talent_level("dash_extra")
	var dash_cd_lv := talent_level("dash_cooldown")
	var spirit_lv := talent_level("initial_spirit")
	var extra_spirit_lv := talent_level("spirit_extra")
	var pickup_lv := talent_level("pickup_range")
	var rune_lv := talent_level("rune_mark")
	var guard_lv := talent_level("damage_reduction")
	if vitality_lv > 0:
		player.max_hp *= 1.0 + 0.20 * float(vitality_lv)
	if move_lv > 0:
		player.speed *= 1.0 + 0.05 * float(move_lv)
	if spin_lv > 0:
		player.orbit_speed *= 1.0 + 0.10 * float(spin_lv)
	if crit_lv > 0:
		player.crit_chance = minf(1.0, player.crit_chance + 0.05 * float(crit_lv))
	if crit_dmg_lv > 0:
		player.crit_damage_mult += 0.20 * float(crit_dmg_lv)
	if strength_lv > 0:
		player.spirit_count += strength_lv
	if leech_lv > 0:
		player.lifesteal += 0.02 * float(leech_lv)
	if size_lv > 0:
		player.orbit_damage_mult *= 1.0 + 0.01 * float(size_lv)
	if dash_lv > 0:
		player.dash_extra_max = mini(5, player.dash_extra_max + dash_lv)
		player.dash_charges = player.get_dash_max_charges()
	if dash_cd_lv > 0:
		# Recharge speed +20% at layer 1 up to +80% at layer 5.
		var recharge_bonus := minf(0.80, 0.20 + 0.15 * float(dash_cd_lv - 1))
		player.dash_cd_mult *= 1.0 / (1.0 + recharge_bonus)
	if spirit_lv > 0:
		player.spirit_count += spirit_lv
	if extra_spirit_lv > 0:
		player.spirit_count += extra_spirit_lv
	if pickup_lv > 0:
		player.magnet_bonus_m += float(pickup_lv)
	if rune_lv > 0:
		player.rune_mark_enabled = true
		player.rune_mark_damage_bonus = 0.10 * float(rune_lv)
	if guard_lv > 0:
		player.damage_reduction = minf(0.70, player.damage_reduction + 0.08 * float(guard_lv))
	var wl := float(weapon_level - 1)
	player.weapon_id = weapon_type
	player.weapon_level = weapon_level
	player.weapon_poison = false
	player.weapon_fire = false
	player.fire_mark_crit_bonus = 0.0
	player.fire_mark_damage_bonus = 0.0
	player.spirit_bounces = 0
	match weapon_type:
		"wind":
			player.orbit_speed *= 1.0 + 0.20 * float(weapon_level)
		"dragon":
			player.blade_strength_max *= 2.0 + wl * 0.15
		"fire":
			player.weapon_fire = true
			player.fire_mark_crit_bonus = 0.01 * float(weapon_level)
			player.fire_mark_damage_bonus = 0.30 * float(weapon_level)
		"poison":
			player.weapon_poison = true
			player.weapon_poison_duration = 5.0 + wl * 0.5
		"thunder":
			player.spirit_bounces = mini(6, weapon_level)
	player.hp = player.max_hp
	for i in player.blade_strengths.size():
		player.blade_strengths[i] = player.blade_strength_max
	var orbit_lv := talent_level("initial_orbit")
	for i in orbit_lv:
		player.add_blade()
	player.set_orbit_weapon(str(weapon_data().get("skin", "default")))

func apply_to_game(game) -> void:
	game.blade_damage *= float(stats()["strength"])
	var wl := float(weapon_level - 1)
	game.weapon_id = weapon_type
	match weapon_type:
		"treasure":
			game.spirit_stone_bonus += 0.20 + wl * 0.03
			game.iron_drop_bonus += 0.02 * float(weapon_level)
			game.demon_drop_bonus += 0.02 * float(weapon_level)
	var orbit_strength_lv := talent_level("orbit_strength")
	var boss_lv := talent_level("boss_damage")
	var stone_lv := talent_level("spirit_stone")
	var gold_lv := talent_level("gold_gain")
	var chest_lv := talent_level("chest_luck")
	game.blade_damage *= 1.0 + 0.12 * float(orbit_strength_lv)
	game.boss_damage_mult = 1.0 + 0.15 * float(boss_lv)
	game.sword_drop_bonus = 0.0
	game.spirit_stone_bonus += 0.05 * float(stone_lv)
	game.gold_gain_mult = 1.0 + 0.20 * float(gold_lv)
	game.xp_gain_mult = 1.0
	game.chest_rate_mult = 0.80 if chest_lv > 0 else 1.0
	game.extra_chests = chest_lv

func save_state() -> void:
	var data := {
		"gold": gold, "materials": total_materials(), "material_bag": material_bag,
		"weapon_type": weapon_type, "weapon_level": weapon_level,
		"weapon_levels": weapon_levels, "blade_skin": blade_skin,
		"tech_end_time": tech_end_time, "equipment": equipment,
		"character_level": character_level, "realm": realm, "pills": pills,
		"revive_pills": revive_pills,
		"dungeon_stage": dungeon_stage, "talents": talents,
		"outside_skin": outside_skin, "inside_skin": inside_skin
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file:
		file.store_string(JSON.stringify(data))

func load_state() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	gold = int(parsed.get("gold", gold))
	var bag = parsed.get("material_bag", {})
	if typeof(bag) == TYPE_DICTIONARY:
		for key in MATERIAL_ORDER:
			material_bag[key] = int(bag.get(key, 0))
		if not bag.has("灵石") and bag.has("灵砂"):
			material_bag["灵石"] = int(bag.get("灵砂", 0))
	else:
		material_bag["玄铁"] = int(parsed.get("materials", materials))
	weapon_type = str(parsed.get("weapon_type", weapon_type))
	if weapon_type == "lightning":
		weapon_type = "thunder"
	elif weapon_type == "ricochet":
		weapon_type = "treasure"
	if not WEAPONS.has(weapon_type):
		weapon_type = "treasure"
	var saved_levels = parsed.get("weapon_levels", {})
	if typeof(saved_levels) == TYPE_DICTIONARY:
		for key in WEAPON_ORDER:
			weapon_levels[key] = clampi(int(saved_levels.get(key, weapon_levels.get(key, 1))), 1, 5)
	weapon_level = clampi(int(weapon_levels.get(weapon_type, parsed.get("weapon_level", 1))), 1, 5)
	weapon_levels[weapon_type] = weapon_level
	blade_skin = str(WEAPONS[weapon_type].get("skin", "default"))
	var eq = parsed.get("equipment", {})
	if typeof(eq) == TYPE_DICTIONARY:
		for key in EQUIPMENT_ORDER:
			equipment[key] = maxi(1, int(eq.get(key, equipment.get(key, 1))))
	else:
		equipment["guardian"] = maxi(1, int(parsed.get("armor_level", 1)))
	character_level = maxi(1, int(parsed.get("character_level", 1)))
	realm = maxi(0, int(parsed.get("realm", 0)))
	pills = maxi(0, int(parsed.get("pills", 0)))
	revive_pills = maxi(0, int(parsed.get("revive_pills", 0)))
	dungeon_stage = maxi(1, int(parsed.get("dungeon_stage", 1)))
	var saved_talents = parsed.get("talents", {})
	if typeof(saved_talents) == TYPE_DICTIONARY:
		for key in TALENT_ORDER:
			var value = saved_talents.get(key, 0)
			var level := 1 if typeof(value) == TYPE_BOOL and value else int(value)
			talents[key] = clampi(level, 0, talent_max_level(key))
	tech_end_time = float(parsed.get("tech_end_time", tech_end_time))
	outside_skin = str(parsed.get("outside_skin", outside_skin))
	if outside_skin not in ["male", "female"]:
		outside_skin = "male"
	inside_skin = str(parsed.get("inside_skin", inside_skin))
	if inside_skin not in ["male", "female"]:
		inside_skin = "male"
	sync_material_total()

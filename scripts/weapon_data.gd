extends Resource
class_name WeaponData

enum WeaponType { MELEE, RANGED }

@export var id := ""
@export var display_name := ""
@export var weapon_type := WeaponType.MELEE
@export var icon_path := ""
@export var base_damage := 20.0
@export var attack_rate := 3.0
@export var range_value := 80.0
@export var arc_degrees := 100.0
@export var projectile_speed := 650.0
@export var knockback := 100.0
@export var tint := Color.WHITE

static func make_melee(weapon_id: String, name_value: String, icon: String, damage_value: float, rate: float, reach: float, arc: float, push: float, color: Color) -> WeaponData:
	var weapon := WeaponData.new()
	weapon.id = weapon_id
	weapon.display_name = name_value
	weapon.weapon_type = WeaponType.MELEE
	weapon.icon_path = icon
	weapon.base_damage = damage_value
	weapon.attack_rate = rate
	weapon.range_value = reach
	weapon.arc_degrees = arc
	weapon.knockback = push
	weapon.tint = color
	return weapon

static func make_ranged(weapon_id: String, name_value: String, icon: String, damage_value: float, rate: float, speed_value: float, color: Color) -> WeaponData:
	var weapon := WeaponData.new()
	weapon.id = weapon_id
	weapon.display_name = name_value
	weapon.weapon_type = WeaponType.RANGED
	weapon.icon_path = icon
	weapon.base_damage = damage_value
	weapon.attack_rate = rate
	weapon.projectile_speed = speed_value
	weapon.tint = color
	return weapon

extends EquippableDescriptor
class_name Weapon
signal ammo_requested

enum WEAPON_TYPE {MELEE, PISTOL, RIFLE, SHOTGUN}
enum AMMO_TYPE {NONE,LOW_CALIBER,MID_CALIBER,HIGH_CALIBER,CAL}
@export var ammo_type: AMMO_TYPE = AMMO_TYPE.NONE
@export var weapon_type: WEAPON_TYPE
@export var reload_time: float
@export var curr_bullets: int
@export var max_bullets: int
@export var ammo_reserve: Array[ItemDescriptor]
@export var mag_size: int
@export var bullet_per_reload: int = 0
@export var pellets_per_shot: int = 1
@export var pellet_spread_deg: float = 4.0
@export var recoil_kick: Vector2
@export var recoil_recovery_speed: float

const PROJECTILE_SCENE: PackedScene = preload("uid://bct0h10f6qq3m")

func can_reload() -> bool:
	return true

func get_reload_time(ap: AnimationPlayer) -> float:
	if reload_time > 0.0:
		return reload_time
	if is_instance_valid(ap) and ap.has_animation(&"reload"):
		return ap.get_animation(&"reload").length
	return 0.0

func create_projectile(host: Node3D) -> Projectile:
	if pellets_per_shot > 1:
		var shotgun_projectile: ShotgunProjectile = ShotgunProjectile.new()
		_attach_projectile(host, shotgun_projectile)
		shotgun_projectile.setup(pellets_per_shot, pellet_spread_deg, damage, weapon_range, knockback)
		return shotgun_projectile
	var projectile: Projectile = PROJECTILE_SCENE.instantiate()
	_attach_projectile(host, projectile)
	projectile.set_projectile(damage, weapon_range, knockback)
	return projectile

func _attach_projectile(host: Node3D, projectile: Projectile) -> void:
	if not is_instance_valid(host):
		return
	var muzzle: Node = host.find_child("Muzzle", true, false)
	if muzzle is Node3D:
		(muzzle as Node3D).add_child(projectile)
		projectile.global_position = (muzzle as Node3D).global_position
	else:
		host.add_child(projectile)

extends Node
class_name WeaponController

signal gun_fired(ammo: Weapon.AMMO_TYPE)
signal ammo_consumed(item: AmmoItemDescriptor)

var player: Player
var current_weapon: EquippableDescriptor
var reloading: bool = false
var swing_index: int = 0

@export var view_punch: ViewPunch

var weapon_node: Node3D
var weapon_ap: AnimationPlayer
var viewmodel_gun: ViewmodelGun
var weapon_muzzle: Node3D

var ammo_source: PlayerCarriedInventories
var push_enabled: bool = true

var _reload_token: int = 0
var _weapon_lowered: bool = false
var _lower_tween: Tween

@onready var fire_rate: Timer = %FireRate
@onready var gun_audio: AudioStreamPlayer = %AudioStreamPlayer3D
@onready var push_hitbox: Area3D = %PushHitbox
@onready var push_time: Timer = %pushTime
@onready var push_sound: AudioStreamPlayer = %push

const MUZZLE_FLASH = preload("uid://ctoelcfhcmm8g")


func _ready() -> void:
	player = owner as Player
	player.weapon_changed.connect(_on_weapon_changed)
	ammo_source = player.inventory


func get_reserve_ammo() -> int:
	var gun: Weapon = current_weapon as Weapon
	if gun == null or ammo_source == null:
		return 0
	return ammo_source.count_ammo(gun.ammo_type)


func _abort_operation() -> void:
	_reload_token += 1
	reloading = false


func _free_weapon() -> void:
	_abort_operation()
	for child in player.weapon_pivot.get_children():
		if child.name.begins_with("gun") or child == player.current_viewmodel:
			child.name = "gun_old"
			child.queue_free()
	player.current_viewmodel = null
	player.viewmodel_ap = null
	weapon_ap = null
	viewmodel_gun = null
	weapon_node = null
	if is_instance_valid(player.armsy):
		player.armsy.show()


func _on_weapon_changed(gun: EquippableDescriptor) -> void:
	_abort_operation()
	current_weapon = gun
	_weapon_lowered = false
	if _lower_tween != null and _lower_tween.is_running():
		_lower_tween.kill()
	player.ads_controller.aiming = false
	if gun == null:
		_free_weapon()
		if is_instance_valid(player.armsy):
			player.armsy.show()
		if player.arms_animator != null:
			player.arms_animator.play_base(&"idle")
		return
	if gun.viewmodel_model == null:
		push_error("%s: falta viewmodel_model" % gun.item_name)
		return

	_free_weapon()
	weapon_node = gun.viewmodel_model.instantiate()
	weapon_node.name = "gun"
	player.weapon_pivot.add_child(weapon_node)
	weapon_node.global_transform = player.weapon_pivot.global_transform
	if is_instance_valid(player.armsy):
		player.armsy.hide()
	player.current_viewmodel = weapon_node
	viewmodel_gun = weapon_node as ViewmodelGun
	if viewmodel_gun == null:
		var guns: Array[Node] = weapon_node.find_children("*", "ViewmodelGun", true, false)
		if not guns.is_empty():
			viewmodel_gun = guns[0] as ViewmodelGun
	weapon_ap = weapon_node.get_node_or_null("AnimationPlayer") as AnimationPlayer
	if weapon_ap == null:
		weapon_ap = weapon_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	player.viewmodel_ap = weapon_ap
	

	var muzzle_point: Variant = weapon_node.find_child("Muzzle", true)
	if muzzle_point:
		var muzzle_particle: Node = MUZZLE_FLASH.instantiate()
		muzzle_point.add_child(muzzle_particle)

	_play_viewmodel_anim(&"draw", true)
	var firearm: Weapon = gun as Weapon
	if firearm != null:
		firearm.ammo_requested.emit()
	await get_tree().process_frame
	_register_sight(weapon_node, weapon_ap)


func _register_sight(model: Node3D, ap: AnimationPlayer) -> void:
	if not is_instance_valid(model):
		return
	if viewmodel_gun != null and viewmodel_gun.sm_playback != null:
		if viewmodel_gun.sm_playback.is_playing() and viewmodel_gun.sm_playback.get_current_node() == &"draw":
			await viewmodel_gun.sm_playback.state_finished
	elif is_instance_valid(ap) and ap.is_playing():
		await ap.animation_finished
	if not is_instance_valid(model):
		return
	var aim_point: Node3D = model.find_child("aim_point", true, false) as Node3D
	if aim_point != null:
		player.ads_controller.set_sight(aim_point)

func _input(event: InputEvent) -> void:
	if not player.can_act():
		return
	if not event.is_action_pressed("punch"):
		return
	if push_time.time_left > 0.0:
		return
	if current_weapon == null:
		var tree: AnimationTree = player.animation_tree
		if tree != null:
			tree["parameters/punch/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE
	else:
		_play_viewmodel_anim(&"punch", true)
	push()
	push_time.start()


func _physics_process(_delta: float) -> void:
	pass


func attack() -> void:
	if not player.can_act() or current_weapon == null:
		return
	var gun: Weapon = current_weapon as Weapon
	if gun != null:
		shoot_firearm(gun)
		return
	var melee: Melee = current_weapon as Melee
	if melee != null:
		await swing_melee(melee)


func shoot() -> void:
	await attack()


func swing() -> void:
	await attack()


func shoot_firearm(gun: Weapon) -> void:
	if reloading:
		return
	if fire_rate.time_left != 0.0:
		return
	if gun.curr_bullets <= 0:
		return

	gun.curr_bullets -= 1
	fire_rate.start(gun.fire_rate)
	_play_viewmodel_anim(&"shoot", true)
	gun_fired.emit(gun.ammo_type)
	apply_recoil(gun)
	_spawn_firearm_projectile(gun)
	var muzzle: Node = get_tree().get_first_node_in_group("muzzle")
	if muzzle != null and muzzle.has_method("start_effect"):
		muzzle.start_effect()


func _spawn_firearm_projectile(gun: Weapon) -> void:
	if weapon_node == null:
		return
	var projectile: Projectile = gun.create_projectile(weapon_node)
	if projectile == null:
		return
	weapon_muzzle = null
	var muzzle: Node = weapon_node.find_child("Muzzle", true, false)
	if muzzle is Node3D:
		weapon_muzzle = muzzle as Node3D
		projectile.global_position = weapon_muzzle.global_position



func reload() -> void:
	
	var gun: Weapon = current_weapon as Weapon
	if gun == null:
		return
	if reloading:
		return
	if not player.can_perform(&"reload"):
		return
	if weapon_node == null or not weapon_node.is_visible_in_tree():
		return
	var missing: int = gun.mag_size - gun.curr_bullets
	if missing <= 0 or get_reserve_ammo() <= 0:
		_play_viewmodel_anim(&"idle")
		return
	var is_holding :bool = false
	_reload_token += 1
	var token: int = _reload_token
	reloading = true
	player.held_viewmodel_controller.vm_hide()
	if viewmodel_gun.one_hand and viewmodel_gun.can_one_hand:
		viewmodel_gun.stop_one_hand()
		is_holding = true
		
	_play_reload_animation(gun)
	while token == _reload_token and current_weapon == gun and is_instance_valid(weapon_node):
		var t: float = gun.get_reload_time(weapon_ap)
		if t <= 0.0:
			t = 1.0
		await get_tree().create_timer(t).timeout
		if token != _reload_token or current_weapon != gun:
			return
		missing = gun.mag_size - gun.curr_bullets
		if missing <= 0 or get_reserve_ammo() <= 0:
			break
		if gun.bullet_per_reload == 0:
			gun.curr_bullets += ammo_source.take_ammo(gun.ammo_type, missing)
			break
		var ammo_taken: int = ammo_source.take_ammo(gun.ammo_type, gun.bullet_per_reload)
		if ammo_taken <= 0:
			break
		gun.curr_bullets += ammo_taken
		if gun.curr_bullets >= gun.mag_size:
			break
		_play_reload_animation(gun)
		

	if token != _reload_token:
		return
	reloading = false
	_play_viewmodel_anim(&"idle")
	player.held_viewmodel_controller.vm_show()
	if is_holding:
		viewmodel_gun.play_one_hand()

func _play_reload_animation(gun: Weapon) -> void:
	_play_viewmodel_anim(&"reload", true)



func swing_melee(melee: Melee) -> void:
	if melee.swings.is_empty():
		return
	if fire_rate.time_left != 0.0:
		return
	if viewmodel_gun == null and not is_instance_valid(weapon_ap):
		return
	if is_viewmodel_swing_active():
		return

	if swing_index >= melee.swings.size():
		swing_index = 0
	var swing_data: SwingData = melee.swings[swing_index]
	swing_index += 1
	_play_viewmodel_anim(swing_data.animation, true)
	fire_rate.start(melee.fire_rate)

	await get_tree().create_timer(swing_data.hit_time).timeout
	if not is_instance_valid(self) or current_weapon != melee:
		return
	if view_punch != null:
		view_punch.punch(Vector2(swing_data.recoil_kick.x, swing_data.recoil_kick.y))
	_play_viewmodel_anim(&"idle")

	var hit: MeleeProjectile = MeleeProjectile.new()
	player.add_child(hit)
	hit.setup(melee, swing_data, player)


func update_inventory_ammo(item: Variant) -> void:
	await get_tree().process_frame
	if current_weapon == null or not is_instance_valid(player):
		return
	var descriptor: ItemDescriptor = null
	if item is EquippableDescriptor:
		descriptor = item as ItemDescriptor
	elif item is PickableItem:
		descriptor = (item as PickableItem).item_descriptor as ItemDescriptor
	else:
		return
	if descriptor == current_weapon:
		player.weapon_changed.emit(null)
		return
	var firearm: Weapon = current_weapon as Weapon
	if firearm != null:
		firearm.ammo_requested.emit()


func apply_recoil(gun: Weapon) -> void:
	if view_punch == null or gun == null:
		return
	var kick: Vector2 = gun.recoil_kick
	view_punch.punch(Vector2(kick.x, randf_range(-kick.y, kick.y)))


func push() -> void:
	push_sound.play()
	if current_weapon != null:
		await get_tree().create_timer(current_weapon.push_time).timeout
	if not push_enabled:
		return
	for c in push_hitbox.get_overlapping_bodies():
		if c is Zombie:
			c.push(c.global_position - player.global_position)




## Baja o sube el viewmodel del arma mientras hay otro viewmodel contextual activo.
## Si el asset no trae clips `lower`/`raise`, se desplaza el nodo en Y.
func set_lowered(lowered: bool) -> void:
	if _weapon_lowered == lowered:
		return
	_weapon_lowered = lowered
	if viewmodel_gun != null:
		viewmodel_gun.stop_one_hand()

		
	if lowered and player != null and player.ads_controller != null:
		player.ads_controller.aiming = false
	if _lower_tween != null and _lower_tween.is_running():
		_lower_tween.kill()
	var clip: StringName = &"lower" if lowered else &"raise"
	if is_instance_valid(weapon_ap) and weapon_ap.has_animation(clip):
		_play_viewmodel_anim(clip, true)
		if not lowered:
			await weapon_ap.animation_finished
			if not _weapon_lowered and is_instance_valid(self) and StringName(weapon_ap.current_animation) == &"raise":
				_play_viewmodel_anim(&"idle")
		return
	if weapon_node == null or not is_instance_valid(weapon_node):
		return
	_lower_tween = create_tween()
	_lower_tween.tween_property(weapon_node, "position:y", -0.35 if lowered else 0.0, 0.25)


func _play_viewmodel_anim(anim_name: StringName, restart: bool = false) -> void:

	if viewmodel_gun != null:
		viewmodel_gun.play_animation(anim_name, restart)
		return
	if not is_instance_valid(weapon_ap):
		return
	if not weapon_ap.has_animation(anim_name):
		return
	if not restart and weapon_ap.is_playing() and StringName(weapon_ap.current_animation) == anim_name:
		return


	weapon_ap.play(String(anim_name))


func is_viewmodel_anim_playing(anim_name: StringName) -> bool:
	if viewmodel_gun != null:
		if viewmodel_gun.sm_playback == null:
			return false
		return viewmodel_gun.sm_playback.is_playing() and viewmodel_gun.sm_playback.get_current_node() == anim_name
	if not is_instance_valid(weapon_ap):
		return false
	return weapon_ap.is_playing() and StringName(weapon_ap.current_animation) == anim_name


func is_viewmodel_swing_active() -> bool:
	return is_viewmodel_anim_playing(&"swing1") or is_viewmodel_anim_playing(&"swing2")


func play_grab_animation() -> void:
	var tree: Variant = player.animation_tree
	if tree != null:
		tree["parameters/grab/request"] = AnimationNodeOneShot.ONE_SHOT_REQUEST_FIRE

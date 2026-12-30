class_name HeldViewmodelController extends Node
## Dueño de los viewmodels independientes de ítems sostenidos (D-043).
## Crea un pivote propio bajo `weapon_pivot` para no colisionar con
## `WeaponController._free_weapon()` (que libera hijos cuyo nombre empieza por "gun").
## Mantiene un viewmodel por `HoldableDescriptor` mientras esté equipado y un
## viewmodel temporal por consumible mientras se está consumiendo; en ambos casos
## baja el arma del jugador durante la animación contextual y la vuelve a subir
## al terminar. Los viewmodels de linterna se ocultan temporalmente al consumir
## sin liberarse, y se destruyen al desequipar la linterna.

var player: Player
var pivot: Node3D

var _consume_vm: HeldViewmodel
var _consume_item: ItemInstance
var _lower_token: int = 0

var current_viewmodel : HeldViewmodel



func _ready() -> void:
	await get_parent().ready
	player = get_parent()
	if player == null or player.weapon_pivot == null:
		return
	pivot = Node3D.new()
	pivot.name = "HeldViewmodelsPivot"
	player.weapon_pivot.add_child(pivot)
	var hands: HandsModel = player.inventory.hands
	if hands != null:
		hands.changed.connect(_sync_holdables)
	player.weapon_changed.connect(_on_weapon_changed)
	call_deferred("_sync_holdables")


func get_holdable() -> HeldViewmodel:
	return current_viewmodel


func get_consumable_viewmodel() -> HeldViewmodel:
	return _consume_vm


func _on_weapon_changed(_gun: EquippableDescriptor) -> void:
	_sync_holdables()


func _sync_holdables() -> void:
	if player == null or player.inventory == null or pivot == null:
		return

	var hands: HandsModel = player.inventory.hands
	if hands.get_held(HandsModel.Hand.LEFT) != HoldableDescriptor:
		if hands.get_held(HandsModel.Hand.RIGHT) != HoldableDescriptor:
			if current_viewmodel:
				current_viewmodel.queue_free()
				if player.weapon_controller.viewmodel_gun:
					player.weapon_controller.viewmodel_gun.stop_one_hand()
	elif hands.get_held(HandsModel.Hand.RIGHT) != HoldableDescriptor:
		if hands.get_held(HandsModel.Hand.LEFT) != HoldableDescriptor:
			if current_viewmodel:
				current_viewmodel.queue_free()
				if player.weapon_controller.viewmodel_gun:
					player.weapon_controller.viewmodel_gun.stop_one_hand()
	if hands != null:
		for hand in [HandsModel.Hand.LEFT, HandsModel.Hand.RIGHT]:
			var held: ItemInstance = hands.get_held(hand)
			if held == null:
				continue
			var desc: HoldableDescriptor = held.descriptor as HoldableDescriptor
			if desc == null or desc is EquippableDescriptor or desc.viewmodel_scene == null:
				continue
			_spawn_holdable(held, held.descriptor as HoldableDescriptor)

	if current_viewmodel == null and _consume_vm == null:
		_release_weapon()


func _spawn_holdable(item: ItemInstance, descriptor: HoldableDescriptor) -> void:
	var vm: HeldViewmodel = descriptor.viewmodel_scene.instantiate()
	vm.name = "ItemViewmodel"
	
	pivot.add_child(vm)
	current_viewmodel = vm
	
	vm.setup(player)
	if _consume_vm != null:
		vm.queue_free()
		
		return
	if vm.has_animation(descriptor.draw_animation):
		_lower_weapon()
		var token: int = _lower_token
		vm.play_animation(descriptor.draw_animation)
		await vm.animation_finished

		if token != _lower_token or not is_instance_valid(vm) or current_viewmodel == null:
			return
		_release_weapon()
		
		vm.play_animation(descriptor.idle_animation, true)
	else:
		vm.play_animation(descriptor.idle_animation, true)
	if player.weapon_controller.viewmodel_gun:
		player.weapon_controller.viewmodel_gun.play_one_hand()
	if descriptor is FlashlightDescriptor:
		if not descriptor.toggled_light.is_connected(vm.light.set_enabled):
			descriptor.toggled_light.connect(vm.light.set_enabled)
			vm.light.set_enabled(descriptor.is_light_on)
		else:
			vm.light.set_enabled(descriptor.is_light_on)
func begin_consume(item: ItemInstance, duration: float) -> void:
	if is_instance_valid(_consume_vm):
		_consume_vm.queue_free()
	_consume_vm = null
	_consume_item = null

	if player == null or pivot == null or item == null:
		return
	var descriptor: ConsumableItemDescriptor = item.descriptor as ConsumableItemDescriptor
	if descriptor == null or descriptor.viewmodel_scene == null:
		return
	_lower_weapon()
	var vm: HeldViewmodel = HeldViewmodel.new()
	vm.name = "ConsumableViewmodel"
	pivot.add_child(vm)
	current_viewmodel = vm
	if not vm.setup(player):
		vm.queue_free()
		_release_weapon()
		return
	vm.position = descriptor.hand_offset
	vm.rotation = descriptor.hand_rot
	_consume_vm = vm
	_consume_item = item
	var clip: StringName = &""
	match descriptor.consume_type:
		ConsumableItemDescriptor.ConsumeType.EAT:
			clip = descriptor.eat_animation
		ConsumableItemDescriptor.ConsumeType.DRINK:
			clip = descriptor.drink_animation
		ConsumableItemDescriptor.ConsumeType.HEAL:
			clip = descriptor.heal_animation
	if not vm.has_animation(clip):
		clip = descriptor.draw_animation
	if vm.has_animation(clip):
		var length: float = vm.get_animation_length(clip)
		if length > 0.0 and duration > 0.0:
			vm.set_speed_scale(length / duration)
		vm.play_animation(clip)


func vm_hide() -> void:
	if current_viewmodel:
		current_viewmodel.animation_player.play_backwards("draw")

func vm_show() -> void:
	if current_viewmodel:
		current_viewmodel.animation_player.play("draw")

func end_consume() -> void:
	if is_instance_valid(_consume_vm):
		_consume_vm.queue_free()
	_consume_vm = null
	_consume_item = null

	_release_weapon()





func _lower_weapon() -> void:
	_lower_token += 1
	if player != null and player.weapon_controller != null:
		player.weapon_controller.set_lowered(true)


func _release_weapon() -> void:
	_lower_token += 1
	if player != null and player.weapon_controller != null:
		player.weapon_controller.set_lowered(false)

class_name FlashlightController extends Node
## Dueño exclusivo del toggle `L` y del LightComponent de la linterna sostenida.
## El viewmodel con el objeto modelado y el brazo izquierdo lo aporta
## `HeldViewmodelController` desde `FlashlightDescriptor.viewmodel_scene` (D-043);
## acá solo se enciende/apaga, se configura la luz y se descuenta la batería.

var player: Player

var _light: LightComponent
var _item: ItemInstance
var _on: bool = false


func setup(p_player: Player) -> void:
	player = p_player
	if player == null:
		return
	var hands: HandsModel = player.inventory.hands
	if hands != null:
		hands.changed.connect(_on_hands_changed)
	call_deferred("_refresh")


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not player.can_act():
		return
	if event.is_action_pressed("toggle_flashlight"):
		get_viewport().set_input_as_handled()
		toggle_flashlight()


func toggle_flashlight() -> bool:
	if not is_instance_valid(_light):
		_refresh()
		return false

	
	var held: ItemInstance = _equipped_flashlight()
	if held != null and player != null and player.held_viewmodel_controller != null:
		var vm: HeldViewmodel = player.held_viewmodel_controller.get_holdable()
		var desc: FlashlightDescriptor = held.descriptor as FlashlightDescriptor
		desc.is_light_on = !desc.is_light_on
		if vm != null and desc != null:
			vm.play_animation(desc.use_animation)
	return held.descriptor.is_light_on


func is_on() -> bool:
	return _on and is_instance_valid(_light) and _light.enabled


func get_battery_ratio() -> float:
	return _light.get_battery_ratio() if is_instance_valid(_light) else 0.0


## Acepta la linterna en cualquiera de las dos manos.
func _equipped_flashlight() -> ItemInstance:
	if player == null or player.inventory == null:
		return null
	var hands: HandsModel = player.inventory.hands
	if hands == null:
		return null
	for hand in [HandsModel.Hand.LEFT, HandsModel.Hand.RIGHT]:
		var held: ItemInstance = hands.get_held(hand)
		if held != null and held.descriptor is FlashlightDescriptor:
			return held
	return null


func _on_hands_changed() -> void:
	_refresh.call_deferred()


func _refresh() -> void:
	var held: ItemInstance = _equipped_flashlight()
	var vm: HeldViewmodel = null
	if held != null and player != null and player.held_viewmodel_controller != null:
		vm = player.held_viewmodel_controller.get_holdable()
	if held == null or vm == null:
		_teardown()
		return
	var descriptor: FlashlightDescriptor = held.descriptor as FlashlightDescriptor
	if descriptor == null:
		_teardown()
		return
	var light: LightComponent = vm.get_light()
	
	if _item != held or _light != light:
		_on = false
		light.configure(descriptor, held)
	_light = light
	_item = held
	_light.set_enabled(_on)


func _teardown() -> void:
	_light = null
	_item = null
	_on = false

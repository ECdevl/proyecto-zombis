extends Node
## Sonda de integración de los viewmodels independientes de ítems (D-043):
## linterna con su viewmodel propio, consumible con su viewmodel temporal,
## LightComponent del viewmodel y bajado/subida del arma.

var fallos: int = 0


func ok(cond: bool, msg: String) -> void:
	if cond:
		print("  OK   ", msg)
	else:
		fallos += 1
		print("  FALLA ", msg)


func _todos(node: Node) -> Array[Node]:
	var result: Array[Node] = [node]
	for child in node.get_children():
		result.append_array(_todos(child))
	return result


func _ready() -> void:
	var packed: PackedScene = load("res://scenes/debug/test.tscn")
	var root: Node = packed.instantiate()
	get_tree().root.add_child.call_deferred(root)
	await get_tree().process_frame
	await get_tree().process_frame
	var player: Player = null
	for n in _todos(root):
		if n is Player:
			player = n
			break
	ok(player != null, "se encontró el Player")
	if player == null:
		_report()
		return
	var hvc: HeldViewmodelController = player.held_viewmodel_controller
	ok(hvc != null, "Player tiene HeldViewmodelController")
	var ctrl: FlashlightController = player.flashlight_controller
	ok(ctrl != null, "Player tiene FlashlightController")
	var desc_raw: Variant = load("res://resources/items/linterna.tres")
	var desc: FlashlightDescriptor = desc_raw as FlashlightDescriptor
	ok(desc != null, "linterna.tres es FlashlightDescriptor")
	ok(desc is HoldableDescriptor, "FlashlightDescriptor es HoldableDescriptor")
	ok(not (desc_raw is EquippableDescriptor), "FlashlightDescriptor NO es EquippableDescriptor")
	ok(desc.viewmodel_scene != null, "linterna tiene viewmodel_scene")
	var hands: HandsModel = player.inventory.hands
	var linterna: ItemInstance = ItemInstance.new(desc)
	ok(hands.equip(linterna, HandsModel.Hand.RIGHT), "se equipa la linterna en la mano derecha")
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().process_frame
	var vm: HeldViewmodel = hvc.get_holdable(linterna)
	ok(vm != null, "existe el viewmodel de la linterna")
	if vm != null:
		ok(vm.scene_root != null, "viewmodel tiene scene_root")
		ok(vm.has_animation(&"idle"), "vm tiene clip idle")
		ok(vm.has_animation(&"draw"), "vm tiene clip draw")
		ok(vm.has_animation(&"toggle"), "vm tiene clip toggle")
		var light: LightComponent = vm.get_light()
		ok(light != null, "vm expone un LightComponent")
	ok(not ctrl.is_on(), "linterna arranca apagada")
	ctrl.toggle_flashlight()
	ok(ctrl.is_on(), "toggle L enciende")
	if vm != null:
		var light: LightComponent = vm.get_light()
		ok(light != null and light.enabled, "el LightComponent del viewmodel está encendido")
	var agua_desc: ConsumableItemDescriptor = load("res://resources/consumables/agua.tres") as ConsumableItemDescriptor
	var agua: ItemInstance = ItemInstance.new(agua_desc)
	player.use_item(agua)
	await get_tree().process_frame
	await get_tree().process_frame
	var cvm: HeldViewmodel = hvc.get_consumable_viewmodel()
	ok(cvm != null, "existe el viewmodel temporal del consumible")
	if cvm != null:
		ok(cvm.has_animation(&"consume_drink"), "vm del consumible tiene clip consume_drink")
		ok(cvm.has_animation(&"draw"), "vm del consumible tiene clip draw")
		var ap: AnimationPlayer = cvm.scene_root.find_child("AnimationPlayer", true, false) as AnimationPlayer
		ok(ap != null, "vm del consumible tiene AnimationPlayer")
		if ap != null:
			var speed: float = ap.speed_scale
			var clip: Animation = ap.get_animation(&"consume_drink")
			if clip != null and clip.length > 0.0:
				ok(absf(speed - clip.length / 5.0) < 0.01, "speed_scale = length/duration")
	await get_tree().create_timer(6.0).timeout
	await get_tree().process_frame
	ok(not is_instance_valid(cvm), "el viewmodel del consumible se eliminó al terminar")
	_report()


func _report() -> void:
	print("=== Fallos: %d ===" % fallos)
	get_tree().quit(1 if fallos > 0 else 0)

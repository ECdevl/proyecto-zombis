extends Node
class_name PlayerCarriedInventories
## Todo lo que el jugador carga: bolsillos + ropa puesta + mochilas anidadas.
## Única autoridad para "meter un objeto en cualquier lado" y saber qué contenedores hay.

## Cambió el conjunto de contenedores (te pusiste una mochila, la soltaste...).
signal models_changed

## Los dos contenedores base. Son exports (no parámetros) para que existan
## desde la instanciación de la escena: así la interfaz puede enlazarse a ellos
## sin importar en qué orden corran los _ready().
@export var pockets: InventoryModel
@export var equipment: EquipmentModel

var hands := HandsModel.new()
## Contenedores alcanzables ahora mismo (bolsillos primero).
var models: Array[InventoryModel] = []
## La fila de atajos la crea la UI (es un widget); se le pasa por acá.
var quick_slots: HBoxContainer


func _ready() -> void:
	setup()


## Crea la grilla de los bolsillos y arranca a escuchar los cambios.
func setup() -> void:
	if pockets.title.is_empty():
		pockets.title = "Bolsillos"
	pockets.setup()
	if not equipment.changed.is_connected(_refresh):
		equipment.changed.connect(_refresh)
	_refresh()

## La UI le pasa su HBoxContainer de atajos: este nodo no debe buscar widgets
## por nombre único porque vive en otra escena.
func bind_quick_slots(box: HBoxContainer) -> void:
	quick_slots = box
	refresh_quick_slots()

func _quick_slot_called(item:ItemInstance) -> void:
	if item == null or item.descriptor == null:
		return
	if not has_item(item):
		# El slot quedó apuntando a un objeto que ya salió al mundo.
		# No se resucita: evita que el mismo ItemInstance esté en mano y pickable.
		return
	if item.descriptor is HoldableDescriptor:
		var already_held : ItemInstance = hands.get_held(HandsModel.Hand.RIGHT)
		if already_held == item:
			return
		remove(item)
		var holded_item = hands.get_held(HandsModel.Hand.RIGHT)
		if holded_item:
			if holded_item != item:
				hands.remove(holded_item)
				add_anywhere(holded_item)
				hands.equip(item,HandsModel.Hand.RIGHT)
		else:
			hands.equip(item,HandsModel.Hand.RIGHT)


func has_item(item: ItemInstance) -> bool:
	for model: InventoryModel in models:
		if model.has_item(item):
			return true
	return false

func get_hands_item(hand:HandsModel.Hand) -> ItemInstance:
	return hands.get_held(hand)

func add_quick_slot() -> void:
	if quick_slots == null:
		return
	const QUICK_SLOT = preload("uid://fs2royy3djt")
	var slot : QuickSlot = QUICK_SLOT.instantiate()
	quick_slots.add_child(slot)
	slot.quick_slot_call.connect(Callable(self,"_quick_slot_called"))
	refresh_quick_slots()

func refresh_quick_slots() -> void:
	if quick_slots == null:
		return
	var number : int = 49
	for slot in quick_slots.get_children():
		if slot is QuickSlot:
			slot.number_input = number
			number+= 1

## Primero busca lugar en los contenedores; si no hay, intenta ponérselo.
func pick_up(item: ItemInstance) -> bool:
	return add_anywhere(item) or equipment.equip(item)


func add_anywhere(item: ItemInstance) -> bool:
	for model in models:
		if model.add(item):
			return true
	return false


## Saca el objeto de donde esté: contenedores, manos o ropa puesta.
func remove(item: ItemInstance) -> bool:
	for model in models:
		if model.remove(item):
			return true
	return hands.remove(item) or equipment.remove(item)


## Recalcula qué contenedores existen y (des)conecta sus avisos.
func _refresh() -> void:
	var found: Array[InventoryModel] = []
	_collect(pockets, found)
	for worn: ItemInstance in equipment.items():
		_collect(worn.container, found)

	var added := found.filter(func(m): return m not in models)
	var removed := models.filter(func(m): return m not in found)
	for model: InventoryModel in removed:
		model.changed.disconnect(_refresh)
	for model: InventoryModel in added:
		model.changed.connect(_refresh)

	models = found
	if not added.is_empty() or not removed.is_empty():
		models_changed.emit()


## Suma 'model' y todos los contenedores que lleva adentro (recursivo).
func _collect(model: InventoryModel, into: Array[InventoryModel]) -> void:
	if model == null or model in into:
		return
	into.append(model)
	for item: ItemInstance in model.items():
		_collect(item.container, into)

func debug_ammo() -> void:
	print("contenedores: ", models.size())
	for model in models:
		print(" modelo '", model.title, "' | objetos: ", model.items().size())
		for item: ItemInstance in model.items():
			var d = item.descriptor
			print("   ", d.item_name, " | script: ", d.get_script().resource_path if d.get_script() else "ninguno", " | es AmmoItemDescriptor: ", d is AmmoItemDescriptor)
func count_ammo(type: Weapon.AMMO_TYPE) -> int:
	var total := 0
	for model in models:
		for item in model.items():
			if item is ItemInstance:
				item = item.descriptor
			if item is AmmoItemDescriptor and item.ammo_type == type:
				total += item.rounds
	return total

## Saca hasta `amount` balas. Devuelve cuántas sacó de verdad.
func take_ammo(type: Weapon.AMMO_TYPE, amount: int) -> int:
	var taken := 0
	for model in models:
		for item in model.items():
			var item_instance = item
			if item is ItemInstance:
				item = item_instance.descriptor
			if taken >= amount:
				return taken
			var ammo := item as AmmoItemDescriptor
			if ammo and ammo.ammo_type == type:
				var grab := mini(ammo.rounds, amount - taken)
				ammo.rounds -= grab
				taken += grab
				if ammo.rounds <= 0:
					model.remove(item_instance)  # caja vacía desaparece
	return taken

class_name ItemInstance extends RefCounted
## Un objeto REAL del juego (esta manzana, esta mochila). Guarda su propio estado.
## 'descriptor' = datos fijos compartidos. Todo lo que cambie durante el juego va acá.

var descriptor: ItemDescriptor
## Contenido propio si el objeto es un contenedor (mochila). null si no lo es.
var container: InventoryModel
## Cuánto queda por consumir (1.0 = intacto). Lo usa el estado "consuming".
var remaining_ratio: float = 1.0
## Carga restante de batería, si el descriptor define `battery_life`.
var battery: float = 0.0


func _init(data: ItemDescriptor) -> void:
	descriptor = data
	if "battery_life" in data:
		var capacidad: Variant = data.get("battery_life")
		if capacidad is float or capacidad is int:
			battery = float(capacidad)
	if data.container_capability:
		container = data.container_capability.duplicate() as InventoryModel
		container.title = data.item_name
		container.setup()

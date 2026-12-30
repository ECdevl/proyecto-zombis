class_name LightComponent extends SpotLight3D
## Componente de luz portátil reutilizable: vive dentro de la PackedScene de
## cualquier objeto emisor (linterna, farol, etc.) y concentra la configuración
## de la luz, el encendido y el consumo de batería.
## El estado de la batería NO se guarda acá sino en ItemInstance, para que
## sobreviva a equipar, soltar y volver a recoger el objeto.

signal state_changed(enabled: bool)
signal battery_changed(current: float, maximum: float)
signal battery_depleted

@export var energy_on: float = 2.0
@export var drain_per_second: float = 1.0

var item: ItemInstance
var enabled: bool = true
var _battery: float = 0.0
var _battery_max: float = 0.0


func _ready() -> void:
	visible = true



## Aplica los parámetros del descriptor y enlaza el objeto real que posee la carga.
## La luz arranca apagada; quien la equipa decide si la enciende.
func configure(descriptor: FlashlightDescriptor, held_item: ItemInstance) -> void:
	if descriptor == null:
		return
	energy_on = descriptor.light_energy
	drain_per_second = descriptor.battery_drain
	_battery_max = descriptor.battery_life
	light_energy = energy_on
	spot_range = descriptor.spot_range
	spot_angle = descriptor.spot_angle
	shadow_enabled = descriptor.shadow_enabled
	shadow_caster_mask = descriptor.caster_mask
	item = held_item
	_battery = clampf(held_item.battery if held_item != null else _battery_max, 0.0, _battery_max)
	set_enabled(false)


func set_enabled(value: bool) -> bool:
	if value and _battery <= 0.0:
		return false
	enabled = value
	visible = value
	light_energy = energy_on if value else 0.0
	state_changed.emit(enabled)
	return enabled



func toggle() -> bool:
	return set_enabled(not enabled)


func get_battery() -> float:
	return _battery


func get_battery_ratio() -> float:
	return _battery / _battery_max if _battery_max > 0.0 else 0.0


func _process(delta: float) -> void:
	if not enabled or drain_per_second <= 0.0:
		return
	_battery = maxf(0.0, _battery - drain_per_second * delta)
	if item != null:
		item.battery = _battery
	battery_changed.emit(_battery, _battery_max)
	if _battery <= 0.0:
		set_enabled(false)
		battery_depleted.emit()

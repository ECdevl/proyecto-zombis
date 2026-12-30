class_name FlashlightDescriptor extends HoldableDescriptor
## Linterna de mano: se sostiene en cualquiera de las dos manos y posee un
## viewmodel propio e independiente con el objeto modelado y el brazo izquierdo
## animado (D-043). No es EquippableDescriptor: HandsModel usa ese tipo para
## decidir el arma principal, así que la linterna no puede convertirse en arma.

signal toggled_light(new:bool)

@export_flags_3d_physics var caster_mask: int = 1
## Parámetros del LightComponent colgado del marcador `light_marker` del viewmodel.
@export var light_energy: float = 2.0
@export var spot_range: float = 12.0
@export var spot_angle: float = 30.0
@export var shadow_enabled: bool = false
## Capacidad máxima de batería (unidades). La carga actual vive en ItemInstance.
@export var battery_life: float = 100.0
## Unidades de batería consumidas por segundo mientras está encendida.
@export var battery_drain: float = 1.0
@export var is_light_on : bool = false :
	set(new):
		is_light_on = new
		toggled_light.emit(is_light_on)

@abstract
class_name HoldableDescriptor extends ItemDescriptor
## Base de todo objeto que se puede sostener con una mano.
## Separa dos conceptos que antes eran el mismo: "se puede tener en la mano"
## (esto) y "es el arma principal del viewmodel" (EquippableDescriptor).
## HandsModel decide el viewmodel con `is EquippableDescriptor`, así que una
## linterna no puede convertirse en arma principal por el mero hecho de heredar.
## `viewmodel_scene` es un viewmodel propio e independiente que ya incluye el
## objeto modelado y los brazos necesarios para animarlo (D-043).

@export var viewmodel_scene: PackedScene
## Ajuste del objeto respecto del viewmodel (si el asset ya lo trae integrado, queda en cero).
@export var hand_offset: Vector3 = Vector3.ZERO
@export var hand_rot: Vector3 = Vector3.ZERO
@export var draw_animation: StringName = &"draw"
@export var idle_animation: StringName = &"idle"
@export var use_animation: StringName = &"toggle"


func get_hands_required() -> int:
	return 1


func get_actions() -> Array[String]:
	var actions: Array[String] = super.get_actions()
	actions.append("equipar")
	return actions

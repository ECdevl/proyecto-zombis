@abstract
class_name EquippableDescriptor extends HoldableDescriptor

enum Handle { ONE, TWO }

@export var weapon_handle: Handle = Handle.ONE
@export var viewmodel_model: PackedScene
@export var damage: float
@export var fire_rate: float
@export var weapon_range: float
@export var push_time: float = .3
@export var knockback: float = 20.0

func get_hands_required() -> int:
	return 2 if weapon_handle == Handle.TWO else 1

func can_reload() -> bool:
	return false

func get_reload_time(ap: AnimationPlayer) -> float:
	return 0.0

func create_projectile(_host: Node3D) -> Projectile:
	return null

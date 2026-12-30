extends Node
class_name HealthComponent

signal death(damage: float,who:Node3D)
signal hurted(damage: float,who:Node3D)
@export var max_health : float = 100.0
@export var current_health : float = 100.0
var _death_emitted : bool = false
var parent : Node3D
var hurt_direction : Vector3

func _ready() -> void:
	await get_parent().ready
	parent = owner



func hurt(damage: float,who:Node3D) -> void:
	
	if _death_emitted:
		return
	parent = owner
	current_health -= damage
	hurt_direction = parent.global_position.direction_to(who.global_position)
	hurted.emit(damage,who)
	if current_health <= 0:
		_death_emitted = true
		death.emit(damage,who)

func heal(amount: float) -> void:
	if _death_emitted:
		return
	current_health += amount
	if current_health > max_health:
		current_health = max_health
	if current_health > 0:
		_death_emitted = false

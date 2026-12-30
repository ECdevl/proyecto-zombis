class_name ConsumableItemDescriptor extends ItemDescriptor
## Consumible con viewmodel propio e independiente (D-043): la escena incluye
## la mano, el objeto y las animaciones de uso (por ejemplo destapar la botella),
## de modo que no depende del viewmodel del arma ni de `armsy`.

@export var viewmodel_scene: PackedScene
@export var draw_animation: StringName = &"draw"
@export var eat_animation: StringName = &"consume_eat"
@export var drink_animation: StringName = &"consume_drink"
@export var heal_animation: StringName = &"consume_heal"
@export var holster_animation: StringName = &"holster"
@export var hand_offset: Vector3 = Vector3.ZERO
@export var hand_rot: Vector3 = Vector3.ZERO

@export var effect_amount: float
@export var effect_duration: float
@export var consume_type: ConsumeType

enum ConsumeType { EAT, DRINK, HEAL }  # esto sí puede seguir siendo enum, son variantes del mismo comportamiento

func get_tooltip_lines() -> Array[String]:
	var lines = super.get_tooltip_lines()
	var consume_name : String
	match consume_type:
		ConsumeType.EAT:
			consume_name = "Hambre"
		ConsumeType.DRINK:
			consume_name = "Sed"
		ConsumeType.HEAL:
			consume_name = "Salud"
	lines.append_array([consume_name+": "+"[color=green]"+str(int(effect_amount))+"[/color]"])
	return lines

func get_actions() -> Array[String]:
	var actions = super.get_actions()
	actions.append("usar")
	return actions

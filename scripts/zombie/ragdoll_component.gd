class_name ZombieRagdoll extends Node
## Ragdoll temporal: se activa en el aire, el zombi sigue a la pelvis
## y se levanta cuando la pelvis queda quieta cerca del piso.

signal ragdoll_started
signal animation_face(face_up: bool)
signal recovered(face_up: bool)  # true = boca arriba

@export var body: CharacterBody3D
## Segundos en el aire antes de caer en ragdoll (evita falsos positivos en escalones).
@export var air_time_to_ragdoll := 0.5
## Tiempo mínimo en ragdoll antes de poder levantarse.
@export var min_ragdoll_time := 2.0
## Velocidad (m/s) por debajo de la cual la pelvis cuenta como "quieta".
@export var rest_speed := 0.3

@export_flags_3d_physics var floor_mask: int = 1  # solo mundo, no los huesos

@onready var drop_in_ragdoll: DropInRagdoll = %DropInRagdoll

var is_ragdoll := false
var permanent := false  # true = muerto, nunca se levanta
var _air_time := 0.0
var _ragdoll_time := 0.0




@export var default_push_bone : PhysicalBone3D
func start(is_permanent := false,impulse: Vector3 = Vector3.ZERO,force: float = 0.0) -> void:
	
	permanent = is_permanent
	if is_ragdoll:
		return
	is_ragdoll = true
	
	_ragdoll_time = 0.0

	drop_in_ragdoll.go_limp(impulse * force)

	ragdoll_started.emit()



func _physics_process(delta: float) -> void:

	if not is_ragdoll:
		_air_time = 0.0 if body.is_on_floor() else _air_time + delta
		if _air_time >= air_time_to_ragdoll:
			
			start()
		return

	# La pelvis manda: el zombi va donde esté ella.
	# Solo si la pelvis simula de verdad: si el ragdoll es parcial y la pelvis
	# quedó sin simular (KINEMATIC, teletransportada a la pose de animación
	# cada frame), copiar su posición a `body` realimenta el sistema
	# (body → pelvis → body…) y el cuerpo sale lanzado hacia arriba.
	if drop_in_ragdoll.is_limp():
		body.global_transform = drop_in_ragdoll.get_up_transform(body)
		body.velocity = Vector3.ZERO  # evita que la gravedad se acumule

	if permanent:
		return
	_ragdoll_time += delta
	if _ragdoll_time >= min_ragdoll_time and drop_in_ragdoll.is_resting():
		_recover()





func _recover() -> void:
	
	drop_in_ragdoll.get_up()

	is_ragdoll = false
	recovered.emit(drop_in_ragdoll.is_face_up())
	

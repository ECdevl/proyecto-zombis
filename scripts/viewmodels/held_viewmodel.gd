class_name HeldViewmodel extends Node3D
## Envoltorio de un viewmodel de ítem (D-043). La PackedScene del descriptor se
## instancia como hijo y ya contiene el objeto modelado, los brazos y las
## animaciones; este nodo solo resuelve el reproductor, expone la duración de los
## clips y permite colgar un LightComponent del marcador `light_marker`.

signal animation_finished(anim_name: StringName)

var scene_root: Node3D
var animation_player: AnimationPlayer
var animation_tree: AnimationTree
var sm_playback: AnimationNodeStateMachinePlayback
@export var light : LightComponent
var _loop_animation: StringName = &""




func setup(play: Player) -> bool:
	if play == null:
		return false
	var players: Array[Node] = find_children("*", "AnimationPlayer", true, false)
	if not players.is_empty():
		animation_player = players[0] as AnimationPlayer
		animation_player.animation_finished.connect(_on_animation_finished)
	return true


func has_animation(anim_name: StringName) -> bool:
	if anim_name == &"":
		return false
	if animation_player != null:
		return animation_player.has_animation(anim_name)
	return false


func play_animation(anim_name: StringName, loop: bool = false) -> bool:
	if not has_animation(anim_name):
		return false
	_loop_animation = anim_name if loop else &""
	if animation_player != null:
		animation_player.play(anim_name)
		return true
	if sm_playback != null:
		sm_playback.start(anim_name)
		return true
	return false


func get_animation_length(anim_name: StringName) -> float:
	if animation_player != null and animation_player.has_animation(anim_name):
		var anim: Animation = animation_player.get_animation(anim_name)
		return anim.length if anim != null else 0.0
	return 0.0


func set_speed_scale(value: float) -> void:
	if animation_player != null:
		animation_player.speed_scale = maxf(value, 0.001)


func get_light() -> LightComponent:
	return light


func _on_animation_finished(anim_name: StringName) -> void:
	animation_finished.emit(anim_name)
	if _loop_animation == anim_name and is_instance_valid(self) and is_visible_in_tree():
		animation_player.play(anim_name)

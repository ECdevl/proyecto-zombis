extends Node3D
class_name ViewmodelGun
@onready var animation_tree: AnimationTree = _resolve_child("AnimationTree") as AnimationTree
@onready var audio_stream_player_3d: AudioStreamPlayer3D = _resolve_child("AudioStreamPlayer3D") as AudioStreamPlayer3D



var sm_playback : AnimationNodeStateMachinePlayback

var item_in_hand : Node3D

@export var can_one_hand : bool = true
var one_hand : bool = false

signal reload_done 
signal push_triggered

func _ready() -> void:
	if animation_tree != null:
		sm_playback = animation_tree["parameters/StateMachine/playback"]
		animation_tree.active = true
func _resolve_child(node_name: String) -> Node:
	var unique: Node = get_node_or_null("%" + node_name)
	if unique != null:
		return unique
	return get_node_or_null(node_name)


func reload_finished() -> void:
	reload_done.emit()

func push_trigger() -> void:
	push_triggered.emit()

func play_animation(anim_name:String, restart: bool = false) -> void:
	if anim_name.is_empty() or sm_playback == null:
		return
	if restart and sm_playback.get_current_node() == StringName(anim_name):
		sm_playback.start(anim_name)
	else:
		sm_playback.travel(anim_name)

func play_one_hand() -> void:
	if not can_one_hand:
		return
	one_hand = true
	var tween = create_tween()
	tween.tween_property(animation_tree,"parameters/one_hand/blend_amount",1.0,.25)

func stop_one_hand() -> void:
	print_debug("stopeed")
	one_hand = false
	var tween = create_tween()
	tween.tween_property(animation_tree,"parameters/one_hand/blend_amount",0.0,.25)

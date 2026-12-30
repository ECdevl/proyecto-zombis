extends PlayerState
@onready var viewmodel_sway: Node = %ViewmodelSway

@export var stamina_cost : float = 1.5
func enter(previous_state_path: String, data := {}) -> void:
	player.weapon_controller._abort_operation()
	viewmodel_sway.bob_speed = 10.0
	player.body_at_playback.travel("run")
	
	
	player.speed = player.sprint_speed

func update(_delta: float) -> void:
	player._camera_movement()
	if player.get_current_weapon() and "run_sounds" in player.get_current_weapon():
		player.weapon_controller.play_audio(player.weapon_controller.current_weapon.run_sounds,true)
	var tree := player.animation_tree
	if not player.get_current_weapon():
		if player.held_viewmodel_controller.current_viewmodel:
			player.held_viewmodel_controller.current_viewmodel.play_animation("run")
	
		elif tree:
			tree["parameters/run/blend_amount"] = 1.0
	else:
		player.weapon_controller._play_viewmodel_anim(&"run")
	if player.held_viewmodel_controller.current_viewmodel:
		player.held_viewmodel_controller.current_viewmodel.play_animation("run")
	var player_input = Input.get_vector(player.left, player.right, player.forward, player.backward)
	if player_input != Vector2(0.0,-1.0):
		finished.emit("walk")
	if player.is_on_floor():
		player.player_needs.current_stamina -= 5.0 * _delta
	if player.player_needs.current_stamina <= 0:
		finished.emit("walk")
		return

func physics_update(_delta: float) -> void:
	if not player.is_on_floor():
		finished.emit("fall")
		return
	if player.velocity.x == 0 and player.velocity.z == 0:
		finished.emit("idle")
		return
	if Input.is_action_just_released(player.sprint):
		finished.emit("walk")
		return
	if Input.is_action_just_pressed(player.jump):
		finished.emit("jump")
		return
	if Input.is_action_just_pressed(player.crouch):
		finished.emit("crouch")
		return
	if Input.is_action_just_pressed(player.prone):
		finished.emit("prone")
		return
	
func exit(next_state_path:String) -> void:
	viewmodel_sway.bob_speed = 5.0
	var tree := player.animation_tree
	if not player.get_current_weapon():
		if tree:
			tree["parameters/run/blend_amount"] = 0.0
	else:
		player.weapon_controller._play_viewmodel_anim(&"idle")
	if not player.get_current_weapon():
		if player.playback:
			player.playback.travel("idle")
	if player.held_viewmodel_controller.current_viewmodel:
		player.held_viewmodel_controller.current_viewmodel.play_animation("idle")

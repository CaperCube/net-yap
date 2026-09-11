extends CharacterBody2D
class_name Agent

# Categorization
@export var drawing_area: DrawingArea
@export var agent_name: String = "player"

# Control & Ownership
@export var is_me: bool = true
@export_category("Visual")
@export var player_sprite: Sprite2D
@export var puff_effects: Array[PackedScene]
@export var bone_effect: PackedScene

# Movement vars
@export_category("Movement")
var gravity_magnitude: float = ProjectSettings.get_setting("physics/2d/default_gravity")
var gravity_mod: float = 1.0
@export var ground_speed: float = 90
@export var grounded_acceleration: float = 700
@export var ground_speed_maintian: float = 49
@export var ground_speed_maintian_ducking: float = 58
@export var air_speed_maintian: float = 60
@export var jump_power: float = 160
@export var terminal_velocity: float = 400
@export var coyote_time: float = 0.1
var coyote_counter: float = 0
var rocket_count = 3

# Agent State
@export var is_parry_state: bool = false
@export var is_ducking: bool = false
@export var is_dead: bool = false
@export var is_stomped: bool = false

# System
@export var player_id: int = 1
var spawn_point: Vector2
var frame_count_60_max: int = 0
var was_grounded: bool = false
var _last_velocity: Vector2 = Vector2.ZERO

# Signals
signal on_die

func _enter_tree():
	pass

#func _ready():
	#respawn()

func apply_gravity(delta):
	if not is_on_floor() and velocity.y < terminal_velocity:
		velocity.y += gravity_magnitude * gravity_mod * delta

func flip(input_axis: Vector2):
	if input_axis.x > 0:
		player_sprite.flip_h = false
	elif input_axis.x < 0:
		player_sprite.flip_h = true

func _physics_process(delta):
	frame_count_60_max += 1
	
	if is_me and drawing_area and drawing_area.visible:
		move(delta)
		apply_gravity(delta)
		move_and_slide()

func use_item():
	# Something else here?
	pass

func move(delta):
	var input_axis = Vector2(Input.get_axis("move_left", "move_right"), Input.get_axis("move_down", "move_up"))
	var jump = Input.is_action_just_pressed("jump")
	var run = Input.is_action_pressed("run")
	
	if Input.is_action_just_pressed("respawn"):
		respawn()

	if Input.is_action_just_pressed("use"):
		use_item()

	if is_dead:
		# Death Friction
		if is_on_floor():
			velocity.x *= (ground_speed_maintian * delta)
	# Is alive
	else:
		# Get floor Normal
		var floor_normal = Vector2(0, -1)
		if is_on_floor():
			floor_normal = get_floor_normal()

		# Movement
		if input_axis.x and !is_ducking:
			var move_speed = ground_speed * (int(run) + 1)
			var applied_movement = velocity.x + (input_axis.x * grounded_acceleration * delta)
			if (applied_movement < move_speed and applied_movement > -move_speed) \
			or abs(applied_movement) < abs(velocity.x):
				velocity.x += input_axis.x * grounded_acceleration * delta
		else:
			# Friction
			if is_on_floor():
				if is_ducking:
					# Transfer y velocity to ramp slide
					if floor_normal.x != 0:
						floor_snap_length = 2 + (abs(floor_normal.x) * 16)
						if !was_grounded:
							velocity.x += floor_normal.x * (_last_velocity.y/2)
							velocity.y += (-floor_normal.y) * (_last_velocity.y)
					else:
						# Sliding friction (not on ramps)
						velocity.x *= (ground_speed_maintian_ducking * delta)
				else:
					# Ground friction
					velocity.x *= (ground_speed_maintian * delta)
					floor_snap_length = 2 + (abs(floor_normal.x) * 8)
				# Ramps
				if floor_normal.x != 0:
					velocity.x += floor_normal.x * (gravity_magnitude * delta)
					velocity.y += (-floor_normal.y) * (gravity_magnitude * delta)
				else:
					floor_snap_length = 2
			else:
				# Air friction
				velocity.x *= (air_speed_maintian * delta)
				floor_snap_length = 1

		# Adjust gravity if jump is held
		if Input.is_action_pressed("jump") and velocity.y <= -(jump_power/2):
			gravity_mod = 0.375
		else:
			gravity_mod = 1.0

		# Jumping
		if coyote_counter <= coyote_time:
			if jump:
				if is_on_floor():
					$JumpAudio.play()
				if run and !is_ducking:
					velocity.y = -((jump_power + abs(velocity.x / 8)) * (-floor_normal.y))
					velocity.x += ((jump_power + abs(velocity.x / 8)) * (floor_normal.x))
				else:
					velocity.y = -(jump_power * (-floor_normal.y))
					velocity.x += (jump_power * (floor_normal.x))

		# Ducking
		is_ducking = input_axis.y < 0

		# Drop through platform
		if Input.is_action_just_pressed("move_down"):
			position.y += 1

		if is_on_floor():
			coyote_counter = 0
		else:
			coyote_counter += delta

		flip(input_axis)
	apply_animations(input_axis, run)

	was_grounded = is_on_floor()
	_last_velocity = velocity

func apply_animations(input_axis, run):
	# Landing effect
	if is_on_floor() and !was_grounded:
		if is_ducking:
			spawn_effect(2)
		else:
			spawn_effect()
		$LandAudio.play()

	if !is_ducking:
		if is_on_floor():
			# Set animation
			if abs(input_axis.x) > 0.125:
				if run:
					$AnimationPlayer.speed_scale = 2
				if (input_axis.x > 0 and velocity.x < -(ground_speed/3)) or (input_axis.x < 0 and velocity.x > (ground_speed/3)):
					$AnimationPlayer.play('skid')
					if !is_dead:
						# Spawn puff effect
						if fmod(float(frame_count_60_max), 5.0) == 0:
							spawn_effect()
							$SkidAudio.play()
				else:
					$AnimationPlayer.play('run')
			else:
				$AnimationPlayer.play('idle')
		else:
			$AnimationPlayer.play('jump')
	else:
		$AnimationPlayer.play('parry')
		if is_on_floor():
			# Skid effect
			if abs(velocity.x) > (ground_speed/3) and fmod(float(frame_count_60_max), 5.0) == 0:
				spawn_effect()
				$SkidAudio.play()

	# Reset animation speed
	if !run:
		$AnimationPlayer.speed_scale = 1

	if is_parry_state:
		$AnimationPlayer.play('parry')
	
	# Dead animations
	if is_dead and !is_stomped:
		$AnimationPlayer.play('dead')
	elif is_stomped:
		$AnimationPlayer.play('stomped')

#==================================
# Gameplay
#==================================

func get_stopmed():
	if !is_stomped and !is_dead:
		is_stomped = true
		die(false)

		# Play death animation
		spawn_bones(8)
		spawn_effect(1)
		$FXAudio.play()

func die(generic_death = true):
	if !is_dead:
		is_dead = true
		on_die.emit()

		# Disable colliders
		$SmooshedCollider.call_deferred("set_disabled", false)
		$CollisionShape2D.call_deferred("set_disabled", true)
		$CollectionArea/CollisionShape2D.call_deferred("set_disabled", true)
		$StompArea/CollisionShape2D.call_deferred("set_disabled", true)
		call_deferred("set_collision_mask_value", 8, false)
		call_deferred("set_collision_layer_value", 8, false)
		call_deferred("set_collision_layer_value", 5, false)

		# Play generic death animation
		if generic_death:
			spawn_effect(1)
			velocity.y = -jump_power * 2
			$SmooshedCollider.call_deferred("set_disabled", true)
		$DieAudio.play()

		# Count deaths
		print("Agent: You died")

		# Wait a bit then respawn
		get_tree().create_timer(2.0).timeout.connect(func(): respawn())

func respawn():
	# Reset data
	velocity = Vector2.ZERO
	global_position = spawn_point
	is_dead = false
	is_stomped = false
	rocket_count = 3

	# Enable colliders
	$SmooshedCollider.disabled = true
	$CollisionShape2D.disabled = false
	$CollectionArea/CollisionShape2D.disabled = false
	$StompArea/CollisionShape2D.disabled = false
	call_deferred("set_collision_mask_value", 8, true)
	call_deferred("set_collision_layer_value", 8, true)
	call_deferred("set_collision_layer_value", 5, true)

	# Sound effects
	do_spawn_effect()

func do_spawn_effect():
	# Sound effects
	$SpawnAudio.play()

func knockback(from: Vector2 = Vector2.UP, amount: float = 100):
	var blast_velocity = (global_position - from).normalized()
	blast_velocity *= amount
	velocity += blast_velocity

#==================================
# Effects
#==================================

func spawn_effect(type: int = 0):
	if puff_effects.size() > 0:
		var effect = puff_effects[type % puff_effects.size()].instantiate()
		get_parent().add_child(effect, true)
		effect.global_position = global_position

		if type == 0:
			effect.global_position = Vector2(global_position.x, global_position.y + 8)

func spawn_bones(amount: int = 8):
	for i in amount:
		var effect = bone_effect.instantiate()
		effect.global_position = global_position
		get_parent().add_child(effect, true)

#==================================
# Signal hooks
#==================================

func _on_area_entered(area):
	if area is Agent and area != self:
		# Stomp other agents
		if !area.is_dead:
			if is_ducking:
				velocity.y = -jump_power
				coyote_counter = 0
				area.get_stopmed()

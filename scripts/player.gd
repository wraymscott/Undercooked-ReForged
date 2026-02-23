extends CharacterBody3D

@onready var animation_player = $AnimationPlayer
@onready var animation_tree = $AnimationTree
var state_machine


@export var player_number = 1

@export_category("Movement Settings")
@export var run_speed: float = 10.0
@export var acceleration: float = 60.0
@export var friction: float = 50.0
@export var jump_velocity: float = 4.5

@export_category("Feel")
##I expose this but it should not be touched as it matches the length of anim Jump_Land
@export var land_time: float = 0.666
var land_timer: float = 0.0
var is_landing: bool = false
var was_in_air: bool = false
##I expose this but it should not be touched as it matches the length of anim Jump_Start
@export var jump_buffer_time : float = .6
var jump_buffer_timer: float = 0.0
@export var jump_squat_time: float = 0.1 # Duration of the "wind-up" animation
var jump_squat_timer: float = 0.0
var is_squatting: bool = false

var gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")

var input_dir
var direction
var looking_angle = 5

var is_jumping = false

func _ready() -> void:
	state_machine = animation_tree.get("parameters/playback")
	

func _physics_process(delta: float) -> void:
	
	movement(delta)
	
	update_visuals(delta)
	
	move_and_slide()

##Handle player movement
func movement(delta):

	#using float timer instead of built in node for potential performance reasons
	if jump_buffer_timer > 0:
		jump_buffer_timer -= delta
	if jump_squat_timer > 0:
		jump_squat_timer -= delta
	if land_timer > 0:
		land_timer -= delta

	gather_inputs()

	if is_on_floor():
		#can't be jumping if touching floor
		is_jumping = false
		
		if was_in_air:
			is_landing = true
			land_timer = land_time
			was_in_air = false
		
		#jump
		if jump_buffer_timer > 0 and not is_squatting and not is_landing:
			is_squatting = true
			jump_squat_timer = jump_squat_time
			jump_buffer_timer = 0
		if is_squatting and jump_squat_timer <= 0:
			velocity.y = jump_velocity
			is_jumping = true
			is_squatting = false
			jump_buffer_timer = 0
			state_machine.travel("jump_idle")
			
		#once timer is finished while we are on ground is landing can be set to false
		if land_timer <= 0:
			is_landing = false
		#gravity
	else:
		velocity.y -= gravity * delta
		was_in_air = true
		#can't land or squat if midair
		is_squatting = false
		is_landing = false

	#horizontol movement
	if is_squatting or is_landing: #if squating or landing do not move
		velocity.x = move_toward(velocity.x, 0, friction * delta)
		velocity.z = move_toward(velocity.z, 0, friction * delta)
	elif direction:
		# If pressing keys, accelerate toward the target speed
		velocity.x = move_toward(velocity.x, direction.x * run_speed, acceleration * delta)
		velocity.z = move_toward(velocity.z, direction.z * run_speed, acceleration * delta)
	else:
		# If no keys pressed, slide to a stop based on friction
		velocity.x = move_toward(velocity.x, 0, friction * delta)
		velocity.z = move_toward(velocity.z, 0, friction * delta)

func update_visuals(delta):
	# 1. AIR PRIORITY
	if not is_on_floor():
		state_machine.travel("jump_idle")
	
	# 2. ACTION LOCK PRIORITY (Squat/Land)
	elif is_squatting:
		state_machine.travel("jump_start")
	elif is_landing:
		state_machine.travel("jump_end") # Make sure this name matches your Anim
		
	# 3. MOVEMENT PRIORITY
	elif input_dir.length() > 0:
		var target_angle = atan2(input_dir.x, input_dir.y)
		rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
		state_machine.travel("run")
	else:
		state_machine.travel("idle")
		
	#rotate position
	if input_dir.length() > 0 and not is_landing:
		var target_angle = atan2(input_dir.x, input_dir.y)
		rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
		
##Based on what player uses their input for controls
func gather_inputs():
	if player_number:
		player1_input()

func player1_input():
	if Input.is_action_just_pressed("player_jump0"):
		jump_buffer_timer = jump_buffer_time

	# 3. Get Input (get_vector handles normalization automatically!)
	input_dir = Input.get_vector("player_left0", "player_right0", "player_up0", "player_down0")
	direction = (Vector3(input_dir.x, 0, input_dir.y)).normalized()

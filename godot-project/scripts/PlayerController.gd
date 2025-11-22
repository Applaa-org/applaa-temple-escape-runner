extends CharacterBody3D
class_name PlayerController

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var model_root: Node3D = $ModelRoot

# Movement parameters
var current_speed: float = 10.0
var base_speed: float = 10.0
var max_speed: float = 25.0
var speed_increase_rate: float = 0.001

# Lane system
var lanes: Array[float] = [-3.0, 0.0, 3.0]
var current_lane: int = 1
var target_lane_position: float = 0.0
var lane_switch_speed: float = 10.0
var is_switching_lanes: bool = false

# Jump and slide
var is_jumping: bool = false
var is_sliding: bool = false
var jump_velocity: float = 0.0
var jump_height: float = 2.0
var jump_duration: float = 0.6
var slide_duration: float = 0.8
var slide_timer: float = 0.0

# Input detection
var swipe_start_position: Vector2
var swipe_start_time: float
var swipe_threshold: float = 50.0
var swipe_time_limit: float = 0.3

# States
var is_stumbling: bool = false
var stumble_timer: float = 0.0
var is_invincible: bool = false
var has_shield: bool = false

# Power-ups
var active_power_ups: Dictionary = {}
var power_up_timers: Dictionary = {}

# Signals
signal lane_changed(new_lane: int)
signal jumped()
signal slid()
signal stumbled()
signal died()
signal power_up_activated(power_up: String)
signal power_up_deactivated(power_up: String)

func _ready():
    target_lane_position = lanes[current_lane]
    animation_player.play("run")

func _physics_process(delta):
    # Increase speed over time
    if current_speed < max_speed:
        current_speed += speed_increase_rate
    
    # Handle lane switching
    handle_lane_switching(delta)
    
    # Handle jumping
    handle_jumping(delta)
    
    # Handle sliding
    handle_sliding(delta)
    
    # Handle stumbling
    handle_stumbling(delta)
    
    # Update power-up timers
    update_power_up_timers(delta)
    
    # Apply forward movement
    velocity.z = -current_speed
    
    # Apply gravity
    if not is_on_floor():
        velocity.y -= get_gravity() * delta
    
    move_and_slide()

func handle_lane_switching(delta):
    if is_switching_lanes:
        var current_x = global_position.x
        var diff = target_lane_position - current_x
        
        if abs(diff) > 0.1:
            var move_direction = sign(diff)
            global_position.x += move_direction * lane_switch_speed * delta
        else:
            global_position.x = target_lane_position
            is_switching_lanes = false

func handle_jumping(delta):
    if is_jumping:
        jump_velocity -= get_gravity() * delta
        global_position.y += jump_velocity * delta
        
        if global_position.y <= 0:
            global_position.y = 0
            is_jumping = false
            jump_velocity = 0
            animation_player.play("run")

func handle_sliding(delta):
    if is_sliding:
        slide_timer -= delta
        if slide_timer <= 0:
            is_sliding = false
            collision_shape.shape.height = 2.0
            collision_shape.position.y = 1.0
            animation_player.play("run")

func handle_stumbling(delta):
    if is_stumbling:
        stumble_timer -= delta
        if stumble_timer <= 0:
            is_stumbling = false
            animation_player.play("run")

func update_power_up_timers(delta):
    for power_up in power_up_timers.keys():
        power_up_timers[power_up] -= delta
        if power_up_timers[power_up] <= 0:
            deactivate_power_up(power_up)

func _input(event):
    if event is InputEventScreenTouch:
        if event.pressed:
            swipe_start_position = event.position
            swipe_start_time = Time.get_time_dict_from_system()["second"] + Time.get_time_dict_from_system()["microsecond"] / 1000000.0
        else:
            var swipe_end_position = event.position
            var swipe_end_time = Time.get_time_dict_from_system()["second"] + Time.get_time_dict_from_system()["microsecond"] / 1000000.0
            handle_swipe(swipe_start_position, swipe_end_position, swipe_start_time, swipe_end_time)
    
    elif event is InputEventKey:
        if event.pressed:
            match event.keycode:
                KEY_LEFT, KEY_A:
                    switch_lane(-1)
                KEY_RIGHT, KEY_D:
                    switch_lane(1)
                KEY_UP, KEY_W, KEY_SPACE:
                    jump()
                KEY_DOWN, KEY_S:
                    slide()

func handle_swipe(start_pos: Vector2, end_pos: Vector2, start_time: float, end_time: float):
    var swipe_vector = end_pos - start_pos
    var swipe_distance = swipe_vector.length()
    var swipe_duration = end_time - start_time
    
    if swipe_distance < swipe_threshold or swipe_duration > swipe_time_limit:
        return
    
    var swipe_direction = swipe_vector.normalized()
    
    if abs(swipe_direction.x) > abs(swipe_direction.y):
        # Horizontal swipe
        if swipe_direction.x > 0:
            switch_lane(1)
        else:
            switch_lane(-1)
    else:
        # Vertical swipe
        if swipe_direction.y < 0:
            jump()
        else:
            slide()

func switch_lane(direction: int):
    if is_switching_lanes or is_jumping or is_sliding:
        return
    
    var new_lane = current_lane + direction
    if new_lane >= 0 and new_lane < lanes.size():
        current_lane = new_lane
        target_lane_position = lanes[current_lane]
        is_switching_lanes = true
        lane_changed.emit(current_lane)

func jump():
    if is_jumping or is_sliding:
        return
    
    is_jumping = true
    jump_velocity = sqrt(2 * jump_height * get_gravity())
    animation_player.play("jump")
    jumped.emit()

func slide():
    if is_sliding or is_jumping:
        return
    
    is_sliding = true
    slide_timer = slide_duration
    collision_shape.shape.height = 1.0
    collision_shape.position.y = 0.5
    animation_player.play("slide")
    slid.emit()

func stumble():
    if is_stumbling or is_invincible:
        return
    
    if has_shield:
        has_shield = false
        return
    
    is_stumbling = true
    stumble_timer = 1.0
    current_speed *= 0.7
    animation_player.play("stumble")
    stumbled.emit()

func die():
    if is_invincible:
        return
    
    animation_player.play("death")
    died.emit()

func activate_power_up(power_up_name: String, duration: float):
    active_power_ups[power_up_name] = true
    power_up_timers[power_up_name] = duration
    
    match power_up_name:
        "invincibility":
            is_invincible = true
            model_root.modulate = Color.YELLOW
        "shield":
            has_shield = true
            model_root.modulate = Color.CYAN
        "speed_boost":
            current_speed *= 1.5
        "magnet":
            # Magnet effect handled by PowerUpManager
            pass
    
    power_up_activated.emit(power_up_name)

func deactivate_power_up(power_up_name: String):
    active_power_ups.erase(power_up_name)
    power_up_timers.erase(power_up_name)
    
    match power_up_name:
        "invincibility":
            is_invincible = false
            model_root.modulate = Color.WHITE
        "shield":
            has_shield = false
            model_root.modulate = Color.WHITE
        "speed_boost":
            current_speed /= 1.5
    
    power_up_deactivated.emit(power_up_name)

func get_current_lane() -> int:
    return current_lane

func get_speed() -> float:
    return current_speed

func is_power_up_active(power_up_name: String) -> bool:
    return active_power_ups.has(power_up_name)
extends Node3D
class_name EnemyChaser

@onready var animation_player: AnimationPlayer = $AnimationPlayer
@onready var model: Node3D = $Model

var player: Node3D
var current_distance: float = 15.0
var initial_distance: float = 15.0
var catch_distance: float = 1.0
var speed_multiplier: float = 1.1
var stumble_distance_penalty: float = 2.0
var boost_distance_bonus: float = 3.0

var base_speed: float = 10.0
var current_speed: float = 0.0
var is_catching: bool = false
var roar_timer: float = 0.0
var roar_interval: float = 10.0

# Visual effects
var glow_intensity: float = 0.0
var eye_color: Color = Color.RED

# Signals
signal distance_changed(distance: float)
signal player_caught()
signal roar_triggered()

func _ready():
    player = get_tree().get_first_node_in_group("player")
    current_distance = initial_distance
    roar_timer = roar_interval

func _process(delta):
    if not player:
        return
    
    # Update distance based on player speed
    update_distance(delta)
    
    # Move towards player
    move_towards_player(delta)
    
    # Handle roar
    handle_roar(delta)
    
    # Update visual effects
    update_visual_effects(delta)
    
    # Check for catch
    check_catch()

func update_distance(delta: float):
    var player_speed = player.get_speed()
    var speed_difference = player_speed - current_speed
    
    # Distance changes based on speed difference
    if speed_difference > 0:
        current_distance -= speed_difference * delta * 0.1
    else:
        current_distance += abs(speed_difference) * delta * 0.05
    
    # Clamp distance
    current_distance = clamp(current_distance, 0.0, initial_distance + 5.0)
    
    distance_changed.emit(current_distance)

func move_towards_player(delta: float):
    if current_distance <= 0:
        return
    
    # Calculate speed based on distance
    var distance_factor = 1.0 - (current_distance / initial_distance)
    current_speed = base_speed * speed_multiplier * (1.0 + distance_factor)
    
    # Move forward
    global_position.z -= current_speed * delta
    
    # Match player's lane position with some lag
    var target_x = player.global_position.x
    var x_diff = target_x - global_position.x
    global_position.x += x_diff * delta * 2.0

func handle_roar(delta: float):
    roar_timer -= delta
    
    if roar_timer <= 0:
        roar()
        roar_timer = roar_interval

func roar():
    animation_player.play("roar")
    roar_triggered.emit()
    
    # Screen shake effect
    var camera = get_viewport().get_camera_3d()
    if camera:
        # Add screen shake logic here
        pass

func update_visual_effects(delta: float):
    # Glow effect when close
    if current_distance < 5.0:
        glow_intensity = min(1.0, glow_intensity + delta * 2.0)
    else:
        glow_intensity = max(0.0, glow_intensity - delta)
    
    # Update material glow
    if model.get_surface_override_count() > 0:
        var material = model.get_surface_override_material(0)
        if material and material is StandardMaterial3D:
            material.emission_enabled = glow_intensity > 0
            material.emission = eye_color * glow_intensity

func check_catch():
    if current_distance <= catch_distance and not is_catching:
        catch_player()

func catch_player():
    is_catching = true
    animation_player.play("attack")
    player_caught.emit()

func on_player_stumbled():
    current_distance -= stumble_distance_penalty
    current_distance = max(0.0, current_distance)

func on_player_boost():
    current_distance += boost_distance_bonus
    current_distance = min(initial_distance + 5.0, current_distance)

func get_distance_percentage() -> float:
    return current_distance / initial_distance

func is_close() -> bool:
    return current_distance < 5.0

func is_very_close() -> bool:
    return current_distance < 2.0

func reset():
    current_distance = initial_distance
    current_speed = 0.0
    is_catching = false
    glow_intensity = 0.0
    global_position.z = player.global_position.z + initial_distance
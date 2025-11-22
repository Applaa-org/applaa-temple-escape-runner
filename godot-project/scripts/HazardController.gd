extends Node3D
class_name HazardController

@export var obstacle_scenes: Array[PackedScene]
@export var spawn_zones: Array[Marker3D]
@export var max_obstacles: int = 50

var active_obstacles: Array[Node3D] = []
var obstacle_pool: Dictionary = {}
var spawn_timer: float = 0.0
var spawn_interval: float = 2.0
var difficulty_multiplier: float = 1.0

# Obstacle patterns
var patterns: Array[Dictionary] = [
    {"name": "single", "obstacles": 1, "spacing": 0},
    {"name": "double", "obstacles": 2, "spacing": 3.0},
    {"name": "triple", "obstacles": 3, "spacing": 3.0},
    {"name": "alternating", "obstacles": 3, "spacing": 2.0, "lanes": [0, 2, 1]},
    {"name": "wall", "obstacles": 3, "spacing": 0, "lanes": [0, 1, 2]}
]

# Signals
signal obstacle_spawned(obstacle: Node3D)
signal obstacle_hit(obstacle: Node3D, player: Node3D)
signal obstacle_destroyed(obstacle: Node3D)

func _ready():
    initialize_obstacle_pool()

func _process(delta):
    spawn_timer += delta
    
    if spawn_timer >= spawn_interval / difficulty_multiplier:
        spawn_obstacle_pattern()
        spawn_timer = 0.0
    
    # Clean up destroyed obstacles
    cleanup_obstacles()

func initialize_obstacle_pool():
    for scene in obstacle_scenes:
        var obstacle_instance = scene.instantiate()
        if obstacle_instance.has_method("get_obstacle_type"):
            var obstacle_type = obstacle_instance.get_obstacle_type()
            obstacle_pool[obstacle_type] = scene
        obstacle_instance.queue_free()

func spawn_obstacle_pattern():
    if active_obstacles.size() >= max_obstacles:
        return
    
    var pattern = patterns.pick_random()
    var spawn_zone = spawn_zones.pick_random()
    var lanes = pattern.get("lanes", [0, 1, 2])
    
    for i in range(pattern.obstacles):
        if i >= lanes.size():
            break
        
        var lane = lanes[i]
        var obstacle_type = select_obstacle_type()
        spawn_obstacle(obstacle_type, spawn_zone.global_position, lane, pattern.spacing * i)

func select_obstacle_type() -> String:
    var available_types = obstacle_pool.keys()
    return available_types.pick_random()

func spawn_obstacle(obstacle_type: String, spawn_position: Vector3, lane: int, z_offset: float = 0.0):
    var obstacle_scene = obstacle_pool.get(obstacle_type)
    
    if not obstacle_scene:
        return
    
    var obstacle_instance = obstacle_scene.instantiate()
    add_child(obstacle_instance)
    
    # Position obstacle in lane
    var lane_positions = [-3.0, 0.0, 3.0]
    obstacle_instance.global_position = spawn_position
    obstacle_instance.global_position.x = lane_positions[lane]
    obstacle_instance.global_position.z += z_offset
    
    # Setup obstacle
    if obstacle_instance.has_method("setup"):
        obstacle_instance.setup(difficulty_multiplier)
    
    # Connect signals
    if obstacle_instance.has_signal("player_hit"):
        obstacle_instance.player_hit.connect(_on_obstacle_player_hit)
    
    active_obstacles.append(obstacle_instance)
    obstacle_spawned.emit(obstacle_instance)

func _on_obstacle_player_hit(obstacle: Node3D, player: Node3D):
    obstacle_hit.emit(obstacle, player)

func cleanup_obstacles():
    var obstacles_to_remove = []
    
    for obstacle in active_obstacles:
        if not is_instance_valid(obstacle) or obstacle.global_position.z > 20:
            obstacles_to_remove.append(obstacle)
    
    for obstacle in obstacles_to_remove:
        active_obstacles.erase(obstacle)
        if is_instance_valid(obstacle):
            obstacle_destroyed.emit(obstacle)
            obstacle.queue_free()

func set_difficulty_multiplier(multiplier: float):
    difficulty_multiplier = multiplier

func get_active_obstacles() -> Array[Node3D]:
    return active_obstacles

func clear_all_obstacles():
    for obstacle in active_obstacles:
        if is_instance_valid(obstacle):
            obstacle.queue_free()
    active_obstacles.clear()
extends Node3D
class_name PathChunk

@export var chunk_type: String = "straight"
@export var biome: String = "jungle_ruins"
@export var length: float = 20.0
@export var has_obstacles: bool = true
@export var has_collectibles: bool = true

var obstacle_spawn_points: Array[Marker3D] = []
var collectible_spawn_points: Array[Marker3D] = []
var difficulty_multiplier: float = 1.0

func _ready():
    find_spawn_points()

func find_spawn_points():
    # Find all obstacle spawn points
    for child in get_children():
        if child is Marker3D and child.name.begins_with("ObstacleSpawn"):
            obstacle_spawn_points.append(child)
        elif child is Marker3D and child.name.begins_with("CollectibleSpawn"):
            collectible_spawn_points.append(child)

func setup(chunk_biome: String, difficulty: float):
    biome = chunk_biome
    difficulty_multiplier = difficulty
    
    # Apply biome-specific visuals
    apply_biome_visuals()
    
    # Spawn obstacles if enabled
    if has_obstacles:
        spawn_obstacles()
    
    # Spawn collectibles if enabled
    if has_collectibles:
        spawn_collectibles()

func apply_biome_visuals():
    # Override in child classes for biome-specific visuals
    pass

func spawn_obstacles():
    var hazard_controller = get_tree().get_first_node_in_group("hazard_controller")
    if not hazard_controller:
        return
    
    # Calculate number of obstacles based on difficulty
    var obstacle_count = int(randf_range(1, 3) * difficulty_multiplier)
    obstacle_count = min(obstacle_count, obstacle_spawn_points.size())
    
    # Select random spawn points
    var selected_points = []
    var available_points = obstacle_spawn_points.duplicate()
    
    for i in range(obstacle_count):
        if available_points.is_empty():
            break
        
        var point = available_points.pick_random()
        selected_points.append(point)
        available_points.erase(point)
    
    # Spawn obstacles at selected points
    for point in selected_points:
        hazard_controller.spawn_obstacle_at_point(point, biome)

func spawn_collectibles():
    var coin_spawner = get_tree().get_first_node_in_group("coin_spawner")
    if not coin_spawner:
        return
    
    # Calculate number of collectibles based on difficulty
    var collectible_count = int(randf_range(2, 5))
    collectible_count = min(collectible_count, collectible_spawn_points.size())
    
    # Select random spawn points
    var selected_points = []
    var available_points = collectible_spawn_points.duplicate()
    
    for i in range(collectible_count):
        if available_points.is_empty():
            break
        
        var point = available_points.pick_random()
        selected_points.append(point)
        available_points.erase(point)
    
    # Spawn collectibles at selected points
    for point in selected_points:
        coin_spawner.spawn_coin_at_point(point)

func get_chunk_type() -> String:
    return chunk_type

func get_length() -> float:
    return length
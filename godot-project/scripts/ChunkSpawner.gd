extends Node3D
class_name ChunkSpawner

@export var chunk_scenes: Array[PackedScene]
@export var spawn_distance: float = 50.0
@export var despawn_distance: float = 20.0
@export var max_chunks: int = 20

var active_chunks: Array[Node3D] = []
var chunk_templates: Dictionary = {}
var current_biome: String = "jungle_ruins"
var difficulty_multiplier: float = 1.0
var distance_traveled: float = 0.0

# Biome transition
var biome_transition_distance: float = 500.0
var last_biome_change: float = 0.0

# Signals
signal chunk_spawned(chunk: Node3D)
signal chunk_despawned(chunk: Node3D)
signal biome_changed(new_biome: String)

func _ready():
    load_chunk_templates()
    spawn_initial_chunks()

func _process(delta):
    var player = get_tree().get_first_node_in_group("player")
    if not player:
        return
    
    distance_traveled += player.get_speed() * delta
    
    # Check for biome transitions
    check_biome_transition()
    
    # Spawn new chunks
    spawn_chunks_ahead(player)
    
    # Despawn old chunks
    despawn_chunks_behind(player)
    
    # Increase difficulty
    difficulty_multiplier += 0.0001 * delta

func load_chunk_templates():
    for scene in chunk_scenes:
        var chunk_instance = scene.instantiate()
        if chunk_instance.has_method("get_chunk_type"):
            var chunk_type = chunk_instance.get_chunk_type()
            chunk_templates[chunk_type] = scene
        chunk_instance.queue_free()

func spawn_initial_chunks():
    for i in range(5):
        spawn_chunk(i * spawn_distance)

func spawn_chunks_ahead(player: Node3D):
    var player_z = player.global_position.z
    
    while active_chunks.size() < max_chunks:
        var last_chunk_z = player_z - spawn_distance
        if active_chunks.size() > 0:
            last_chunk_z = active_chunks.back().global_position.z
        
        if last_chunk_z > player_z - spawn_distance * 2:
            spawn_chunk(last_chunk_z - spawn_distance)

func spawn_chunk(z_position: float):
    var chunk_type = select_chunk_type()
    var chunk_scene = chunk_templates.get(chunk_type)
    
    if not chunk_scene:
        chunk_scene = chunk_scenes[0]  # Fallback to first chunk
    
    var chunk_instance = chunk_scene.instantiate()
    add_child(chunk_instance)
    
    chunk_instance.global_position.z = z_position
    chunk_instance.setup(current_biome, difficulty_multiplier)
    
    active_chunks.append(chunk_instance)
    chunk_spawned.emit(chunk_instance)

func select_chunk_type() -> String:
    var available_types = chunk_templates.keys()
    
    # Weight selection based on biome
    match current_biome:
        "jungle_ruins":
            return available_types.pick_random()  # All types available
        "cliff_paths":
            return available_types.filter(func(t): return "bridge" in t or "narrow" in t).pick_random()
        "temple_corridors":
            return available_types.filter(func(t): return "corridor" in t or "indoor" in t).pick_random()
        "lava_caverns":
            return available_types.filter(func(t): return "cave" in t or "lava" in t).pick_random()
        _:
            return available_types.pick_random()

func despawn_chunks_behind(player: Node3D):
    var player_z = player.global_position.z
    var chunks_to_remove = []
    
    for chunk in active_chunks:
        if chunk.global_position.z > player_z + despawn_distance:
            chunks_to_remove.append(chunk)
    
    for chunk in chunks_to_remove:
        active_chunks.erase(chunk)
        chunk_despawned.emit(chunk)
        chunk.queue_free()

func check_biome_transition():
    if distance_traveled - last_biome_change > biome_transition_distance:
        change_biome()
        last_biome_change = distance_traveled

func change_biome():
    var biomes = ["jungle_ruins", "cliff_paths", "temple_corridors", "lava_caverns", "ancient_staircases", "rope_bridges"]
    var available_biomes = biomes.filter(func(b): return b != current_biome)
    current_biome = available_biomes.pick_random()
    biome_changed.emit(current_biome)

func get_current_biome() -> String:
    return current_biome

func get_difficulty_multiplier() -> float:
    return difficulty_multiplier

func get_distance_traveled() -> float:
    return distance_traveled
extends Node3D
class_name PowerUpManager

@export var power_up_scenes: Dictionary = {}
@export var spawn_zones: Array[Marker3D]
@export var magnet_range: float = 10.0
@export var magnet_strength: float = 15.0

var active_power_ups: Array[Node3D] = []
var player: Node3D
var spawn_timer: float = 0.0
var spawn_interval: float = 8.0

# Power-up types and their properties
var power_up_types: Dictionary = {
    "magnet": {"duration": 10.0, "rarity": "common"},
    "shield": {"duration": 8.0, "rarity": "common"},
    "invincibility": {"duration": 5.0, "rarity": "rare"},
    "speed_boost": {"duration": 6.0, "rarity": "common"},
    "coin_multiplier": {"duration": 15.0, "rarity": "uncommon"},
    "slow_motion": {"duration": 4.0, "rarity": "rare"},
    "relic_vision": {"duration": 12.0, "rarity": "legendary"}
}

# Signals
signal power_up_spawned(power_up: Node3D)
signal power_up_collected(power_up: String, player: Node3D)

func _ready():
    player = get_tree().get_first_node_in_group("player")

func _process(delta):
    spawn_timer += delta
    
    if spawn_timer >= spawn_interval:
        spawn_power_up()
        spawn_timer = 0.0
    
    # Apply magnet effect
    apply_magnet_effect(delta)
    
    # Clean up collected power-ups
    cleanup_power_ups()

func spawn_power_up():
    if active_power_ups.size() >= 5:  # Max 5 power-ups at once
        return
    
    var power_up_type = select_power_up_type()
    var spawn_zone = spawn_zones.pick_random()
    var lane = randi() % 3
    var lane_positions = [-3.0, 0.0, 3.0]
    
    var power_up_instance = create_power_up(power_up_type)
    if power_up_instance:
        add_child(power_up_instance)
        power_up_instance.global_position = spawn_zone.global_position
        power_up_instance.global_position.x = lane_positions[lane]
        
        active_power_ups.append(power_up_instance)
        power_up_spawned.emit(power_up_instance)

func select_power_up_type() -> String:
    var rand_value = randf()
    
    if rand_value < 0.6:  # 60% common
        var common_types = power_up_types.keys().filter(func(t): return power_up_types[t].rarity == "common")
        return common_types.pick_random()
    elif rand_value < 0.85:  # 25% uncommon
        var uncommon_types = power_up_types.keys().filter(func(t): return power_up_types[t].rarity == "uncommon")
        return uncommon_types.pick_random()
    elif rand_value < 0.95:  # 10% rare
        var rare_types = power_up_types.keys().filter(func(t): return power_up_types[t].rarity == "rare")
        return rare_types.pick_random()
    else:  # 5% legendary
        var legendary_types = power_up_types.keys().filter(func(t): return power_up_types[t].rarity == "legendary")
        return legendary_types.pick_random()

func create_power_up(type: String) -> Node3D:
    var power_up_scene = power_up_scenes.get(type)
    if not power_up_scene:
        # Create default power-up if scene not found
        power_up_scene = create_default_power_up_scene(type)
    
    var power_up_instance = power_up_scene.instantiate()
    power_up_instance.setup(type, power_up_types[type])
    
    # Connect collection signal
    if power_up_instance.has_signal("collected"):
        power_up_instance.collected.connect(_on_power_up_collected)
    
    return power_up_instance

func create_default_power_up_scene(type: String) -> PackedScene:
    var scene = PackedScene.new()
    var node = Node3D.new()
    node.name = "PowerUp"
    
    # Add mesh
    var mesh = MeshInstance3D.new()
    var sphere = SphereMesh.new()
    sphere.radius = 0.5
    mesh.mesh = sphere
    node.add_child(mesh)
    
    # Add collision
    var collision = Area3D.new()
    var shape = CollisionShape3D.new()
    var sphere_shape = SphereShape3D.new()
    sphere_shape.radius = 0.5
    shape.shape = sphere_shape
    collision.add_child(shape)
    node.add_child(collision)
    
    # Add script
    var script = load("res://scripts/PowerUp.gd")
    node.set_script(script)
    
    scene.pack(node)
    return scene

func _on_power_up_collected(power_up_node: Node3D, collector: Node3D):
    var power_up_type = power_up_node.power_up_type
    active_power_ups.erase(power_up_node)
    power_up_collected.emit(power_up_type, collector)

func apply_magnet_effect(delta: float):
    if not player:
        return
    
    if not player.is_power_up_active("magnet"):
        return
    
    for power_up in active_power_ups:
        var distance = power_up.global_position.distance_to(player.global_position)
        if distance <= magnet_range:
            var direction = (player.global_position - power_up.global_position).normalized()
            power_up.global_position += direction * magnet_strength * delta

func cleanup_power_ups():
    var power_ups_to_remove = []
    
    for power_up in active_power_ups:
        if not is_instance_valid(power_up) or power_up.global_position.z > 20:
            power_ups_to_remove.append(power_up)
    
    for power_up in power_ups_to_remove:
        active_power_ups.erase(power_up)
        if is_instance_valid(power_up):
            power_up.queue_free()

func get_active_power_ups() -> Array

[Node3D]:
    return active_power_ups

func clear_all_power_ups():
    for power_up in active_power_ups:
        if is_instance_valid(power_up):
            power_up.queue_free()
    active_power_ups.clear()

func set_spawn_interval(interval: float):
    spawn_interval = interval

func get_power_up_type_info(type: String) -> Dictionary:
    return power_up_types.get(type, {})
extends Node3D
class_name CoinSpawner

@export var coin_scene: PackedScene
@export var gem_scene: PackedScene
@export var relic_scene: PackedScene
@export var spawn_zones: Array[Marker3D]
@export var max_coins: int = 100

var active_coins: Array[Node3D] = []
var player: Node3D
var spawn_timer: float = 0.0
var spawn_interval: float = 1.5
var coin_multiplier: int = 1

# Coin patterns
var patterns: Array[Dictionary] = [
    {"name": "single", "count": 1, "formation": "point"},
    {"name": "line", "count": 5, "formation": "line", "spacing": 2.0},
    {"name": "arc", "count": 7, "formation": "arc", "radius": 3.0},
    {"name": "cluster", "count": 9, "formation": "circle", "radius": 2.0},
    {"name": "zigzag", "count": 6, "formation": "zigzag", "spacing": 2.0}
]

# Spawn rates
var coin_spawn_rate: float = 0.7
var gem_spawn_rate: float = 0.25
var relic_spawn_rate: float = 0.05

# Signals
signal coin_spawned(coin: Node3D)
signal coin_collected(value: int, type: String)
signal coin_multiplier_changed(multiplier: int)

func _ready():
    player = get_tree().get_first_node_in_group("player")

func _process(delta):
    spawn_timer += delta
    
    if spawn_timer >= spawn_interval:
        spawn_coin_pattern()
        spawn_timer = 0.0
    
    # Clean up collected coins
    cleanup_coins()

func spawn_coin_pattern():
    if active_coins.size() >= max_coins:
        return
    
    var pattern = patterns.pick_random()
    var spawn_zone = spawn_zones.pick_random()
    var coin_type = select_coin_type()
    
    match pattern.formation:
        "point":
            spawn_coin(coin_type, spawn_zone.global_position)
        "line":
            spawn_line_coins(coin_type, spawn_zone.global_position, pattern.count, pattern.spacing)
        "arc":
            spawn_arc_coins(coin_type, spawn_zone.global_position, pattern.count, pattern.radius)
        "circle":
            spawn_circle_coins(coin_type, spawn_zone.global_position, pattern.count, pattern.radius)
        "zigzag":
            spawn_zigzag_coins(coin_type, spawn_zone.global_position, pattern.count, pattern.spacing)

func select_coin_type() -> String:
    var rand_value = randf()
    
    if rand_value < coin_spawn_rate:
        return "coin"
    elif rand_value < coin_spawn_rate + gem_spawn_rate:
        return "gem"
    else:
        return "relic"

func spawn_coin(type: String, position: Vector3):
    var coin_instance = create_coin(type)
    if coin_instance:
        add_child(coin_instance)
        coin_instance.global_position = position
        
        active_coins.append(coin_instance)
        coin_spawned.emit(coin_instance)

func spawn_line_coins(type: String, start_pos: Vector3, count: int, spacing: float):
    for i in range(count):
        var position = start_pos
        position.z -= i * spacing
        spawn_coin(type, position)

func spawn_arc_coins(type: String, center_pos: Vector3, count: int, radius: float):
    for i in range(count):
        var angle = (PI / (count - 1)) * i
        var position = center_pos
        position.x += cos(angle) * radius
        position.y += sin(angle) * radius * 0.5
        position.z -= i * 1.5
        spawn_coin(type, position)

func spawn_circle_coins(type: String, center_pos: Vector3, count: int, radius: float):
    for i in range(count):
        var angle = (2 * PI / count) * i
        var position = center_pos
        position.x += cos(angle) * radius
        position.z += sin(angle) * radius
        spawn_coin(type, position)

func spawn_zigzag_coins(type: String, start_pos: Vector3, count: int, spacing: float):
    for i in range(count):
        var position = start_pos
        position.x += (i % 2 == 0 ? 1 : -1) * 2.0
        position.z -= i * spacing
        spawn_coin(type, position)

func create_coin(type: String) -> Node3D:
    var scene = null
    
    match type:
        "coin":
            scene = coin_scene
        "gem":
            scene = gem_scene
        "relic":
            scene = relic_scene
    
    if not scene:
        return null
    
    var coin_instance = scene.instantiate()
    coin_instance.setup(type)
    
    # Connect collection signal
    if coin_instance.has_signal("collected"):
        coin_instance.collected.connect(_on_coin_collected)
    
    return coin_instance

func _on_coin_collected(coin_node: Node3D, collector: Node3D):
    var coin_type = coin_node.coin_type
    var base_value = get_coin_value(coin_type)
    var final_value = base_value * coin_multiplier
    
    active_coins.erase(coin_node)
    coin_collected.emit(final_value, coin_type)

func get_coin_value(type: String) -> int:
    match type:
        "coin":
            return 10
        "gem":
            return 50
        "relic":
            return 100
        _:
            return 0

func cleanup_coins():
    var coins_to_remove = []
    
    for coin in active_coins:
        if not is_instance_valid(coin) or coin.global_position.z > 20:
            coins_to_remove.append(coin)
    
    for coin in coins_to_remove:
        active_coins.erase(coin)
        if is_instance_valid(coin):
            coin.queue_free()

func set_coin_multiplier(multiplier: int):
    coin_multiplier = multiplier
    coin_multiplier_changed.emit(multiplier)

func get_coin_multiplier() -> int:
    return coin_multiplier

func get_active_coins() -> Array[Node3D]:
    return active_coins

func clear_all_coins():
    for coin in active_coins:
        if is_instance_valid(coin):
            coin.queue_free()
    active_coins.clear()
extends Node3D
class_name Obstacle

@export var obstacle_type: String = ""
@export var damage: int = 1
@export var is_static: bool = true
@export var move_speed: float = 0.0
@export var move_range: float = 0.0

var initial_position: Vector3
var time: float = 0.0
var is_active: bool = true

# Signals
signal player_hit(obstacle: Node3D, player: Node3D)

func _ready():
    initial_position = global_position
    setup_obstacle()

func setup_obstacle():
    # Override in child classes for specific obstacle behavior
    pass

func _process(delta):
    if not is_active:
        return
    
    time += delta
    
    # Movement patterns
    if move_speed > 0:
        apply_movement(delta)

func apply_movement(delta: float):
    # Override in child classes for specific movement patterns
    pass

func _on_area_entered(area: Area3D):
    if not is_active:
        return
    
    var player = area.get_parent()
    if player.is_in_group("player"):
        handle_player_collision(player)

func handle_player_collision(player: Node3D):
    # Check if player can avoid damage (jumping, sliding, invincibility, etc.)
    if can_player_avoid(player):
        return
    
    # Apply damage
    player_hit.emit(self, player)

func can_player_avoid(player: Node3D) -> bool:
    # Check if player is invincible
    if player.is_power_up_active("invincibility"):
        return true
    
    # Check if player has shield
    if player.is_power_up_active("shield"):
        player.deactivate_power_up("shield")
        return true
    
    # Check obstacle-specific avoidance
    match obstacle_type:
        "spike_floor":
            return player.is_jumping
        "wall_gap":
            return player.is_jumping
        "swinging_axe":
            return player.is_sliding
        _:
            return false

func activate():
    is_active = true

func deactivate():
    is_active = false

func get_obstacle_type() -> String:
    return obstacle_type
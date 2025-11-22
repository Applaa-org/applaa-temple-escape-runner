extends Node3D

@onready var player: PlayerController = $Player
@onready var chunk_spawner: ChunkSpawner = $ChunkSpawner
@onready var hazard_controller: HazardController = $HazardController
@onready var power_up_manager: PowerUpManager = $PowerUpManager
@onready var coin_spawner: CoinSpawner = $CoinSpawner
@onready var enemy_chaser: EnemyChaser = $EnemyChaser
@onready var ui_manager: UIManager = $UIManager
@onready var camera: Camera3D = $Camera3D
@onready var environment: WorldEnvironment = $WorldEnvironment

# Game state
var is_game_active: bool = false
var is_game_over: bool = false
var distance_traveled: float = 0.0
var coins_collected: int = 0
var game_time: float = 0.0

# Difficulty
var difficulty_multiplier: float = 1.0
var speed_increase_timer: float = 0.0

# Visual effects
var motion_blur_amount: float = 0.0
var screen_shake_amount: float = 0.0

func _ready():
    setup_game()
    connect_signals()

func setup_game():
    # Add player to group for easy access
    player.add_to_group("player")
    
    # Setup camera
    camera.add_to_group("camera")
    
    # Setup initial game state
    reset_game()

func connect_signals():
    # Player signals
    player.died.connect(_on_player_died)
    player.stumbled.connect(_on_player_stumbled)
    player.power_up_activated.connect(_on_power_up_activated)
    player.power_up_deactivated.connect(_on_power_up_deactivated)
    
    # UI signals
    ui_manager.play_button_pressed.connect(start_game)
    ui_manager.restart_button_pressed.connect(restart_game)
    ui_manager.revive_button_pressed.connect(revive_player)
    ui_manager.main_menu_button_pressed.connect(return_to_main_menu)
    
    # Enemy signals
    enemy_chaser.player_caught.connect(_on_player_caught)
    
    # Collectible signals
    coin_spawner.coin_collected.connect(_on_coin_collected)
    power_up_manager.power_up_collected.connect(_on_power_up_collected)

func _process(delta):
    if not is_game_active:
        return
    
    # Update game time
    game_time += delta
    
    # Update distance
    distance_traveled += player.get_speed() * delta
    
    # Update difficulty
    update_difficulty(delta)
    
    # Update UI
    ui_manager.update_hud(distance_traveled, coins_collected)
    
    # Update visual effects
    update_visual_effects(delta)
    
    # Check for game over conditions
    check_game_over_conditions()

func start_game():
    is_game_active = true
    is_game_over = false
    reset_game()
    ui_manager.start_game()

func reset_game():
    # Reset player
    player.global_position = Vector3.ZERO
    player.current_speed = player.base_speed
    player.current_lane = 1
    player.target_lane_position = player.lanes[1]
    
    # Reset game state
    distance_traveled = 0.0
    coins_collected = 0
    game_time = 0.0
    difficulty_multiplier = 1.0
    
    # Clear and reset spawners
    chunk_spawner.clear_all_chunks()
    hazard_controller.clear_all_obstacles()
    power_up_manager.clear_all_power_ups()
    coin_spawner.clear_all_coins()
    
    # Reset enemy
    enemy_chaser.reset()
    
    # Spawn initial chunks
    chunk_spawner.spawn_initial_chunks()

func restart_game():
    reset_game()
    start_game()

func revive_player():
    # Check if player has enough gems
    var save_manager = get_node("/root/SaveManager")
    if save_manager.get_total_coins() >= 100:  # Cost 100 gems to revive
        save_manager.spend_coins(100)
        
        # Revive player
        player.global_position = Vector3.ZERO
        player.is_invincible = true
        player.activate_power_up("invincibility", 2.0)  # 2 seconds of invincibility
        
        # Reset enemy distance
        enemy_chaser.current_distance = enemy_chaser.initial_distance
        
        is_game_active = true
        is_game_over = false
        ui_manager.resume_game()

func return_to_main_menu():
    is_game_active = false
    is_game_over = false
    ui_manager.show_screen("main_menu")

func update_difficulty(delta: float):
    # Increase difficulty over time
    difficulty_multiplier += 0.0001 * delta
    
    # Update spawners
    chunk_spawner.set_difficulty_multiplier(difficulty_multiplier)
    hazard_controller.set_difficulty_multiplier(difficulty_multiplier)

func update_visual_effects(delta: float):
    # Motion blur during speed boost
    if player.is_power_up_active("speed_boost"):
        motion_blur_amount = min(1.0, motion_blur_amount + delta * 2.0)
    else:
        motion_blur_amount = max(0.0, motion_blur_amount - delta)
    
    # Screen shake on stumble
    if player.is_stumbling:
        screen_shake_amount = min(1.0, screen_shake_amount + delta * 3.0)
    else:
        screen_shake_amount = max(0.0, screen_shake_amount - delta * 2.0)
    
    # Apply camera effects
    apply_camera_effects()

func apply_camera_effects():
    # Screen shake
    if screen_shake_amount > 0:
        var shake_offset = Vector3(
            randf_range(-1, 1) * screen_shake_amount * 0.1,
            randf_range(-1, 1) * screen_shake_amount * 0.1,
            0
        )
        camera.h_offset = shake_offset.x
        camera.v_offset = shake_offset.y
    else:
        camera.h_offset = 0
        camera.v_offset = 0
    
    # FOV expansion during boost
    if player.is_power_up_active("speed_boost"):
        camera.fov = lerp(camera.fov, 75.0, 0.1)
    else:
        camera.fov = lerp(camera.fov, 60.0, 0.1)

func check_game_over_conditions():
    if is_game_over:
        return
    
    # Check if player fell off the path
    if player.global_position.y < -10:
        end_game()
        return

func end_game():
    is_game_active = false
    is_game_over = true
    
    # Save statistics
    var save_manager = get_node("/root/SaveManager")
    save_manager.set_best_distance(distance_traveled)
    save_manager.add_coins(coins_collected)
    save_manager.increment_statistic("player", "games_played")
    save_manager.increment_statistic("player", "total_deaths")
    
    # Show game over screen
    ui_manager.update_game_over_stats(distance_traveled, coins_collected, save_manager.get_best_distance())
    ui_manager.show_game_over()

# Signal handlers
func _on_player_died():
    end_game()

func _on_player_stumbled():
    enemy_chaser.on_player_stumbled()
    screen_shake_amount = 0.5

func _on_player_caught():
    end_game()

func _on_coin_collected(value: int, type: String):
    coins_collected += value
    
    # Update statistics
    var save_manager = get_node("/root/SaveManager")
    save_manager.increment_statistic("collectibles", type, 1)

func _on_power_up_collected(power_up_type: String, collector: Node3D):
    var power_up_info = power_up_manager.get_power_up_type_info(power_up_type)
    var duration = power_up_info.get("duration", 5.0)
    
    player.activate_power_up(power_up_type, duration)
    
    # Update statistics
    var save_manager = get_node("/root/SaveManager")
    save_manager.increment_statistic("power_ups", power_up_type, 1)

func _on_power_up_activated(power_up: String):
    ui_manager.update_power_ups(player.active_power_ups.keys())
    
    # Handle special power-up effects
    match power_up:
        "coin_multiplier":
            coin_spawner.set_coin_multiplier(2)
        "speed_boost":
            enemy_chaser.on_player_boost()

func _on_power_up_deactivated(power_up: String):
    ui_manager.update_power_ups(player.active_power_ups.keys())
    
    # Handle special power-up effects
    match power_up:
        "coin_multiplier":
            coin_spawner.set_coin_multiplier(1)
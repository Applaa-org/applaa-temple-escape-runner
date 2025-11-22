extends CanvasLayer
class_name UIManager

@onready var main_menu: Control = $MainMenu
@onready var game_hud: Control = $GameHUD
@onready var pause_menu: Control = $PauseMenu
@onready var game_over_screen: Control = $GameOverScreen
@onready var character_selection: Control = $CharacterSelection
@onready var shop: Control = $Shop
@onready var missions: Control = $Missions
@onready var leaderboard: Control = $Leaderboard
@onready var settings: Control = $Settings
@onready var revive_screen: Control = $ReviveScreen

# HUD elements
@onready var distance_label: Label = $GameHUD/DistanceLabel
@onready var coins_label: Label = $GameHUD/CoinsLabel
@onready var power_up_container: HBoxContainer = $GameHUD/PowerUpContainer
@onready var mission_progress: ProgressBar = $GameHUD/MissionProgress

# Game over elements
@onready var final_distance_label: Label = $GameOverScreen/FinalDistanceLabel
@onready var final_coins_label: Label = $GameOverScreen/FinalCoinsLabel
@onready var best_distance_label: Label = $GameOverScreen/BestDistanceLabel

var current_screen: String = "main_menu"
var is_paused: bool = false

# Signals
signal screen_changed(screen_name: String)
signal play_button_pressed()
signal restart_button_pressed()
signal revive_button_pressed()
signal main_menu_button_pressed()
signal settings_button_pressed()
signal character_selected(character_name: String)

func _ready():
    hide_all_screens()
    show_screen("main_menu")
    connect_signals()

func _input(event):
    if event.is_action_pressed("ui_cancel"):
        if current_screen == "game":
            toggle_pause()
        elif current_screen == "pause":
            resume_game()

func connect_signals():
    # Main menu buttons
    if main_menu.has_node("PlayButton"):
        main_menu.get_node("PlayButton").pressed.connect(_on_play_pressed)
    if main_menu.has_node("CharactersButton"):
        main_menu.get_node("CharactersButton").pressed.connect(_on_characters_pressed)
    if main_menu.has_node("ShopButton"):
        main_menu.get_node("ShopButton").pressed.connect(_on_shop_pressed)
    
    # Game over buttons
    if game_over_screen.has_node("RestartButton"):
        game_over_screen.get_node("RestartButton").pressed.connect(_on_restart_pressed)
    if game_over_screen.has_node("MainMenuButton"):
        game_over_screen.get_node("MainMenuButton").pressed.connect(_on_main_menu_pressed)
    
    # Pause menu buttons
    if pause_menu.has_node("ResumeButton"):
        pause_menu.get_node("ResumeButton").pressed.connect(resume_game)
    if pause_menu.has_node("RestartButton"):
        pause_menu.get_node("RestartButton").pressed.connect(_on_restart_pressed)

func show_screen(screen_name: String):
    hide_all_screens()
    
    match screen_name:
        "main_menu":
            main_menu.show()
        "game":
            game_hud.show()
        "pause":
            pause_menu.show()
        "game_over":
            game_over_screen.show()
        "character_selection":
            character_selection.show()
        "shop":
            shop.show()
        "missions":
            missions.show()
        "leaderboard":
            leaderboard.show()
        "settings":
            settings.show()
        "revive":
            revive_screen.show()
    
    current_screen = screen_name
    screen_changed.emit(screen_name)

func hide_all_screens():
    main_menu.hide()
    game_hud.hide()
    pause_menu.hide()
    game_over_screen.hide()
    character_selection.hide()
    shop.hide()
    missions.hide()
    leaderboard.hide()
    settings.hide()
    revive_screen.hide()

func start_game():
    show_screen("game")
    play_button_pressed.emit()

func toggle_pause():
    if current_screen == "game":
        show_screen("pause")
        get_tree().paused = true
        is_paused = true
    elif current_screen == "pause":
        resume_game()

func resume_game():
    if is_paused:
        show_screen("game")
        get_tree().paused = false
        is_paused = false

func show_game_over():
    show_screen("game_over")
    get_tree().paused = true

func show_revive():
    show_screen("revive")

func update_hud(distance: float, coins: int):
    distance_label.text = "Distance: " + str(int(distance)) + "m"
    coins_label.text = "Coins: " + str(coins)

func update_power_ups(active_power_ups: Array):
    # Clear existing power-up icons
    for child in power_up_container.get_children():
        child.queue_free()
    
    # Add active power-up icons
    for power_up in active_power_ups:
        var icon = TextureRect.new()
        icon.texture = load_power_up_icon(power_up)
        icon.custom_minimum_size = Vector2(32, 32)
        power_up_container.add_child(icon)

func load_power_up_icon(power_up_name: String) -> Texture2D:
    # Load appropriate icon based on power-up name
    var icon_path = "res://assets/icons/" + power_up_name + ".png"
    return load(icon_path)

func update_game_over_stats(distance: float, coins: int, best_distance: float):
    final_distance_label.text = "Distance: " + str(int(distance)) + "m"
    final_coins_label.text = "Coins: " + str(coins)
    best_distance_label.text = "Best: " + str(int(best_distance)) + "m"

func update_mission_progress(current: int, total: int):
    mission_progress.value = float(current) / float(total) * 100.0

# Button callbacks
func _on_play_pressed():
    start_game()

func _on_characters_pressed():
    show_screen("character_selection")

func _on_shop_pressed():
    show_screen("shop")

func _on_restart_pressed():
    restart_button_pressed.emit()
    get_tree().paused = false

func _on_main_menu_pressed():
    main_menu_button_pressed.emit()
    get_tree().paused = false
    show_screen("main_menu")

func _on_revive_pressed():
    revive_button_pressed.emit()
    get_tree().paused = false
    show_screen("game")

func get_current_screen() -> String:
    return current_screen

func is_game_active() -> bool:
    return current_screen == "game"
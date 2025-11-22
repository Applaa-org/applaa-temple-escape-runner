extends Node
class_name SaveManager

const SAVE_FILE_PATH: String = "user://temple_escape_save.json"
const SETTINGS_FILE_PATH: String = "user://temple_escape_settings.json"

var save_data: Dictionary = {}
var settings_data: Dictionary = {}
var is_loaded: bool = false

# Default save data structure
var default_save_data: Dictionary = {
    "player": {
        "level": 1,
        "experience": 0,
        "total_distance": 0,
        "total_coins": 0,
        "best_distance": 0,
        "current_character": "Default Runner",
        "unlocked_characters": ["Default Runner"]
    },
    "progression": {
        "completed_missions": [],
        "daily_missions": [],
        "weekly_missions": [],
        "chapter_progress": {}
    },
    "statistics": {
        "games_played": 0,
        "total_deaths": 0,
        "power_ups_collected": {},
        "obstacles_hit": {},
        "biomes_visited": {}
    },
    "upgrades": {
        "power_up_durations": {},
        "magnet_range": 10.0,
        "coin_magnet_strength": 15.0
    },
    "achievements": [],
    "last_played": 0
}

# Default settings data structure
var default_settings_data: Dictionary = {
    "graphics": {
        "quality": "high",
        "shadows": true,
        "particles": true,
        "motion_blur": true,
        "bloom": true,
        "anti_aliasing": 4
    },
    "audio": {
        "master_volume": 1.0,
        "music_volume": 0.8,
        "sfx_volume": 0.9,
        "mute_audio": false
    },
    "controls": {
        "sensitivity": 1.0,
        "vibration": true,
        "haptic_feedback": true
    },
    "gameplay": {
        "tutorial_completed": false,
        "auto_restart": false,
        "show_tips": true
    }
}

# Signals
signal save_data_loaded()
signal settings_loaded()
signal data_saved()

func _ready():
    load_save_data()
    load_settings()

func load_save_data():
    if not FileAccess.file_exists(SAVE_FILE_PATH):
        create_default_save()
        return
    
    var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.READ)
    if file == null:
        create_default_save()
        return
    
    var json_string = file.get_as_text()
    file.close()
    
    var json = JSON.new()
    var parse_result = json.parse(json_string)
    
    if parse_result != OK:
        create_default_save()
        return
    
    save_data = json.data
    merge_with_defaults()
    is_loaded = true
    save_data_loaded.emit()

func load_settings():
    if not FileAccess.file_exists(SETTINGS_FILE_PATH):
        create_default_settings()
        return
    
    var file = FileAccess.open(SETTINGS_FILE_PATH, FileAccess.READ)
    if file == null:
        create_default_settings()
        return
    
    var json_string = file.get_as_text()
    file.close()
    
    var json = JSON.new()
    var parse_result = json.parse(json_string)
    
    if parse_result != OK:
        create_default_settings()
        return
    
    settings_data = json.data
    settings_loaded.emit()

func create_default_save():
    save_data = default_save_data.duplicate(true)
    save_data()
    is_loaded = true
    save_data_loaded.emit()

func create_default_settings():
    settings_data = default_settings_data.duplicate(true)
    save_settings()
    settings_loaded.emit()

func merge_with_defaults():
    # Ensure all required keys exist
    for key in default_save_data.keys():
        if not save_data.has(key):
            save_data[key] = default_save_data[key].duplicate(true)
    
    # Merge nested dictionaries
    for section in ["player", "progression", "statistics", "upgrades"]:
        if save_data.has(section) and default_save_data.has(section):
            for key in default_save_data[section].keys():
                if not save_data[section].has(key):
                    save_data[section][key] = default_save_data[section][key]

func save_data():
    var file = FileAccess.open(SAVE_FILE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Failed to open save file for writing")
        return
    
    save_data["last_played"] = Time.get_unix_time_from_system()
    
    var json_string = JSON.stringify(save_data)
    file.store_string(json_string)
    file.close()
    
    data_saved.emit()

func save_settings():
    var file = FileAccess.open(SETTINGS_FILE_PATH, FileAccess.WRITE)
    if file == null:
        push_error("Failed to open settings file for writing")
        return
    
    var json_string = JSON.stringify(settings_data)
    file.store_string(json_string)
    file.close()

# Player data methods
func get_player_level() -> int:
    return save_data.get("player", {}).get("level", 1)

func set_player_level(level: int):
    save_data["player"]["level"] = level
    save_data()

func get_experience() -> int:
    return save_data.get("player", {}).get("experience", 0)

func add_experience(amount: int):
    save_data["player"]["experience"] += amount
    check_level_up()
    save_data()

func check_level_up():
    var current_level = get_player_level()
    var current_exp = get_experience()
    var exp_needed = current_level * 1000
    
    if current_exp >= exp_needed:
        save_data["player"]["level"] = current_level + 1
        save_data["player"]["experience"] = current_exp - exp_needed

func get_total_coins() -> int:
    return save_data.get("player", {}).get("total_coins", 0)

func add_coins(amount: int):
    save_data["player"]["total_coins"] += amount
    save_data()

func spend_coins(amount: int) -> bool:
    var total = get_total_coins()
    if total >= amount:
        save_data["player"]["total_coins"] -= amount
        save_data()
        return true
    return false

func get_best_distance() -> float:
    return save_data.get("player", {}).get("best_distance", 0.0)

func set_best_distance(distance: float):
    if distance > get_best_distance():
        save_data["player"]["best_distance"] = distance
        save_data()

func get_current_character() -> String:
    return save_data.get("player", {}).get("current_character", "Default Runner")

func set_current_character(character_name: String):
    save_data["player"]["current_character"] = character_name
    save_data()

func get_unlocked_characters() -> Array[String]:
    return save_data.get("player", {}).get("unlocked_characters", ["Default Runner"])

func unlock_character(character_name: String):
    var unlocked = get_unlocked_characters()
    if character_name not in unlocked:
        unlocked.append(character_name)
        save_data["player"]["unlocked_characters"] = unlocked
        save_data()

# Settings methods
func get_setting(category: String, key: String, default_value = null):
    return settings_data.get(category, {}).get(key, default_value)

func set_setting(category: String, key: String, value):
    if not settings_data.has(category):
        settings_data[category] = {}
    settings_data[category][key] = value
    save_settings()

func get_graphics_quality() -> String:
    return get_setting("graphics", "quality", "high")

func get_master_volume() -> float:
    return get_setting("audio", "master_volume", 1.0)

func get_music_volume() -> float:
    return get_setting("audio", "music_volume", 0.8)

func get_sfx_volume() -> float:
    return get_setting("audio", "sfx_volume", 0.9)

# Statistics methods
func increment_statistic(category: String, key: String, amount: int = 1):
    if not save_data["statistics"].has(category):
        save_data["statistics"][category] = {}
    
    if not save_data["statistics"][category].has(key):
        save_data["statistics"][category][key] = 0
    
    save_data["statistics"][category][key] += amount
    save_data()

func get_statistic(category: String, key: String) -> int:
    return save_data.get("statistics", {}).get(category, {}).get(key, 0)

# Mission methods
func complete_mission(mission_id: String):
    if mission_id not in save_data["progression"]["completed_missions"]:
        save_data["progression"]["completed_missions"].append(mission_id)
        save_data()

func is_mission_completed(mission_id: String) -> bool:
    return mission_id in save_data["progression"]["completed_missions"]

# Utility methods
func reset_save_data():
    save_data = default_save_data.duplicate(true)
    save_data()
    save_data_loaded.emit()

func export_save_data() -> String:
    return JSON.stringify(save_data)

func import_save_data(json_string: String) -> bool:
    var json = JSON.new()
    var parse_result = json.parse(json_string)
    
    if parse_result != OK:
        return false
    
    save_data = json.data
    merge_with_defaults()
    save_data()
    return true
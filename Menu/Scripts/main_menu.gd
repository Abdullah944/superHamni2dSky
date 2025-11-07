################################################################################
# MAIN MENU CONTROLLER
################################################################################
# Purpose: Handles main menu UI and scene transitions
# 
# Features:
#   - Start Game button
#   - Scene transitions: MainMenu -> Level1
#   - Background placeholder
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Main menu controller with Start Game button

# --- Node References ---
@onready var start_button: TextureButton = $StartGameImg

# --- Scene Paths ---
var level1_scene_path: String = "res://level1/Scenes/level1.tscn"


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize main menu"""
	# Connect button signals
	if start_button:
		start_button.pressed.connect(_on_start_button_pressed)
		print("✅ Main Menu: Start button connected")
	else:
		push_error("Main Menu: Start button not found!")


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when Start Game button is pressed
func _on_start_button_pressed() -> void:
	print("🎮 Start Game button pressed - Loading level1...")
	
	# Change directly to level1
	change_to_level1()


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Change scene to level1
func change_to_level1() -> void:
	# Load and change to level1 scene
	var level1_scene = load(level1_scene_path) as PackedScene
	if level1_scene:
		get_tree().change_scene_to_packed(level1_scene)
		print("🎮 Changed to level1 scene")
	else:
		push_error("Main Menu: Level1 scene not found at: " + level1_scene_path)


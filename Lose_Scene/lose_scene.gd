################################################################################
# LOSE SCENE CONTROLLER
################################################################################
# Purpose: Displays game over screen when player dies
# 
# Features:
#   - Lose background image
#   - Play Again button that returns to main menu
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Lose scene controller - shown when player dies

# --- Node References ---
@onready var play_again_button: Button = $VBoxContainer/PlayAgainButton

# --- Scene Paths ---
var main_menu_scene_path: String = "res://Menu/Scenes/main_menu.tscn"


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize lose scene"""
	# Connect play again button
	if play_again_button:
		play_again_button.pressed.connect(_on_play_again_pressed)
		print("✅ Lose Scene: Play Again button connected")
	else:
		push_error("Lose Scene: Play Again button not found!")


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when Play Again button is pressed
func _on_play_again_pressed() -> void:
	print("🔄 Play Again button pressed - Returning to main menu...")
	change_to_main_menu()


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Change scene to main menu
func change_to_main_menu() -> void:
	# Load and change to main menu scene
	var main_menu_scene = load(main_menu_scene_path) as PackedScene
	if main_menu_scene:
		get_tree().change_scene_to_packed(main_menu_scene)
		print("🏠 Changed to main menu")
	else:
		push_error("Lose Scene: Main menu scene not found at: " + main_menu_scene_path)


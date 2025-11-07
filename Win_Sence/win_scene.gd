################################################################################
# WIN SCENE CONTROLLER
################################################################################
# Purpose: Displays victory screen after defeating the boss
# 
# Features:
#   - Win background image
#   - Play Again button that returns to main menu
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Win scene controller - shown after boss is defeated

# --- Node References ---
@onready var play_again_button: Button = $VBoxContainer/PlayAgainButton

# --- Scene Paths ---
var main_menu_scene_path: String = "res://Menu/Scenes/main_menu.tscn"


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize win scene"""
	# Connect play again button
	if play_again_button:
		play_again_button.pressed.connect(_on_play_again_pressed)
		print("✅ Win Scene: Play Again button connected")
	else:
		push_error("Win Scene: Play Again button not found!")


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
		push_error("Win Scene: Main menu scene not found at: " + main_menu_scene_path)


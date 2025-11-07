################################################################################
# STORY SCENE CONTROLLER
################################################################################
# Purpose: Displays story/intro before starting the game
# 
# Features:
#   - Story text/animations (placeholder)
#   - Skip button to go directly to level1
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Story scene controller - placeholder for future story content

# --- Node References ---
@onready var skip_button: Button = $SkipButton
@onready var hero_text: Label = $HeroTextBox/HeroText
@onready var enemy_text: Label = $EnemyTextBox/EnemyText
@onready var hero_image: TextureRect = $HeroImage
@onready var enemy_image: TextureRect = $EnemyImage
@onready var hero_text_box: Panel = $HeroTextBox
@onready var enemy_text_box: Panel = $EnemyTextBox

# --- Scene Paths ---
var level1_scene_path: String = "res://level1/Scenes/level1.tscn"

# --- Scaling Factor for Web ---
var web_scale_factor: float = 2.5  # Scale everything 2.5x larger for web

################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize story scene"""
	# Connect skip button
	if skip_button:
		skip_button.pressed.connect(_on_skip_button_pressed)
	
	# Scale elements for web viewing
	_scale_for_web()

func _scale_for_web() -> void:
	"""Scale all UI elements larger for web viewing"""
	var viewport_size = get_viewport().get_visible_rect().size
	var scale = web_scale_factor
	
	# Scale hero image
	if hero_image:
		var hero_left = hero_image.offset_left
		var hero_top = hero_image.offset_top
		var hero_right = hero_image.offset_right
		var hero_bottom = hero_image.offset_bottom
		hero_image.offset_left = hero_left * scale
		hero_image.offset_top = hero_top * scale
		hero_image.offset_right = hero_right * scale
		hero_image.offset_bottom = hero_bottom * scale
	
	# Scale enemy image
	if enemy_image:
		var enemy_left = enemy_image.offset_left
		var enemy_top = enemy_image.offset_top
		var enemy_right = enemy_image.offset_right
		var enemy_bottom = enemy_image.offset_bottom
		enemy_image.offset_left = enemy_left * scale
		enemy_image.offset_top = enemy_top * scale
		enemy_image.offset_right = enemy_right * scale
		enemy_image.offset_bottom = enemy_bottom * scale
	
	# Scale text boxes by adjusting their offsets
	if hero_text_box:
		var current_left = hero_text_box.offset_left
		var current_top = hero_text_box.offset_top
		var current_right = hero_text_box.offset_right
		var current_bottom = hero_text_box.offset_bottom
		hero_text_box.offset_left = current_left * scale
		hero_text_box.offset_top = current_top * scale
		hero_text_box.offset_right = current_right * scale
		hero_text_box.offset_bottom = current_bottom * scale
	
	if enemy_text_box:
		var current_left = enemy_text_box.offset_left
		var current_top = enemy_text_box.offset_top
		var current_right = enemy_text_box.offset_right
		var current_bottom = enemy_text_box.offset_bottom
		enemy_text_box.offset_left = current_left * scale
		enemy_text_box.offset_top = current_top * scale
		enemy_text_box.offset_right = current_right * scale
		enemy_text_box.offset_bottom = current_bottom * scale
	
	# Scale text font sizes
	if hero_text:
		hero_text.add_theme_font_size_override("font_size", int(72 * scale))
	
	if enemy_text:
		enemy_text.add_theme_font_size_override("font_size", int(72 * scale))
	
	# Scale skip button
	if skip_button:
		var current_left = skip_button.offset_left
		var current_top = skip_button.offset_top
		var current_right = skip_button.offset_right
		var current_bottom = skip_button.offset_bottom
		skip_button.offset_left = current_left * scale
		skip_button.offset_top = current_top * scale
		skip_button.offset_right = current_right * scale
		skip_button.offset_bottom = current_bottom * scale
		skip_button.add_theme_font_size_override("font_size", int(56 * scale))


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when Skip button is pressed
func _on_skip_button_pressed() -> void:
	print("⏭️ Skip button pressed - Loading level1...")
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
		push_error("Story: Level1 scene not found at: " + level1_scene_path)


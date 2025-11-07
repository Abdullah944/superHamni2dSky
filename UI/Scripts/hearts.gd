################################################################################
# HEARTS UI CONTROLLER
################################################################################
# Purpose: Displays player health as hearts
# 
# Features:
#   - Shows heart icons representing player health
#   - Each hit removes one heart
#   - Updates in real-time when player takes damage
#   - Positioned under kills counter
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Hearts UI that displays player health as heart icons

# --- Node References ---
@onready var hearts_container: HBoxContainer = $HeartsContainer

# --- Heart Settings ---
@export var heart_texture_path: String = "res://assests/q8heart.png"
var heart_texture: Texture2D = null
var heart_scenes: Array[TextureRect] = []

# --- Health Tracking ---
var max_hearts: int = 0
var current_hearts: int = 0


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize hearts UI and connect to player health"""
	# Load heart texture
	heart_texture = load(heart_texture_path) as Texture2D
	if not heart_texture:
		push_error("Hearts UI: Heart texture not found at: " + heart_texture_path)
		return
	
	# Find player and connect to health component
	var player = get_tree().get_first_node_in_group("player")
	if player and player.has_node("HealthComponent"):
		var health_component = player.get_node("HealthComponent")
		if health_component:
			# Always create 3 hearts (regardless of max_health)
			max_hearts = 3
			
			# Create initial hearts (always 3, all visible)
			_create_hearts(3)
			
			# Set initial hearts to 3 (full health = 3 hearts)
			current_hearts = 3
			max_hearts = 3
			
			# Ensure all 3 hearts are visible
			_update_hearts_display()
			
			# Connect to health signals (don't update on initial health - start with 3 hearts)
			if health_component.has_signal("damage_taken"):
				health_component.damage_taken.connect(_on_damage_taken)
			
			print("✅ Hearts UI: Created ", heart_scenes.size(), " hearts. Showing ", current_hearts, " hearts initially.")
		else:
			push_warning("Hearts UI: Player HealthComponent not found!")
	else:
		push_warning("Hearts UI: Player not found! Hearts won't update.")


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when player takes damage - each hit removes one heart
func _on_damage_taken(amount: float) -> void:
	# Each hit removes exactly one heart (simple system)
	if current_hearts > 0:
		current_hearts -= 1
		print("💔 Heart lost! Remaining hearts: ", current_hearts, "/", max_hearts)
		_update_hearts_display()
	else:
		print("💀 No hearts remaining!")


## Called when player health changes (not used in simple 3-heart system)
func _on_health_changed(old_health: float, new_health: float) -> void:
	# Not used - we use damage_taken instead for simple 1-hit-per-heart system
	pass


################################################################################
# PRIVATE FUNCTIONS
################################################################################

## Create heart sprites - always create 3 hearts
func _create_hearts(count: int) -> void:
	# Clear existing hearts
	_clear_hearts()
	
	# Always create exactly 3 hearts
	var hearts_to_create = 3
	for i in range(hearts_to_create):
		# Create TextureRect for each heart (works properly in Control/HBoxContainer)
		var heart = TextureRect.new()
		heart.texture = heart_texture
		heart.custom_minimum_size = Vector2(28, 28)  # Fixed size for each heart
		heart.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
		heart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		heart.visible = true
		
		# Add directly to HBoxContainer
		hearts_container.add_child(heart)
		heart_scenes.append(heart)
		
		print("🫀 Created heart ", i, " - visible: ", heart.visible, " size: ", heart.custom_minimum_size)
	
	# Set container spacing to separate hearts
	hearts_container.add_theme_constant_override("separation", 5)  # 5px spacing between hearts
	
	max_hearts = hearts_to_create
	current_hearts = hearts_to_create
	
	# Ensure all hearts are visible
	_update_hearts_display()
	
	print("✅ Created ", hearts_to_create, " hearts. Container children: ", hearts_container.get_child_count())


## Clear all heart sprites
func _clear_hearts() -> void:
	for heart in heart_scenes:
		if is_instance_valid(heart):
			heart.queue_free()
	heart_scenes.clear()


## Update hearts display based on current health
func _update_hearts_display() -> void:
	# Show/hide hearts based on current hearts count
	# Ensure we have 3 heart sprites
	if heart_scenes.size() != 3:
		print("⚠️ Warning: Expected 3 hearts but found ", heart_scenes.size())
		return
	
	# Show/hide hearts: first current_hearts are visible, rest are hidden
	for i in range(3):
		if i < current_hearts:
			heart_scenes[i].visible = true
		else:
			heart_scenes[i].visible = false

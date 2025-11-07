################################################################################
# FOLLOW CAMERA SCRIPT
################################################################################
# Purpose: Camera that follows player vertically but locks horizontally
# 
# Features:
#   - Follows player Y position (vertical movement)
#   - Locks X position to center (prevents horizontal shifting)
#   - Smooth camera movement
#   - Configurable offset
#
# Usage:
#   Attach this script to a Camera2D node as child of player
#   Camera will follow player up/down but stay centered horizontally
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Camera2D

## Camera that follows player vertically but locks horizontally

# --- Exported Variables ---
@export var locked_x_position: float = 0.0  ## X position to lock camera at (center)
@export var follow_y: bool = true  ## Follow player Y position
@export var follow_x: bool = false  ## Follow player X position (disabled for vertical shooter)


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize camera position"""
	# Enable top_level so camera isn't affected by parent's transform
	top_level = true
	
	# Lock X position immediately
	global_position.x = locked_x_position


func _process(_delta: float) -> void:
	"""Update camera position to follow player"""
	var parent = get_parent()
	
	if not parent:
		return
	
	# Get parent (player) global position
	var parent_pos = parent.global_position
	
	# Calculate desired camera position
	var target_pos = global_position
	
	# Follow Y position (vertical movement)
	if follow_y:
		target_pos.y = parent_pos.y
	
	# Lock X position to prevent horizontal shifting
	if follow_x:
		target_pos.x = parent_pos.x
	else:
		# Lock X to center (world origin X = 0)
		target_pos.x = locked_x_position
	
	# Update global position (top_level allows us to set this independently)
	global_position = target_pos


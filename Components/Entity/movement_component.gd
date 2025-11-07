################################################################################
# MOVEMENT COMPONENT
################################################################################
# Purpose: Reusable movement system for any CharacterBody2D entity
# 
# Features:
#   - Player input-based movement
#   - AI/programmatic movement control
#   - Configurable speed
#   - Customizable input action names
#   - Automatic velocity calculation and application
#
# Usage:
#   1. Add as child of CharacterBody2D
#   2. For player: Set use_input = true (default)
#   3. For AI/enemies: Set use_input = false and use set_direction()
#   4. Adjust speed in Inspector as needed
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node
class_name MovementComponent

## Reusable movement component for any CharacterBody2D
## Handles input-based movement with customizable speed and controls

# --- Exported Variables (Configurable in Inspector) ---
@export var speed: float = 300.0  ## Movement speed in pixels per second
@export var use_input: bool = true  ## True for player control, false for AI/manual control

## Input action names for movement (customizable for different control schemes)
@export var input_actions: Dictionary = {
	"up": "move_up",
	"down": "move_down",
	"left": "move_left",
	"right": "move_right"
}

# --- Internal References ---
var character_body: CharacterBody2D  ## Reference to parent CharacterBody2D

# --- Movement State ---
var movement_direction: Vector2 = Vector2.ZERO  ## Current movement direction


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize component and get reference to parent CharacterBody2D"""
	# Get reference to parent node (must be CharacterBody2D)
	if get_parent() is CharacterBody2D:
		character_body = get_parent()
	else:
		# Error if parent is not the correct type
		push_error("MovementComponent must be a child of CharacterBody2D!")


func _physics_process(_delta: float) -> void:
	"""Handle movement every physics frame"""
	# Don't process if parent reference is invalid
	if not character_body:
		return
	
	# Get movement direction based on control mode
	if use_input:
		# Player input mode: read from input actions
		movement_direction = _get_input_direction()
	# else: AI mode, direction is set manually via set_direction()
	
	# Calculate velocity (normalize to prevent faster diagonal movement)
	character_body.velocity = movement_direction.normalized() * speed
	
	# Apply movement using Godot's built-in collision handling
	character_body.move_and_slide()


################################################################################
# PRIVATE FUNCTIONS
################################################################################

## Get movement direction from player input
## Returns a Vector2 representing the input direction
func _get_input_direction() -> Vector2:
	var direction := Vector2.ZERO
	
	# Check for touch input first (mobile)
	var touch_controller = get_tree().get_first_node_in_group("touch_controller")
	if touch_controller and touch_controller.has_method("get_movement_direction"):
		var touch_direction = touch_controller.get_movement_direction()
		if touch_direction.length() > 0:
			return touch_direction
	
	# Fallback to keyboard input (desktop)
	# Horizontal movement (left/right)
	# Get difference between right and left input strengths
	direction.x = Input.get_action_strength(input_actions["right"]) - Input.get_action_strength(input_actions["left"])
	
	# Vertical movement (up/down)
	# Get difference between down and up input strengths
	direction.y = Input.get_action_strength(input_actions["down"]) - Input.get_action_strength(input_actions["up"])
	
	return direction


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Set movement direction manually (useful for AI/enemies)
## direction: The direction vector to move in
func set_direction(direction: Vector2) -> void:
	movement_direction = direction


## Stop all movement immediately
func stop() -> void:
	movement_direction = Vector2.ZERO


## Get current movement direction
## Returns the current direction vector
func get_direction() -> Vector2:
	return movement_direction


## Check if currently moving
## Returns true if entity is moving, false if stationary
func is_moving() -> bool:
	return movement_direction.length() > 0

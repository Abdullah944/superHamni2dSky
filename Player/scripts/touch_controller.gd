################################################################################
# TOUCH CONTROLLER
################################################################################
# Purpose: Handles touch input for mobile devices (iPhone)
# 
# Features:
#   - Touch screen to shoot
#   - Drag/swipe for movement (up, down, left, right)
#   - Works alongside keyboard controls
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node

## Touch controller for mobile devices

# --- Touch State ---
var touch_start_pos: Vector2 = Vector2.ZERO
var touch_current_pos: Vector2 = Vector2.ZERO
var is_touching: bool = false
var touch_drag_threshold: float = 20.0  # Minimum distance to register drag

# --- Output Signals ---
signal movement_direction_changed(direction: Vector2)
signal shoot_pressed
signal shoot_released

# --- Movement State ---
var current_movement: Vector2 = Vector2.ZERO


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize touch controller"""
	# Add to touch_controller group for easy access
	add_to_group("touch_controller")
	# Ensure we can receive input
	set_process_input(true)
	set_process(true)


func _input(event: InputEvent) -> void:
	"""Handle touch input events"""
	# Handle touch events
	if event is InputEventScreenTouch:
		_handle_screen_touch(event as InputEventScreenTouch)
	elif event is InputEventScreenDrag:
		_handle_screen_drag(event as InputEventScreenDrag)


func _process(_delta: float) -> void:
	"""Update continuous shooting while touching"""
	if is_touching:
		# Emit shoot signal continuously while touching
		shoot_pressed.emit()


################################################################################
# TOUCH HANDLING
################################################################################

## Handle touch down/up events
func _handle_screen_touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		# Touch started
		is_touching = true
		touch_start_pos = event.position
		touch_current_pos = event.position
	else:
		# Touch ended
		is_touching = false
		touch_start_pos = Vector2.ZERO
		touch_current_pos = Vector2.ZERO
		current_movement = Vector2.ZERO
		movement_direction_changed.emit(Vector2.ZERO)
		shoot_released.emit()


## Handle touch drag events
func _handle_screen_drag(event: InputEventScreenDrag) -> void:
	if not is_touching:
		return
	
	touch_current_pos = event.position
	
	# Calculate drag distance
	var drag_delta = touch_current_pos - touch_start_pos
	
	# Only register movement if dragged enough
	if drag_delta.length() < touch_drag_threshold:
		current_movement = Vector2.ZERO
		movement_direction_changed.emit(Vector2.ZERO)
		return
	
	# Calculate movement direction from drag
	var movement = drag_delta.normalized()
	
	# Limit movement to 8 directions (up, down, left, right, diagonals)
	# Snap to nearest cardinal/diagonal direction
	var angle = atan2(movement.y, movement.x)
	var snapped_angle = round(angle / (PI / 4)) * (PI / 4)
	current_movement = Vector2(cos(snapped_angle), sin(snapped_angle))
	
	# Emit movement direction
	movement_direction_changed.emit(current_movement)


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Get current movement direction from touch
func get_movement_direction() -> Vector2:
	return current_movement


## Check if touching (for shooting)
func is_touching_screen() -> bool:
	return is_touching


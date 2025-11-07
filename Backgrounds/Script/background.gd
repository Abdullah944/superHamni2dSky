################################################################################
# SCROLLING BACKGROUND
################################################################################
# Purpose: Creates infinite scrolling background for vertical shooter games
# 
# Features:
#   - Seamless looping background
#   - Configurable scroll speed
#   - Automatic positioning of background tiles
#   - No visible seams or gaps
#
# How It Works:
#   Uses two background sprites positioned vertically.
#   As they scroll down, when one moves off-screen,
#   it teleports to the top, creating infinite scrolling.
#
# Required Child Nodes:
#   - Level1Bk: First background sprite
#   - Level1Bk2: Second background sprite (must be identical)
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node2D

## Scrolling background controller
## Creates seamless infinite scrolling effect for vertical levels

# --- Exported Variables (Configurable in Inspector) ---
@export var scroll_speed: float = 300.0  ## Speed of background scrolling (pixels per second)

# --- Internal State ---
var bg_height: float  ## Height of one background sprite (calculated on ready)
var is_boss_mode: bool = false  ## Track if we're in boss mode
var canvas_layer: CanvasLayer = null  ## Canvas layer for side bars
var left_bar: ColorRect = null  ## Left side bar for boss screen
var right_bar: ColorRect = null  ## Right side bar for boss screen


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize background positioning and calculate dimensions"""
	# Validate that required child nodes exist
	if not $Level1Bk or not $Level1Bk2:
		push_error("Background nodes not found! Check names Level1Bk and Level1Bk2.")
		return

	# Calculate the height of the background sprite
	# Takes into account the texture size and any scaling applied
	bg_height = $Level1Bk.texture.get_height() * $Level1Bk.scale.y
	
	# Get viewport to calculate proper starting position
	var viewport = get_viewport()
	var screen_height = 844.0  # Default iPhone height
	if viewport:
		screen_height = viewport.get_visible_rect().size.y
	
	# With camera at y=100 (following player), visible area is:
	# Top: 100 - screen_height/2, Bottom: 100 + screen_height/2
	# Position first background to start at top of visible area
	# Note: Sprite2D position is center, so we add half height
	var camera_y = 100.0  # Initial camera Y position (where player starts)
	var visible_top = camera_y - screen_height / 2.0
	var start_y = visible_top + bg_height / 2.0

	# Position first background so its top edge starts at visible area top
	$Level1Bk.position = Vector2(0, start_y)
	
	# Position second background directly above the first
	# This creates seamless connection when scrolling
	$Level1Bk2.position = Vector2(0, start_y - bg_height)


func _process(delta: float) -> void:
	"""Update background positions for scrolling effect"""
	if is_boss_mode:
		return  # Don't scroll in boss mode
	
	# Get viewport to check screen bounds
	var viewport = get_viewport()
	var screen_height = 844.0
	if viewport:
		screen_height = viewport.get_visible_rect().size.y
	
	# Get camera position to determine visible area
	var camera_y = 100.0  # Default camera Y
	var camera = viewport.get_camera_2d() if viewport else null
	if camera:
		camera_y = camera.global_position.y
	
	var visible_bottom = camera_y + screen_height / 2.0
	
	# Move both backgrounds downward at the scroll speed
	# Delta time ensures consistent speed regardless of framerate
	$Level1Bk.position.y += scroll_speed * delta
	$Level1Bk2.position.y += scroll_speed * delta

	# Check if first background moved completely off-screen (bottom)
	# Teleport it when it's fully below the visible area
	if $Level1Bk.position.y >= visible_bottom + bg_height / 2.0:
		# Teleport it above the second background
		# Position it so there's no gap
		$Level1Bk.position.y = $Level1Bk2.position.y - bg_height

	# Check if second background moved completely off-screen (bottom)
	if $Level1Bk2.position.y >= visible_bottom + bg_height / 2.0:
		# Teleport it above the first background
		$Level1Bk2.position.y = $Level1Bk.position.y - bg_height


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Set the scrolling speed
## speed: New scroll speed in pixels per second
func set_scroll_speed(speed: float) -> void:
	scroll_speed = speed


## Get current scroll speed
## Returns the current scroll speed value
func get_scroll_speed() -> float:
	return scroll_speed


## Pause scrolling
func pause_scrolling() -> void:
	set_process(false)


## Resume scrolling
func resume_scrolling() -> void:
	set_process(true)


## Switch background texture to boss background
## texture_path: Path to the boss background texture (e.g., "res://Backgrounds/bossBackground/levelOneBossBK.png")
func switch_to_boss_background(texture_path: String) -> void:
	"""Switch to boss background texture and hide second sprite (use only one image)"""
	if not $Level1Bk or not $Level1Bk2:
		push_error("Background nodes not found! Cannot switch texture.")
		return
	
	# Load boss background texture
	var boss_texture = load(texture_path) as Texture2D
	if not boss_texture:
		push_error("Failed to load boss background texture: ", texture_path)
		return
	
	# Apply texture to first background sprite only
	$Level1Bk.texture = boss_texture
	# Hide second background sprite to use only one image
	$Level1Bk2.visible = false
	
	# Make boss background taller vertically and wider horizontally
	var original_scale_x = $Level1Bk.scale.x
	var original_scale_y = $Level1Bk.scale.y
	$Level1Bk.scale = Vector2(original_scale_x * 1.2, original_scale_y * 2.0)  # 20% wider, 2x taller
	
	# Get viewport to calculate proper positioning
	var viewport = get_viewport()
	var screen_height = 844.0
	if viewport:
		screen_height = viewport.get_visible_rect().size.y
	
	var camera_y = 100.0
	var camera = viewport.get_camera_2d() if viewport else null
	if camera:
		camera_y = camera.global_position.y
	
	# Position background to fill screen properly
	var visible_top = camera_y - screen_height / 2.0
	var bg_height = $Level1Bk.texture.get_height() * $Level1Bk.scale.y
	$Level1Bk.position = Vector2(0, visible_top + bg_height / 2.0)
	
	is_boss_mode = true
	
	# Create side bars with color #f9b3f0
	_create_side_bars()
	
	print("🎨 Background switched to boss background: ", texture_path)


## Switch background texture back to normal
## texture_path: Path to the normal background texture
func switch_to_normal_background(texture_path: String) -> void:
	"""Switch both background sprites back to normal background texture"""
	if not $Level1Bk or not $Level1Bk2:
		push_error("Background nodes not found! Cannot switch texture.")
		return
	
	# Load normal background texture
	var normal_texture = load(texture_path) as Texture2D
	if not normal_texture:
		push_error("Failed to load normal background texture: ", texture_path)
		return
	
	# Apply texture to both background sprites
	$Level1Bk.texture = normal_texture
	$Level1Bk2.texture = normal_texture
	
	# Restore normal scale (0.24414063 is normal X, 0.6 is normal Y scale)
	var normal_scale_x = 0.24414063
	var normal_scale_y = 0.6
	$Level1Bk.scale = Vector2(normal_scale_x, normal_scale_y)
	$Level1Bk2.scale = $Level1Bk.scale
	
	# Show second background sprite again for scrolling
	$Level1Bk2.visible = true
	
	# Reposition backgrounds for scrolling
	var viewport = get_viewport()
	var screen_height = 844.0
	if viewport:
		screen_height = viewport.get_visible_rect().size.y
	
	var camera_y = 100.0
	var camera = viewport.get_camera_2d() if viewport else null
	if camera:
		camera_y = camera.global_position.y
	
	bg_height = $Level1Bk.texture.get_height() * $Level1Bk.scale.y
	var visible_top = camera_y - screen_height / 2.0
	var start_y = visible_top + bg_height / 2.0
	
	$Level1Bk.position = Vector2(0, start_y)
	$Level1Bk2.position = Vector2(0, start_y - bg_height)
	
	is_boss_mode = false
	
	# Remove side bars
	_remove_side_bars()
	
	print("🎨 Background switched to normal background: ", texture_path)


################################################################################
# HELPER FUNCTIONS
################################################################################

## Create side bars for boss screen
func _create_side_bars() -> void:
	"""Create left and right side bars with the specified color"""
	# Get viewport size for positioning
	var viewport = get_viewport()
	if not viewport:
		push_error("Cannot get viewport for side bars!")
		return
	
	var visible_rect = viewport.get_visible_rect()
	var screen_size = visible_rect.size
	
	# Color: Red color for side bars
	var bar_color = Color.RED
	
	# Create CanvasLayer for Control nodes
	canvas_layer = CanvasLayer.new()
	add_child(canvas_layer)
	
	# Create a Control node as parent for proper anchoring
	var control_parent = Control.new()
	control_parent.set_anchors_preset(Control.PRESET_FULL_RECT)
	control_parent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	canvas_layer.add_child(control_parent)
	
	# Calculate bar width (smaller red lines - using 3% of screen width or max 30px)
	var bar_width = min(30, screen_size.x * 0.03)
	
	# Create left bar
	left_bar = ColorRect.new()
	left_bar.color = bar_color
	left_bar.position = Vector2(0, 0)
	left_bar.size = Vector2(bar_width, screen_size.y)
	left_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control_parent.add_child(left_bar)
	
	# Create right bar
	right_bar = ColorRect.new()
	right_bar.color = bar_color
	right_bar.position = Vector2(screen_size.x - bar_width, 0)
	right_bar.size = Vector2(bar_width, screen_size.y)
	right_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	control_parent.add_child(right_bar)


## Remove side bars when switching back to normal
func _remove_side_bars() -> void:
	"""Remove the side bars"""
	if canvas_layer:
		canvas_layer.queue_free()
		canvas_layer = null
		left_bar = null
		right_bar = null

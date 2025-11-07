################################################################################
# BOSS ENEMY CONTROLLER
################################################################################
# Purpose: Boss enemy that appears after 100 small enemy kills
# 
# Features:
#   - 100 health points (takes 100 hits to kill)
#   - Moves around screen but never leaves bounds
#   - Phase system: After 50 hits, becomes enraged (red, shoots enemies)
#   - Ignores collisions with small enemies (doesn't get stuck)
#   - Uses component-based architecture
#   - Can shoot small enemies toward player when enraged
#
# Behavior:
#   1. Spawns when boss trigger activated (100 kills)
#   2. Moves in a pattern (side to side, up and down)
#   3. Stays within screen boundaries (doesn't go off-screen)
#   4. Takes 1 damage per bullet hit (so 100 hits to kill)
#   5. At 50 hits: Becomes enraged (red color, starts shooting enemies)
#   6. Despawns when health reaches zero
#
# Components Used:
#   - MovementComponent: Handles movement AI
#   - HealthComponent: Manages boss health (100 HP)
#   - ShootingComponent: Shoots small enemies when enraged
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends CharacterBody2D

## Boss enemy that moves around screen and must be defeated

# --- Signals ---
signal boss_killed  ## Emitted when boss is defeated
signal boss_damaged(amount: float)  ## Emitted when boss takes damage (for score tracking)

# --- Component References ---
@onready var movement_component: MovementComponent = $MovementComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var sprite: Sprite2D = $Sprite2D
@onready var screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D
@onready var shooting_component: ShootingComponent = $ShootingComponent  ## For shooting enemies (if added)

# --- Boss Settings ---
@export var move_speed: float = 250.0  ## Speed of boss movement (pixels/second) - increased for faster movement
@export var pattern_change_interval: float = 3.0  ## Seconds before switching to a new pattern
@export var movement_range: float = 200.0  ## How far boss can move from center
@export var score_per_hit: int = 10  ## Points awarded per hit
@export var kill_bonus: int = 500  ## Points awarded for defeating boss
@export var debug_mode: bool = true  ## Verbose debug prints

# --- Phase System ---
@export var enrage_hit_threshold: int = 50  ## Hits needed to trigger enrage phase
var hit_count: int = 0  ## Track number of hits taken
var is_enraged: bool = false  ## Track if boss is in enraged phase
var enemy_shoot_cooldown: float = 0.0  ## Cooldown for shooting enemies
@export var enemy_shoot_interval: float = 2.0  ## Seconds between enemy shots when enraged
@export var enemy_scene: PackedScene  ## Small enemy scene to shoot (set in inspector)

# --- Internal State ---
var is_dead: bool = false  ## Track if boss is already dead
var screen_bounds: Rect2  ## Calculated screen bounds to keep boss on screen
var spawn_position: Vector2  ## Where boss spawned (center point for movement)
var movement_timer: float = 0.0  ## Timer for movement pattern
var pattern_timer: float = 0.0  ## Timer for pattern switching
var current_direction: Vector2 = Vector2(1, 0)  ## Current movement direction
var screen_center: Vector2  ## Center of screen for movement calculations
var player_reference: Node = null  ## Reference to player for shooting enemies at them
var normal_color: Color = Color.WHITE  ## Normal sprite color (stored for enrage transition)
var current_pattern: String = ""  ## Current movement pattern name
var pattern_state: Dictionary = {}  ## State variables for current pattern

# --- Flash Effect ---
var flash_tween: Tween = null  ## Tween for flash animation
var is_flashing: bool = false  ## Track if currently flashing


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize boss and configure components"""
	# Configure movement component for AI control
	if movement_component:
		movement_component.use_input = false  # Not player-controlled
		movement_component.speed = move_speed
	
	# Connect health component signals
	if health_component:
		health_component.died.connect(_on_died)
		health_component.damage_taken.connect(_on_damage_taken)
	
	# Connect screen visibility signals
	if screen_notifier:
		screen_notifier.screen_entered.connect(_on_screen_entered)
	
	# Store spawn position as center point
	spawn_position = global_position
	
	# Store normal sprite color
	if sprite:
		normal_color = sprite.modulate
	
	# Add boss to "boss" group for easy finding
	add_to_group("boss")
	
	# Find player reference for shooting enemies at them
	player_reference = get_tree().get_first_node_in_group("player")
	
	# Collision layers configured in scene:
	# Boss: collision_layer=4, collision_mask=1 (only collides with walls/player)
	# Small enemies: collision_layer=2, collision_mask=1 (only collides with walls/player)
	# This prevents boss and small enemies from colliding with each other
	
	# Calculate screen bounds
	_calculate_screen_bounds()
	
	# Initialize with random pattern and ensure valid starting direction
	_select_random_pattern()
	current_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-0.3, 0.3)).normalized()
	if movement_component:
		movement_component.set_direction(current_direction)
	
	# Removed debug logging


func _physics_process(delta: float) -> void:
	"""Handle boss movement, boundary checking, and enemy shooting"""
	if is_dead:
		return
	
	# Don't switch patterns - always use chase_retreat to approach/retreat from player
	# The chase_retreat pattern handles its own phase switching internally
	
	# Update movement pattern
	_update_movement_pattern(delta)
	
	# Apply boundary constraints (keep boss on screen)
	_enforce_screen_bounds()
	
	# If enraged, shoot enemies toward player
	if is_enraged:
		_update_enemy_shooting(delta)


################################################################################
# MOVEMENT PATTERNS
################################################################################

## Select a random movement pattern
func _select_random_pattern() -> void:
	# Always use chase_retreat pattern to ensure boss moves toward and away from player
	current_pattern = "chase_retreat"
	
	# Reset pattern state (will be initialized in _update_chase_retreat_pattern if needed)
	pattern_state = {
		"phase": 0,  # 0 = approaching, 1 = retreating
		"approach_distance": 150.0,
		"retreat_distance": 250.0
	}
	
	movement_timer = 0.0


## Update boss movement based on selected pattern
func _update_movement_pattern(delta: float) -> void:
	if not movement_component:
		return
	
	movement_timer += delta
	
	match current_pattern:
		"right_left":
			_update_right_left_pattern(delta)
		
		"forward_backward":
			_update_forward_backward_pattern(delta)
		
		"loop_down_up":
			_update_loop_down_up_pattern(delta)
		
		"chase_retreat":
			_update_chase_retreat_pattern(delta)
		
		_:
			# Fallback: random floating
			if not "random_float_time" in pattern_state or movement_timer >= pattern_state["random_float_time"]:
				pattern_state["random_float_time"] = movement_timer + randf_range(2.0, 4.0)
				pattern_state["random_float_dir"] = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
			var base_dir = pattern_state.get("random_float_dir", Vector2(0.7, 0.7))
			var oscillation = Vector2(sin(movement_timer), cos(movement_timer * 0.7)) * 0.3
			current_direction = (base_dir + oscillation).normalized()
	
	# Ensure direction is valid (not zero length)
	if current_direction.length() < 0.1:
		# If direction is too small or zero, pick a random one
		current_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)).normalized()
	
	# Apply direction to movement component
	movement_component.set_direction(current_direction.normalized())
	
	# Removed frequent debug logging to improve performance


## Right-Left movement pattern (random)
func _update_right_left_pattern(delta: float) -> void:
	# Random horizontal oscillation with some vertical movement
	var speed = 1.5 + randf() * 0.5  # Random speed variation
	if not "direction_change_time" in pattern_state or movement_timer >= pattern_state["direction_change_time"]:
		# Pick new random direction every 2-4 seconds
		pattern_state["direction_change_time"] = movement_timer + randf_range(2.0, 4.0)
		pattern_state["random_dir"] = Vector2(randf_range(-1.0, 1.0), randf_range(0.2, 0.5)).normalized()
	
	var horizontal_oscillation = sin(movement_timer * speed)
	var base_direction = pattern_state.get("random_dir", Vector2(1, 0.3))
	# Ensure direction is strong enough (not zero)
	var dir = (Vector2(horizontal_oscillation * 0.8, base_direction.y * 0.4))
	if dir.length() < 0.1:
		dir = Vector2(1, 0.3)
	current_direction = dir.normalized()


## Forward-Backward movement pattern (random vertical)
func _update_forward_backward_pattern(delta: float) -> void:
	# Random vertical oscillation with some horizontal drift
	var speed = 1.2 + randf() * 0.6
	if not "direction_change_time" in pattern_state or movement_timer >= pattern_state["direction_change_time"]:
		# Change direction every 2-4 seconds
		pattern_state["direction_change_time"] = movement_timer + randf_range(2.0, 4.0)
		pattern_state["random_dir"] = Vector2(randf_range(-0.5, 0.5), randf_range(-1.0, 1.0)).normalized()
	
	var vertical_oscillation = sin(movement_timer * speed)
	var base_direction = pattern_state.get("random_dir", Vector2(0.3, 1))
	# Ensure direction is strong enough
	var dir = (Vector2(base_direction.x * 0.5, vertical_oscillation * 0.8))
	if dir.length() < 0.1:
		dir = Vector2(0.3, 1)
	current_direction = dir.normalized()


## Loop down and up pattern (random loops)
func _update_loop_down_up_pattern(delta: float) -> void:
	# Random looping motion
	if not "loop_center" in pattern_state:
		pattern_state["loop_center"] = global_position
		pattern_state["loop_radius"] = randf_range(100.0, 200.0)
		pattern_state["loop_speed"] = 0.5 + randf() * 0.5
	
	var loop_speed = pattern_state["loop_speed"]
	var loop_radius = pattern_state["loop_radius"]
	var center = pattern_state["loop_center"]
	
	# Create figure-8 or looping pattern
	var t = movement_timer * loop_speed
	var x_offset = sin(t) * loop_radius
	var y_offset = sin(t * 2.0) * (loop_radius * 0.5)
	
	# Calculate direction based on the loop
	var target_x = center.x + x_offset
	var target_y = center.y + y_offset
	var target_pos = Vector2(target_x, target_y)
	
	current_direction = (target_pos - global_position).normalized()
	
	# Change loop center every 4-6 seconds for more randomness
	if not "center_change_time" in pattern_state or movement_timer >= pattern_state["center_change_time"]:
		pattern_state["center_change_time"] = movement_timer + randf_range(4.0, 6.0)
		pattern_state["loop_center"] = Vector2(
			spawn_position.x + randf_range(-100.0, 100.0),
			spawn_position.y + randf_range(-100.0, 100.0)
		)
		pattern_state["loop_radius"] = randf_range(100.0, 200.0)
		pattern_state["loop_speed"] = 0.5 + randf() * 0.5


## Chase and retreat pattern - boss approaches hero then retreats
func _update_chase_retreat_pattern(delta: float) -> void:
	if not player_reference:
		# Fallback if no player
		current_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)).normalized()
		return
	
	var player_pos = player_reference.global_position
	var boss_pos = global_position
	var distance_to_player = boss_pos.distance_to(player_pos)
	
	# Initialize pattern state if needed
	if not "phase" in pattern_state:
		pattern_state["phase"] = 0  # 0 = approaching, 1 = retreating
		pattern_state["approach_distance"] = 150.0  # How close to get before retreating
		pattern_state["retreat_distance"] = 250.0  # How far to retreat before approaching again
	
	var phase = pattern_state["phase"]
	var approach_dist = pattern_state["approach_distance"]
	var retreat_dist = pattern_state["retreat_distance"]
	
	# Phase 0: Approach player
	if phase == 0:
		var dir_to_player = (player_pos - boss_pos).normalized()
		current_direction = dir_to_player
		
		# If close enough, switch to retreat phase
		if distance_to_player <= approach_dist:
			pattern_state["phase"] = 1
			pattern_state["retreat_start_pos"] = boss_pos
	
	# Phase 1: Retreat from player
	elif phase == 1:
		var dir_away_from_player = (boss_pos - player_pos).normalized()
		current_direction = dir_away_from_player
		
		# If far enough, switch back to approach phase
		if distance_to_player >= retreat_dist:
			pattern_state["phase"] = 0


## Keep boss within screen boundaries (but allow movement toward player)
func _enforce_screen_bounds() -> void:
	# Get current position
	var pos = global_position
	
	# Only clamp horizontally - allow vertical movement to reach player
	var clamped_x = clamp(pos.x, screen_bounds.position.x, screen_bounds.position.x + screen_bounds.size.x)
	
	# Clamp Y but with more lenient bounds for vertical movement
	var clamped_y = clamp(pos.y, screen_bounds.position.y, screen_bounds.position.y + screen_bounds.size.y)
	
	# Check if boss is at or near the boundary
	var margin = 30.0  # Margin for boundary detection
	var at_right_edge = pos.x >= (screen_bounds.position.x + screen_bounds.size.x - margin)
	var at_left_edge = pos.x <= (screen_bounds.position.x + margin)
	var at_top_edge = pos.y <= (screen_bounds.position.y + margin)
	var at_bottom_edge = pos.y >= (screen_bounds.position.y + screen_bounds.size.y - margin)
	
	# If at horizontal edges, reverse X direction
	if at_right_edge:
		current_direction.x = -abs(current_direction.x)
	elif at_left_edge:
		current_direction.x = abs(current_direction.x)
	
	# For vertical edges, allow boss to continue in chase_retreat pattern direction
	# Don't force reverse if boss is following player
	if current_pattern == "chase_retreat" and player_reference:
		var player_pos = player_reference.global_position
		var distance = pos.distance_to(player_pos)
		var phase = pattern_state.get("phase", 0)
		
		# If approaching (phase 0) and at top edge but player is below, allow moving down
		if at_top_edge and phase == 0 and player_pos.y > pos.y:
			# Allow downward movement to reach player
			clamped_y = max(clamped_y, pos.y)  # Don't clamp up if trying to reach player
		
		# If retreating (phase 1) and at bottom edge, allow moving up
		if at_bottom_edge and phase == 1 and player_pos.y < pos.y:
			# Allow upward movement to retreat
			clamped_y = min(clamped_y, pos.y)  # Don't clamp down if trying to retreat
	else:
		# For other patterns or no player, normal edge handling
		if at_top_edge:
			current_direction.y = abs(current_direction.y)
		elif at_bottom_edge:
			current_direction.y = -abs(current_direction.y)
	
	# Clamp position
	pos.x = clamped_x
	pos.y = clamped_y
	
	# Update position
	global_position = pos
	
	# Ensure direction is valid before normalizing
	if current_direction.length() < 0.1:
		current_direction = Vector2(randf_range(-1.0, 1.0), randf_range(-0.5, 0.5)).normalized()
	else:
		current_direction = current_direction.normalized()
	
	# Update movement component direction
	if movement_component:
		movement_component.set_direction(current_direction)


## Calculate screen bounds based on viewport
func _calculate_screen_bounds() -> void:
	# Get viewport size
	var viewport = get_viewport()
	if not viewport:
		# Fallback: use fixed bounds if viewport not available
		screen_bounds = Rect2(-200, -400, 400, 800)
		if debug_mode:
			print("[BOSS BOUNDS] Using fallback bounds: ", screen_bounds)
		return
	
	var viewport_size = viewport.get_visible_rect().size
	
	# Calculate bounds (with margin to keep boss visible)
	# Use camera position if available, otherwise use world origin
	var camera = viewport.get_camera_2d()
	var center_x = 0.0
	var center_y = 0.0
	
	if camera:
		center_x = camera.global_position.x
		center_y = camera.global_position.y
	
	var margin_x = 80.0  # Larger margin from screen edges horizontally to prevent getting stuck
	var margin_y_top = 200.0  # Much larger margin from top edge - allow boss to move down
	var margin_y_bottom = 200.0  # Larger margin at bottom - allow boss to reach player
	
	var half_width = (viewport_size.x / 2.0) - margin_x
	var top_bound = center_y - (viewport_size.y / 2.0) + margin_y_top
	var bottom_bound = center_y + (viewport_size.y / 2.0) - margin_y_bottom
	
	# Allow boss to move much lower to reach player level
	screen_bounds = Rect2(
		center_x - half_width,  # Left bound
		top_bound,              # Top bound
		half_width * 2,        # Width
		bottom_bound - top_bound  # Height (from top to bottom bound)
	)
	
	# Removed debug logging


################################################################################
# ENRAGE PHASE & ENEMY SHOOTING
################################################################################

## Update enemy shooting when enraged
func _update_enemy_shooting(delta: float) -> void:
	if not is_enraged or not enemy_scene:
		return
	
	# Update cooldown
	enemy_shoot_cooldown -= delta
	
	# Shoot enemy if cooldown expired
	if enemy_shoot_cooldown <= 0.0:
		_shoot_enemy_at_player()
		enemy_shoot_cooldown = enemy_shoot_interval


## Shoot a small enemy toward the player
func _shoot_enemy_at_player() -> void:
	if not enemy_scene or not player_reference:
		return
	
	# Create enemy instance
	var enemy = enemy_scene.instantiate()
	
	# Position enemy to the side or behind boss, not in front
	# Spawn offset should be to the sides to avoid blocking
	var spawn_offset = Vector2(randf_range(-40, 40), randf_range(10, 30))  # Behind boss
	enemy.global_position = global_position + spawn_offset
	
	# Add to scene (this triggers _ready() immediately)
	get_tree().current_scene.add_child(enemy)
	
	# Wait one frame to ensure enemy is fully initialized
	await get_tree().process_frame
	
	# Calculate direction toward player (recalculate after position is set)
	var player_pos = player_reference.global_position
	var direction = (player_pos - enemy.global_position).normalized()
	
	# Ensure direction is meaningful (not zero)
	if direction.length() < 0.1:
		direction = Vector2(randf_range(-0.5, 0.5), 1.0).normalized()
	
	# Set enemy movement direction toward player
	# Use set_move_direction which enables custom direction mode and increases speed
	if enemy.has_method("set_move_direction"):
		enemy.set_move_direction(direction)
	else:
		# Fallback: directly set movement component if method doesn't exist
		if enemy.has_node("MovementComponent"):
			var movement = enemy.get_node("MovementComponent") as MovementComponent
			if movement:
				movement.set_direction(direction)
	
	if debug_mode:
		print("[BOSS SHOOT ENEMY] spawned at ", enemy.global_position, " toward player at ", player_pos)


## Helper method to set enemy direction after it's fully ready
func _set_enemy_direction(enemy: Node, direction: Vector2) -> void:
	if is_instance_valid(enemy) and enemy.has_method("set_move_direction"):
		enemy.set_move_direction(direction)


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when boss takes damage (flash effect and phase check)
func _on_damage_taken(amount: float) -> void:
	# Override damage to 1 (boss takes 1 damage per hit for 100 hits total)
	# This ensures boss needs exactly 100 hits to kill
	# Note: Health component already applies damage, so we track hits manually
	hit_count += 1
	
	# Always emit damage signal for score tracking
	boss_damaged.emit(score_per_hit)
	
	# Check if we should enter enrage phase (50 hits)
	if hit_count >= enrage_hit_threshold and not is_enraged:
		_enter_enrage_phase()
	
	# Skip visual effects if already dead or flashing
	if is_dead or is_flashing:
		return
	
	# Create flash effect
	_flash_white()
	
	if debug_mode:
		print("[BOSS DAMAGED] hits=", hit_count, "/100 health=", health_component.get_current_health(), "/", health_component.max_health)


## Enter enrage phase (after 50 hits)
func _enter_enrage_phase() -> void:
	is_enraged = true
	
	# Change color to red (slight red tint)
	if sprite:
		# Create red tint effect
		sprite.modulate = Color(1.2, 0.6, 0.6, 1.0)  # Red tint
	
	if debug_mode:
		print("🔥 BOSS ENRAGED! Hits: ", hit_count, " | Starting to shoot enemies!")
	
	# Start shooting enemies immediately
	if enemy_scene:
		enemy_shoot_cooldown = 0.0  # Shoot immediately


## Called when boss health reaches zero
func _on_died() -> void:
	# Prevent double-counting
	if is_dead:
		return
	
	is_dead = true
	
	# TODO: Add boss death effects
	# Ideas:
	#   - Play dramatic explosion animation
	#   - Spawn large particle effects
	#   - Play victory sound
	#   - Show victory message
	#   - Transition to next level
	
	print("💀 BOSS DEFEATED! Bonus: +", kill_bonus, " points!")
	
	# Notify that boss was killed
	boss_killed.emit()
	
	# Remove from scene
	queue_free()


## Called when boss enters visible screen area
func _on_screen_entered() -> void:
	if debug_mode:
		print("[BOSS ENTER SCREEN] pos=", global_position)


################################################################################
# VISUAL EFFECTS
################################################################################

## Flash white when hit (visual feedback)
func _flash_white() -> void:
	if not sprite or is_flashing:
		return
	
	is_flashing = true
	
	# Stop any existing tween
	if flash_tween:
		flash_tween.kill()
	
	# Create new tween
	flash_tween = create_tween()
	flash_tween.set_loops(2)  # Flash 2 times (white -> normal -> white -> normal)
	
	# Flash to white
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	# Flash back to normal (or enraged color if enraged)
	var target_color = Color(1.2, 0.6, 0.6, 1.0) if is_enraged else normal_color
	flash_tween.tween_property(sprite, "modulate", target_color, 0.1)
	
	# Reset flashing flag when done (after all loops complete)
	flash_tween.finished.connect(func(): is_flashing = false)


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Take damage (wrapper for health component)
## Override to ensure 1 damage per hit
func take_damage(amount: float) -> void:
	if health_component:
		# Boss takes only 1 damage per hit (regardless of bullet damage)
		health_component.take_damage(1.0)


## Check if boss is still alive
func is_alive() -> bool:
	return not is_dead and health_component and health_component.is_alive()


## Get current health
func get_health() -> float:
	if health_component:
		return health_component.get_current_health()
	return 0.0


## Get max health
func get_max_health() -> float:
	if health_component:
		return health_component.max_health
	return 0.0

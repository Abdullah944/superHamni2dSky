################################################################################
# SMALL ENEMY CONTROLLER
################################################################################
# Purpose: Basic enemy that moves downward toward the player
# 
# Features:
#   - Moves down from top of screen
#   - Uses component-based architecture
#   - Auto-destroys when hitting walls or leaving screen
#   - Tracks when destroyed for kill counter
#   - Can damage player on collision
#
# Behavior:
#   1. Spawns at top of screen
#   2. Moves downward (can be aimed at player)
#   3. If player passes, continues down
#   4. Despawns when hitting walls or leaving screen
#   5. Notifies manager when killed
#
# Components Used:
#   - MovementComponent: Handles downward movement
#   - HealthComponent: Manages enemy health
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends CharacterBody2D

## Small enemy that moves downward and can be destroyed

# --- Signals ---
signal enemy_killed  ## Emitted when this enemy is destroyed (for kill counter)
signal enemy_despawned  ## Emitted when enemy leaves screen naturally
signal enemy_hit(amount: float)  ## Emitted when enemy takes damage (for score tracking)

# --- Component References ---
@onready var movement_component: MovementComponent = $MovementComponent
@onready var health_component: HealthComponent = $HealthComponent
@onready var sprite: Sprite2D = $Sprite2D
@onready var screen_notifier: VisibleOnScreenNotifier2D = $VisibleOnScreenNotifier2D

# --- Enemy Settings ---
@export var move_speed: float = 200.0  ## Speed moving downward (pixels/second) - increased for boss-shot enemies
@export var collision_damage: float = 20.0  ## Damage dealt to player on collision
@export var score_value: int = 10  ## Points awarded for killing this enemy
@export var score_per_hit: int = 5  ## Points awarded per hit (damage dealt)
@export var debug_mode: bool = true  ## Verbose debug prints

# --- Internal State ---
var is_dead: bool = false  ## Track if enemy is already dead (prevent double-counting)
var player_reference: Node = null  ## Reference to player for collision detection
var has_entered_screen: bool = false  ## Track if enemy has entered visible area
var has_passed_player: bool = false  ## Track if enemy has passed player (continue straight down)
var last_player_y: float = 0.0  ## Track player Y position for AI
var custom_direction: Vector2 = Vector2.ZERO  ## Custom direction override (for boss-shot enemies)
var use_custom_direction: bool = false  ## Whether to use custom direction instead of straight down

# --- Attack-Retreat State ---
var attack_phase: int = 0  ## 0 = approaching, 1 = attacking, 2 = retreating
var attack_timer: float = 0.0  ## Timer for attack phase duration
var approach_distance: float = 80.0  ## Distance to approach before attacking
var retreat_distance: float = 200.0  ## Distance to retreat after attacking
var attack_duration: float = 1.0  ## How long to stay in attack position

# --- Flash Effect ---
var flash_tween: Tween = null  ## Tween for flash animation
var is_flashing: bool = false  ## Track if currently flashing
var normal_color: Color = Color.WHITE  ## Normal sprite color (stored for flash effect)


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize enemy and configure components"""
	# Configure movement component for AI control
	if movement_component:
		movement_component.use_input = false  # Not player-controlled
		movement_component.speed = move_speed
		# Start moving downward (positive Y direction)
		movement_component.set_direction(Vector2(0, 1))
	
	# Ensure enemy doesn't collide with boss (pass through boss)
	# collision_mask=1 means only collide with layer 1 (walls/player), not layer 4 (boss)
	# This should already be set in the scene, but ensure it here too
	if collision_mask != 1:
		collision_mask = 1
	
	# Connect health component signals
	if health_component:
		health_component.died.connect(_on_died)
		health_component.damage_taken.connect(_on_damage_taken)
	
	# Connect screen visibility signals
	if screen_notifier:
		screen_notifier.screen_entered.connect(_on_screen_entered)
		screen_notifier.screen_exited.connect(_on_screen_exited)
	
	# Store normal sprite color for flash effect
	if sprite:
		normal_color = sprite.modulate
	
	# Try to find player in scene
	player_reference = get_tree().get_first_node_in_group("player")
	
	# Add enemy to "enemies" group for easy finding
	add_to_group("enemies")

	# Removed debug logging


func _physics_process(_delta: float) -> void:
	"""Handle enemy-specific logic each frame"""
	# Update attack timer
	attack_timer += _delta
	
	# Smart AI: Attack-retreat pattern toward player
	# For enemies shot by boss, this maintains custom direction (passes through boss)
	_update_movement_ai(_delta)
	
	# Check for collision with player
	_check_player_collision()
	
	# Check for collision with walls (Area2D nodes in "walls" group)
	# Note: Boss collisions are ignored via collision_mask=1 (boss is on layer 4)
	_check_wall_collision()
	
	# If enemy is shot by boss and moving toward player, ensure direction is maintained
	# even if move_and_slide blocks movement - reapply direction
	if use_custom_direction and custom_direction != Vector2.ZERO and movement_component:
		# Keep enforcing custom direction to ensure enemies pass through boss
		movement_component.set_direction(custom_direction)

	# Removed frequent debug logging


################################################################################
# AI MOVEMENT LOGIC
################################################################################

## Simple movement: Just move straight down (or use custom direction)
func _update_movement_ai(delta: float) -> void:
	if not movement_component or is_dead:
		return
	
	# If custom direction is set (e.g., shot by boss), continuously track player
	if use_custom_direction:
		# Update direction to always point toward player (dynamic tracking)
		if player_reference:
			var player_pos = player_reference.global_position
			var enemy_pos = global_position
			var direction_to_player = (player_pos - enemy_pos).normalized()
			
			# Ensure direction is meaningful
			if direction_to_player.length() > 0.1:
				custom_direction = direction_to_player
				movement_component.set_direction(custom_direction)
		else:
			# Fallback to stored direction if no player
			if custom_direction != Vector2.ZERO:
				movement_component.set_direction(custom_direction)
		return
	
	# Simple behavior: always move straight down
	movement_component.set_direction(Vector2(0, 1))


################################################################################
# COLLISION DETECTION
################################################################################

## Check if enemy collided with player
func _check_player_collision() -> void:
	# Only check if we have a player reference and we're alive
	if not player_reference or is_dead:
		return
	
	# Check if player has a HealthComponent
	if not player_reference.has_node("HealthComponent"):
		return
	
	# Calculate distance to player
	var distance = global_position.distance_to(player_reference.global_position)
	
	# Increased collision radius to make it easier to hit player
	var collision_radius = 60.0  # Increased for better collision detection
	
	# If close enough, damage player and destroy self
	if distance < collision_radius:
		# Damage the player
		var player_health = player_reference.get_node("HealthComponent") as HealthComponent
		if player_health:
			player_health.take_damage(collision_damage)
			if debug_mode:
				print("[Enemy HIT PLAYER] distance=", distance, " damage=", collision_damage)
		
		# Destroy this enemy (collision damage)
		_despawn(false)  # Not counted as kill


## Check if enemy hit walls
func _check_wall_collision() -> void:
	# Use Godot's collision detection
	for i in range(get_slide_collision_count()):
		var collision = get_slide_collision(i)
		var collider = collision.get_collider()
		
		# Ignore boss (small enemies pass through boss)
		if collider and collider.is_in_group("boss"):
			continue  # Skip boss collisions - don't stop or damage boss
		
		# Check if hit a wall (nodes in "walls" group)
		if collider and collider.is_in_group("walls"):
			# Destroy enemy when hitting wall
			if debug_mode:
				print("[Enemy HIT WALL] collider=", collider)
			_despawn(false)  # Not counted as kill
			return


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when enemy takes damage (flash effect)
func _on_damage_taken(amount: float) -> void:
	# Always emit hit signal for score tracking (even if enemy dies from this hit)
	# This must happen before checking is_dead, because one-shot kills can set is_dead
	# before this callback completes
	enemy_hit.emit(score_per_hit)
	
	# Skip visual effects if already dead or flashing
	if is_dead or is_flashing:
		return
	
	# Create flash effect
	_flash_white()
	
	if debug_mode:
		print("[Enemy DAMAGED] amount=", amount, " health=", health_component.get_current_health())


## Called when enemy health reaches zero
func _on_died() -> void:
	# Prevent double-counting
	if is_dead:
		return
	
	is_dead = true
	
	# TODO: Add death effects
	# Ideas:
	#   - Play explosion animation
	#   - Spawn particle effects
	#   - Play death sound
	#   - Drop power-ups (random chance)
	
	print("Enemy killed! Score: +", score_value)
	
	# Notify manager that this enemy was killed (counts toward boss spawn)
	enemy_killed.emit()
	
	# Remove from scene
	queue_free()


## Called when enemy enters visible screen area
func _on_screen_entered() -> void:
	# Track that enemy has entered screen at least once
	has_entered_screen = true
	if debug_mode:
		print("[Enemy ENTER SCREEN] pos=", global_position)


## Called when enemy leaves screen
func _on_screen_exited() -> void:
	# Only despawn if enemy has entered screen first AND passed the player
	# This allows enemies to chase the player and continue down after passing them
	if not is_dead and has_entered_screen and has_passed_player:
		# Only despawn after passing player (they should have hit a wall or gone way off screen)
		if debug_mode:
			print("[Enemy EXIT SCREEN after passing] pos=", global_position)
		_despawn(false)


################################################################################
# PRIVATE FUNCTIONS
################################################################################

## Remove enemy from scene
## counted_as_kill: Whether this counts toward kill counter
func _despawn(counted_as_kill: bool) -> void:
	# Prevent double-despawn
	if is_dead:
		return
	
	is_dead = true
	
	# Emit appropriate signal
	if counted_as_kill:
		enemy_killed.emit()
	else:
		enemy_despawned.emit()
	
	# Remove from scene
	if debug_mode:
		print("[Enemy DESPAWN] kill=", counted_as_kill, " pos=", global_position)
	queue_free()


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Set the direction enemy should move
## Useful for aiming enemy at player on spawn (e.g., when shot by boss)
func set_move_direction(direction: Vector2) -> void:
	custom_direction = direction.normalized()
	use_custom_direction = true
	# Increase speed for boss-shot enemies to reach player faster
	if movement_component:
		movement_component.speed = move_speed * 2.0  # Double speed when shot by boss
	# Ensure enemy can pass through boss (already set in scene, but enforce here)
	collision_mask = 1  # Only collide with layer 1 (walls/player), not boss (layer 4)
	if movement_component:
		movement_component.set_direction(custom_direction)


## Get current movement direction
func get_move_direction() -> Vector2:
	if movement_component:
		return movement_component.get_direction()
	return Vector2.ZERO


## Take damage (wrapper for health component)
func take_damage(amount: float) -> void:
	if health_component:
		health_component.take_damage(amount)


## Check if enemy is still alive
func is_alive() -> bool:
	return not is_dead and health_component and health_component.is_alive()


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
	# Flash back to normal color
	flash_tween.tween_property(sprite, "modulate", normal_color, 0.1)
	
	# Reset flashing flag when done (after all loops complete)
	flash_tween.finished.connect(func(): is_flashing = false)

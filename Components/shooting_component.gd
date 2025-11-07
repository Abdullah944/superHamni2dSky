################################################################################
# SHOOTING COMPONENT
################################################################################
# Purpose: Reusable shooting system for any entity (player, enemies, bosses)
# 
# Features:
#   - Spawns and fires bullet projectiles
#   - Configurable bullet speed and direction
#   - Cooldown system to control fire rate
#   - Signal emission for bullet events
#   - Debug mode for testing
#
# Usage:
#   1. Add this script to a Node child of your entity
#   2. Set the bullet_scene to your bullet PackedScene
#   3. Call shoot(spawn_position) to fire
#   4. Connect to bullet_fired signal for custom logic
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node
class_name ShootingComponent

## Reusable shooting component for any entity
## Handles bullet spawning, direction, and speed

# --- Signals ---
# Emitted when a bullet is successfully spawned
signal bullet_fired(bullet: Node)

# --- Exported Variables (Configurable in Inspector) ---
@export var bullet_scene: PackedScene  ## The bullet scene to instantiate
@export var bullet_speed: float = 150.0  ## How fast bullets travel (pixels/second)
@export var shoot_direction: Vector2 = Vector2(0, -1)  ## Direction bullets travel (default: upward)
@export var can_shoot: bool = true  ## Enable/disable shooting
@export var debug_mode: bool = false  ## Print debug messages when firing

# --- Cooldown Settings ---
@export var shoot_cooldown: float = 0.2  ## Seconds between shots (fire rate)
var cooldown_timer: float = 0.0  ## Current cooldown remaining


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _process(delta: float) -> void:
	"""Update cooldown timer every frame"""
	# Decrease cooldown timer
	if cooldown_timer > 0:
		cooldown_timer -= delta


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Shoot a bullet from the specified spawn position
## Returns the spawned bullet node, or null if unable to shoot
func shoot(spawn_position: Vector2) -> Node:
	# Check if we can shoot (enabled, have bullet scene, not on cooldown)
	if not can_shoot:
		return null
	
	if bullet_scene == null:
		if debug_mode:
			print("⚠️ [ShootingComponent] Bullet scene is null - check scene configuration!")
		return null
	
	if cooldown_timer > 0:
		return null  # Silently return if on cooldown
	
	# Create a new bullet instance from the scene
	var bullet := bullet_scene.instantiate()
	
	# Add bullet to the current scene (not as a child of this component)
	var current_scene = get_tree().current_scene
	if not current_scene:
		if debug_mode:
			print("⚠️ [ShootingComponent] No current scene found!")
		return null
	
	current_scene.add_child(bullet)
	
	# Position the bullet at the spawn point
	bullet.global_position = spawn_position
	
	# Set bullet velocity if it has the property
	var bullet_velocity = shoot_direction.normalized() * bullet_speed
	if "velocity" in bullet:
		bullet.velocity = bullet_velocity
	else:
		if debug_mode:
			print("⚠️ [ShootingComponent] Bullet doesn't have 'velocity' property!")
	
	# Start cooldown timer to prevent immediate next shot
	cooldown_timer = shoot_cooldown
	
	# Notify listeners that a bullet was fired
	bullet_fired.emit(bullet)
	
	# Only print debug info if debug_mode is enabled
	if debug_mode:
		print("🔫 [ShootingComponent] Bullet fired at:", bullet.global_position)
	
	return bullet


## Check if the component is ready to shoot (not on cooldown)
## Returns true if can shoot, false if still cooling down
func is_ready_to_shoot() -> bool:
	return can_shoot and cooldown_timer <= 0


## Set the direction bullets will travel
## Useful for aiming at targets or changing firing patterns
func set_shoot_direction(direction: Vector2) -> void:
	# Normalize to ensure consistent bullet speed regardless of direction length
	shoot_direction = direction.normalized()


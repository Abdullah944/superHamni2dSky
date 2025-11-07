################################################################################
# HEALTH COMPONENT
################################################################################
# Purpose: Reusable health management system for any entity
# 
# Features:
#   - Health tracking with maximum limit
#   - Damage and healing systems
#   - Death detection and signaling
#   - Invincibility mode (for power-ups)
#   - Health change notifications for UI updates
#
# Usage:
#   1. Add as child of any entity (player, enemy, destructible object)
#   2. Set max_health in Inspector
#   3. Connect to signals for health changes and death
#   4. Call take_damage() or heal() as needed
#
# Example:
#   health_component.take_damage(25.0)
#   health_component.died.connect(_on_entity_died)
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node
class_name HealthComponent

## Reusable health component for any entity
## Manages health, damage, healing, and death

# --- Signals ---
# Emitted when health value changes (for UI updates)
signal health_changed(old_health: float, new_health: float)

# Emitted when damage is taken
signal damage_taken(amount: float)

# Emitted when healing occurs
signal healed(amount: float)

# Emitted when health reaches zero
signal died

# --- Exported Variables (Configurable in Inspector) ---
@export var max_health: float = 100.0  ## Maximum health capacity
@export var invincible: bool = false  ## If true, ignores all damage

# --- Current Health State ---
var current_health: float  ## Current health value (0 to max_health)


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize health to maximum value"""
	# Start at full health
	current_health = max_health


################################################################################
# PUBLIC FUNCTIONS - DAMAGE AND HEALING
################################################################################

## Take damage and reduce health
## amount: How much damage to take (will not go below 0)
func take_damage(amount: float) -> void:
	# Don't take damage if invincible or amount is invalid
	if invincible or amount <= 0:
		return
	
	# Store old health for comparison
	var old_health = current_health
	
	# Reduce health (clamp to minimum of 0)
	current_health = max(0, current_health - amount)
	
	# Emit signals to notify listeners
	damage_taken.emit(amount)
	health_changed.emit(old_health, current_health)
	
	# Check if entity died from this damage
	if current_health <= 0:
		die()


## Heal and restore health
## amount: How much health to restore (will not exceed max_health)
func heal(amount: float) -> void:
	# Don't heal if amount is invalid
	if amount <= 0:
		return
	
	# Store old health for comparison
	var old_health = current_health
	
	# Increase health (clamp to maximum)
	current_health = min(max_health, current_health + amount)
	
	# Emit signals to notify listeners
	healed.emit(amount)
	health_changed.emit(old_health, current_health)


################################################################################
# PUBLIC FUNCTIONS - DEATH
################################################################################

## Trigger death state
## Note: The owner entity should handle actual death logic (animations, queue_free, etc.)
func die() -> void:
	# Notify all listeners that this entity has died
	died.emit()
	# Note: Owner should connect to this signal and handle death
	# (e.g., play death animation, spawn particles, queue_free(), etc.)


################################################################################
# PUBLIC FUNCTIONS - QUERIES
################################################################################

## Check if entity is still alive
## Returns true if health > 0, false if dead
func is_alive() -> bool:
	return current_health > 0


## Get health as percentage (useful for health bars)
## Returns a value from 0.0 (dead) to 1.0 (full health)
func get_health_percentage() -> float:
	# Avoid division by zero
	return current_health / max_health if max_health > 0 else 0.0


## Get current health value
## Returns the current health as a float
func get_current_health() -> float:
	return current_health


## Get maximum health value
## Returns the maximum possible health
func get_max_health() -> float:
	return max_health


################################################################################
# PUBLIC FUNCTIONS - UTILITY
################################################################################

## Reset health to maximum value
## Useful for respawning or healing to full
func reset_health() -> void:
	var old_health = current_health
	current_health = max_health
	health_changed.emit(old_health, current_health)


## Set health to a specific value
## new_health: The health value to set (will be clamped to 0-max_health)
func set_health(new_health: float) -> void:
	var old_health = current_health
	current_health = clamp(new_health, 0, max_health)
	health_changed.emit(old_health, current_health)
	
	# Check for death
	if current_health <= 0:
		die()

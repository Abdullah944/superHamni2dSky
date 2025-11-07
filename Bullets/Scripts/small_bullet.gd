################################################################################
# SMALL BULLET PROJECTILE
################################################################################
# Purpose: Basic bullet projectile that travels in a straight line
# 
# Features:
#   - Straight-line movement based on velocity
#   - Configurable damage amount
#   - Auto-destruction after lifetime expires
#   - Auto-destruction when leaving screen
#   - Collision detection with HealthComponent entities
#
# Usage:
#   This script is attached to bullet scenes.
#   Velocity is set by ShootingComponent when spawned.
#   Bullet automatically handles movement and cleanup.
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Area2D

## Small bullet projectile
## Moves in a straight line and damages entities with HealthComponent

# --- Exported Variables (Configurable in Inspector) ---
@export var damage: float = 30.0  ## Damage dealt to entities on hit (one-shot kill for small enemies)
@export var lifetime: float = 10.0  ## How long bullet exists before auto-destroying (seconds) - longer for vertical shooter

# --- Movement State (Set by ShootingComponent) ---
var velocity: Vector2 = Vector2.ZERO  ## Direction and speed of travel

# --- Internal State ---
var time_alive: float = 0.0  ## Tracks how long the bullet has existed


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize bullet and connect collision signals"""
	# Connect to Area2D collision signal
	# This detects when bullet enters another physics body
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	"""Update bullet position and check for cleanup conditions"""
	# Move bullet based on velocity
	# Use global_position for proper movement
	global_position += velocity * delta
	
	# Track how long bullet has been alive
	time_alive += delta
	
	# Auto-destroy if lifetime exceeded (longer lifetime for vertical shooter)
	if time_alive >= lifetime:
		queue_free()  # Schedule for deletion
		return
	
	# Get the visible screen area (expanded bounds for vertical shooter)
	var viewport_rect = get_viewport_rect()
	# Expand bounds to allow bullets to travel off top/bottom before deleting
	var expanded_rect = Rect2(
		viewport_rect.position.x - 100,
		viewport_rect.position.y - 300,  # Extra top space
		viewport_rect.size.x + 200,
		viewport_rect.size.y + 600  # Extra vertical space
	)
	
	# Only destroy if way off screen (not just slightly outside)
	if not expanded_rect.has_point(global_position):
		queue_free()  # Delete bullet to save memory


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when bullet collides with another physics body
## body: The Node that was hit
func _on_body_entered(body: Node) -> void:
	# Ignore walls (bullets should pass through walls in vertical shooters)
	if body.is_in_group("walls"):
		return  # Don't destroy bullet when hitting walls
	
	# Only damage entities with HealthComponent (enemies, player, etc.)
	if body.has_node("HealthComponent"):
		# Check if hitting boss (boss takes 1 damage per hit for 100 hits total)
		if body.is_in_group("boss"):
			# Boss has special damage handling (1 damage per hit)
			if body.has_method("take_damage"):
				body.take_damage(1.0)  # Boss always takes 1 damage
			else:
				var health_component = body.get_node("HealthComponent") as HealthComponent
				if health_component:
					health_component.take_damage(1.0)
		else:
			# Normal enemies/player take full bullet damage
			var health_component = body.get_node("HealthComponent") as HealthComponent
			if health_component:
				health_component.take_damage(damage)
		
		# Destroy bullet after damaging target
		queue_free()


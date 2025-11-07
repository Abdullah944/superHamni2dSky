################################################################################
# SUPER HAMNI - PLAYER CHARACTER CONTROLLER
################################################################################
# Purpose: Main player character controller using component-based architecture
# 
# Features:
#   - Component-based design for modularity
#   - Movement handled by MovementComponent
#   - Shooting handled by ShootingComponent
#   - Health managed by HealthComponent
#   - Sprite flipping based on movement direction
#
# Components Used:
#   - MovementComponent: Player input and movement
#   - ShootingComponent: Bullet firing system
#   - HealthComponent: Health and damage management
#
# Controls:
#   - Movement: Arrow keys or WASD (configured in Input Map)
#   - Shoot: Configured shoot action (default: Space)
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends CharacterBody2D

## Player character controller
## Uses component-based architecture for modularity and reusability

# --- Component References ---
# These are automatically set when the scene loads
@onready var movement_component: MovementComponent = $MovementComponent  ## Handles player movement
@onready var shooting_component: ShootingComponent = $ShootingComponent  ## Handles bullet firing
@onready var health_component: HealthComponent = $HealthComponent  ## Manages player health

# --- Node References ---
@onready var sprite: Sprite2D = $Sprite2D  ## Player sprite for visual representation
@onready var shoot_marker: Marker2D = $Marker2D  ## Position where bullets spawn
@onready var hit_sound_player: AudioStreamPlayer = $HitSoundPlayer  ## Audio player for hit sound

# --- Debug ---
@export var debug_mode: bool = true
var _debug_accum: float = 0.0

# --- Flash Effect ---
var flash_tween: Tween = null  ## Tween for flash animation
var is_flashing: bool = false  ## Track if currently flashing
var normal_color: Color = Color.WHITE  ## Normal sprite color (stored for flash effect)

# --- Death State ---
var is_dead: bool = false  ## Track if player is dead


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize player and connect component signals"""
	# Add player to "player" group so enemies can find it
	add_to_group("player")
	
	# Store normal sprite color for flash effect
	if sprite:
		normal_color = sprite.modulate
	
	# Load hit sound
	if hit_sound_player:
		var hit_sound = load("res://assests/songs/heroGetHit.mp3") as AudioStream
		if hit_sound:
			hit_sound_player.stream = hit_sound
		else:
			push_error("Failed to load heroGetHit.mp3")
	
	# Connect to health component signals
	if health_component:
		health_component.died.connect(_on_died)
		health_component.damage_taken.connect(_on_damage_taken)


func _physics_process(_delta: float) -> void:
	"""Handle player-specific logic every physics frame"""
	# Don't process if dead
	if is_dead:
		return
	
	# Note: Movement is automatically handled by MovementComponent
	# We don't need to write movement code here!
	
	# --- Visual Feedback: Flip Sprite ---
	# Make player sprite face the direction of movement
	if velocity.x != 0.0:
		# Calculate the sign (-1 for left, 1 for right)
		var facing_direction = sign(velocity.x)
		
		# Flip sprite while preserving its original scale
		# abs() keeps the scale positive, sign() flips it
		sprite.scale.x = abs(sprite.scale.x) * facing_direction

	# --- Handle Shooting Input (Keyboard or Touch) ---
	var should_shoot = false
	
	# Check keyboard input
	if Input.is_action_pressed("shoot"):
		should_shoot = true
	
	# Check touch input (mobile)
	var touch_controller = get_tree().get_first_node_in_group("touch_controller")
	if touch_controller and touch_controller.has_method("is_touching_screen"):
		if touch_controller.is_touching_screen():
			should_shoot = true
	
	# Fire if any input detected
	if should_shoot:
		# Check if shooting component is available
		if not shooting_component:
			if debug_mode:
				print("⚠️ ShootingComponent not found!")
			return
		
		# Check if shoot marker is available
		if not shoot_marker:
			if debug_mode:
				print("⚠️ ShootMarker not found!")
			return
		
		# Fire bullet from the marker position (cooldown system handles fire rate)
		var bullet = shooting_component.shoot(shoot_marker.global_position)
		
	# Removed excessive debug logging to improve performance


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when player takes damage (flash effect)
func _on_damage_taken(amount: float) -> void:
	# Skip visual effects if already dead or flashing
	if is_flashing or is_dead or not is_alive():
		return
	
	# Play hit sound effect
	if hit_sound_player and hit_sound_player.stream:
		hit_sound_player.play()
	
	# Create flash effect
	_flash_white()
	
	if debug_mode:
		print("[Player DAMAGED] amount=", amount, " health=", health_component.get_current_health(), " max=", health_component.max_health)
	
	# Check if health reached zero
	if health_component and health_component.get_current_health() <= 0:
		if debug_mode:
			print("[Player] Health reached zero, should die!")
		# Call death immediately if health is 0
		_on_died()


## Called when player's health reaches zero
func _on_died() -> void:
	# Prevent double-death
	if is_dead:
		return
	
	is_dead = true
	print("💀 Player died! Health: ", health_component.get_current_health() if health_component else "N/A")
	
	# Disable movement and shooting
	if movement_component:
		movement_component.stop()
	
	if shooting_component:
		shooting_component.can_shoot = false
	
	# Disable collision
	collision_layer = 0
	collision_mask = 0
	
	# Show lose screen after a brief delay
	await get_tree().create_timer(0.5).timeout
	show_lose_screen()


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Take damage (wrapper for health component)
## amount: Amount of damage to take
func take_damage(amount: float) -> void:
	if health_component:
		health_component.take_damage(amount)


## Heal player (wrapper for health component)
## amount: Amount of health to restore
func heal(amount: float) -> void:
	if health_component:
		health_component.heal(amount)


## Check if player is alive
## Returns true if health > 0
func is_alive() -> bool:
	if health_component:
		return health_component.is_alive()
	return false


################################################################################
# VISUAL EFFECTS
################################################################################

## Flash white/light color when hit (visual feedback)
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
	
	# Flash to white/light color
	flash_tween.tween_property(sprite, "modulate", Color.WHITE, 0.1)
	# Flash back to normal color
	flash_tween.tween_property(sprite, "modulate", normal_color, 0.1)
	
	# Reset flashing flag when done (after all loops complete)
	flash_tween.finished.connect(func(): is_flashing = false)


################################################################################
# LOSE SCREEN
################################################################################

## Show lose screen when player dies
func show_lose_screen() -> void:
	"""Transition to lose scene when player dies"""
	var lose_scene_path = "res://Lose_Scene/lose.tscn"
	var lose_scene = load(lose_scene_path) as PackedScene
	if lose_scene:
		get_tree().change_scene_to_packed(lose_scene)
		print("💀 Player died - Showing lose screen!")
	else:
		push_error("Player: Lose scene not found at: " + lose_scene_path)

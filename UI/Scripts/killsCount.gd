################################################################################
# KILLS COUNT UI CONTROLLER
################################################################################
# Purpose: Displays the current kill count to the player
# 
# Features:
#   - Tracks kills from EnemyManager
#   - Updates UI label in real-time
#   - Shows kills progress toward boss (e.g., "Kills: 50/100")
#   - Connects to EnemyManager for kill tracking
#
# Usage:
#   Automatically connects to EnemyManager when scene loads
#   Updates kill display when enemies are killed
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Kills count UI that displays current kill count and progress toward boss

# --- Node References ---
@onready var kills_label: Label = $Label  ## The label displaying the kill count

# --- Kill Tracking ---
var current_kills: int = 0  ## Current kill count
var kills_for_boss: int = 100  ## Kills needed for boss (from EnemyManager)


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize kills UI and connect to enemy manager"""
	# Debug: Check if label exists
	if not kills_label:
		print("❌ ERROR: Kills label not found! Path: $Label")
		push_error("Kills UI: Label node not found at $Label")
		return
	else:
		print("✅ Kills label found: ", kills_label.name)
	
	# Update initial display
	_update_display()
	
	# Find and connect to EnemyManager
	var enemy_manager = get_tree().get_first_node_in_group("enemy_manager")
	if enemy_manager:
		# Connect to kill count signal
		if enemy_manager.has_signal("enemy_killed_counted"):
			enemy_manager.enemy_killed_counted.connect(_on_enemy_killed)
			# Get kills_for_boss from EnemyManager
			if "kills_for_boss" in enemy_manager:
				kills_for_boss = enemy_manager.kills_for_boss
		
		print("✅ Kills UI connected to EnemyManager")
	else:
		print("⚠️ Kills UI: EnemyManager not found! Kill count won't update.")
		push_warning("Kills UI could not find EnemyManager - kill tracking disabled")


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when an enemy is killed (from EnemyManager)
func _on_enemy_killed(kill_count: int) -> void:
	# Update current kills
	current_kills = kill_count
	
	# Update the display
	_update_display()
	
	print("💀 Kill count updated: ", current_kills, "/", kills_for_boss)


################################################################################
# PRIVATE FUNCTIONS
################################################################################

## Update the kills label text
func _update_display() -> void:
	if kills_label:
		# Display kills with progress toward boss
		kills_label.text = "Kills: " + str(current_kills) + "/" + str(kills_for_boss)
		# Debug: Print to verify UI update
		print("📊 Kills UI updated: ", kills_label.text)
	else:
		print("❌ ERROR: Cannot update display - kills_label is null!")
		push_error("Kills UI: kills_label is null when trying to update display")


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Set kill count directly
func set_kills(count: int) -> void:
	current_kills = count
	_update_display()


## Get current kill count
func get_kills() -> int:
	return current_kills


## Reset kill count to zero
func reset_kills() -> void:
	current_kills = 0
	_update_display()
	print("🔄 Kill count reset to 0")

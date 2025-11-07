################################################################################
# SCORE UI CONTROLLER
################################################################################
# Purpose: Displays and updates the player's score
# 
# Features:
#   - Tracks score from enemy kills
#   - Updates UI label in real-time
#   - Connects to EnemyManager for kill tracking
#
# Usage:
#   Automatically connects to EnemyManager when scene loads
#   Updates score display when enemies are killed
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Control

## Score UI that displays current score from enemy kills

# --- Node References ---
@onready var score_label: Label = $Label  ## The label displaying the score

# --- Score State ---
var current_score: int = 0  ## Current player score


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize score UI and connect to enemy manager"""
	# Debug: Check if label exists
	if not score_label:
		print("❌ ERROR: Score label not found! Path: $Label")
		push_error("Score UI: Label node not found at $Label")
		return
	else:
		print("✅ Score label found: ", score_label.name)
	
	# Update initial display
	_update_display()
	
	# Find and connect to EnemyManager
	var enemy_manager = get_tree().get_first_node_in_group("enemy_manager")
	if enemy_manager:
		# Connect to kill count signal (for kill bonus)
		if enemy_manager.has_signal("enemy_killed_counted"):
			enemy_manager.enemy_killed_counted.connect(_on_enemy_killed)
		
		# Connect to hit signal (for points per hit)
		if enemy_manager.has_signal("enemy_hit"):
			enemy_manager.enemy_hit.connect(_on_enemy_hit)
		
		print("✅ Score UI connected to EnemyManager")
	else:
		print("⚠️ Score UI: EnemyManager not found! Score won't update.")
		push_warning("Score UI could not find EnemyManager - score tracking disabled")


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when an enemy is killed (from EnemyManager)
func _on_enemy_killed(kill_count: int) -> void:
	# Each kill gives bonus points (in addition to hit points already earned)
	var kill_bonus: int = 10
	current_score += kill_bonus
	
	# Update the display
	_update_display()
	
	print("💰 Kill bonus: +", kill_bonus, " | Score: ", current_score, " (", kill_count, " kills)")


## Called when an enemy is hit (from EnemyManager)
func _on_enemy_hit(score_points: int) -> void:
	# Add points for each hit
	current_score += score_points
	
	# Update the display
	_update_display()
	
	print("💥 Hit! +", score_points, " | Score: ", current_score)


################################################################################
# PRIVATE FUNCTIONS
################################################################################

## Update the score label text
func _update_display() -> void:
	if score_label:
		score_label.text = "Score: " + str(current_score)
		# Debug: Print to verify UI update
		print("📊 Score UI updated: ", score_label.text)
	else:
		print("❌ ERROR: Cannot update display - score_label is null!")
		push_error("Score UI: score_label is null when trying to update display")


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Add points to score directly (for power-ups, bonuses, etc.)
func add_score(points: int) -> void:
	current_score += points
	_update_display()


## Get current score
func get_score() -> int:
	return current_score


## Reset score to zero
func reset_score() -> void:
	current_score = 0
	_update_display()
	print("🔄 Score reset to 0")

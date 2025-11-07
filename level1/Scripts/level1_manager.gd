################################################################################
# LEVEL 1 MANAGER
################################################################################
# Purpose: Manages level-specific events like boss spawning and background switching
# 
# Features:
#   - Listens for boss ready signal
#   - Switches background to boss background when boss spawns
#   - Coordinates between EnemyManager and Background
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node2D

## Level 1 manager that coordinates boss spawning and background switching

# --- Node References ---
@onready var enemy_manager: Node = $EnemyManager
@onready var background: Node2D = $Background

# --- Background Paths ---
@export var normal_background_path: String = "res://Backgrounds/level1/level1BK.png"
@export var boss_background_path: String = "res://Backgrounds/bossBackground/levelOneBossBK.png"


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize level manager and connect signals"""
	# Connect to EnemyManager boss ready signal
	if enemy_manager and enemy_manager.has_signal("boss_ready"):
		enemy_manager.boss_ready.connect(_on_boss_ready)
		print("✅ Level1 Manager: Connected to EnemyManager boss_ready signal")
	else:
		push_warning("Level1 Manager: EnemyManager not found or missing boss_ready signal!")
	
	# Ensure background has the switch function
	if background:
		if not background.has_method("switch_to_boss_background"):
			push_warning("Level1 Manager: Background missing switch_to_boss_background method!")


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when 100 enemies are killed and boss is ready to spawn
func _on_boss_ready(total_kills: int) -> void:
	print("🔥 Level1 Manager: Boss ready signal received! Kills: ", total_kills)
	
	# Switch background to boss background
	if background and background.has_method("switch_to_boss_background"):
		background.switch_to_boss_background(boss_background_path)
		# Stop scrolling to create a "boss arena" feel
		if background.has_method("pause_scrolling"):
			background.pause_scrolling()
		print("🎨 Background switched to boss background and scrolling paused")
	else:
		push_error("Level1 Manager: Cannot switch background - Background node or method not found!")


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Switch background back to normal (called after boss is defeated)
func switch_background_to_normal() -> void:
	"""Switch background back to normal level background"""
	if background and background.has_method("switch_to_normal_background"):
		background.switch_to_normal_background(normal_background_path)
		# Resume scrolling after boss fight (optional)
		if background.has_method("resume_scrolling"):
			background.resume_scrolling()
		print("🎨 Background switched back to normal and scrolling resumed")


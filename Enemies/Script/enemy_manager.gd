################################################################################
# ENEMY MANAGER
################################################################################
# Purpose: Manages enemy spawning, limits, and kill tracking
# 
# Features:
#   - Spawns enemies from top of screen
#   - Limits to 5 enemies on screen at once
#   - Tracks total kills across game session
#   - Triggers boss spawn at 100 kills
#   - Configurable spawn rate and positions
#
# Usage:
#   1. Add this script to a Node in your level scene
#   2. Set enemy_scene to your enemy PackedScene
#   3. Configure spawn settings in Inspector
#   4. Connect to boss_ready signal for boss spawn
#
# Signals:
#   - enemy_spawned: When new enemy created
#   - enemy_killed_counted: When kill count increases
#   - boss_ready: When 100 kills reached
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node

## Manages enemy spawning and kill tracking system

# --- Signals ---
signal enemy_spawned(enemy: Node)  ## Emitted when enemy is created
signal enemy_killed_counted(kill_count: int)  ## Emitted when kill count increases
signal enemy_hit(score_points: int)  ## Emitted when enemy is hit (for score tracking)
signal boss_ready(total_kills: int)  ## Emitted when 100 kills reached (boss trigger)

# --- Exported Variables (Configurable in Inspector) ---
@export var enemy_scene: PackedScene  ## The enemy scene to spawn
@export var boss_scene: PackedScene  ## The boss scene to spawn at 100 kills
@export var max_enemies_on_screen: int = 5  ## Maximum concurrent enemies
@export var spawn_interval: float = 2.0  ## Seconds between spawn attempts
@export var kills_for_boss: int = 100  ## Kills needed to trigger boss
@export var auto_spawn: bool = true  ## Automatically spawn enemies
@export var keep_spawning_during_boss: bool = true  ## Continue spawning small enemies during boss fight
@export var debug_mode: bool = true  ## When true, print verbose debug info

# --- Spawn Position Settings ---
@export var spawn_y_position: float = -50.0  ## Y position to spawn enemies (above screen)
@export var spawn_x_min: float = 50.0  ## Minimum X position
@export var spawn_x_max: float = 950.0  ## Maximum X position

# --- Kill Tracking ---
var total_kills: int = 0  ## Total enemies killed this session
var boss_spawned: bool = false  ## Track if boss has been triggered

# --- Internal State ---
var spawn_timer: float = 0.0  ## Timer for spawn intervals
var active_enemies: Array = []  ## Array of currently active enemy nodes


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize enemy manager"""
	# Validate enemy scene is set
	if enemy_scene == null:
		push_error("EnemyManager: enemy_scene not set! Cannot spawn enemies.")
		return
	
	# Add to "enemy_manager" group for easy access
	add_to_group("enemy_manager")
	
	# Spawn initial enemies immediately if auto-spawn is enabled
	if auto_spawn:
		# Wait a bit longer for player to be fully initialized
		await get_tree().create_timer(0.2).timeout  # Wait 0.2 seconds
		_spawn_initial_enemies()


func _process(delta: float) -> void:
	"""Handle enemy spawning logic"""
	# Skip if auto-spawn is disabled
	if not auto_spawn:
		return
	
	# Update spawn timer
	spawn_timer += delta
	
	# Check if it's time to spawn and if we have room
	if spawn_timer >= spawn_interval:
		spawn_timer = 0.0  # Reset timer
		
		# Clean up dead enemies from tracking array
		var before := active_enemies.size()
		_cleanup_dead_enemies()
		var after := active_enemies.size()
		if debug_mode and before != after:
			print("🧽 Cleanup: ", before, " -> ", after, " active enemies")
		
		# Spawn enemy if under limit
		if active_enemies.size() < max_enemies_on_screen:
			if debug_mode:
				print("⏱️ Spawn tick. Active:", active_enemies.size(), "/", max_enemies_on_screen,
					  " | Range X:", spawn_x_min, "..", spawn_x_max, " Y:", spawn_y_position)
			spawn_enemy()
		else:
			if debug_mode:
				print("🚫 Spawn blocked - at limit (", active_enemies.size(), "/", max_enemies_on_screen, ")")


################################################################################
# ENEMY SPAWNING
################################################################################

## Spawn initial enemies at game start
func _spawn_initial_enemies() -> void:
	"""Spawn initial enemies immediately when game starts"""
	var initial_count = min(3, max_enemies_on_screen)  # Spawn 3 or less initially
	for i in range(initial_count):
		spawn_enemy()
		if debug_mode:
			print("🎯 Initial enemy spawned: ", i + 1, "/", initial_count)


## Spawn a new enemy at random X position
func spawn_enemy() -> Node:
	# Validate scene exists
	if enemy_scene == null:
		push_error("Cannot spawn enemy: enemy_scene is null")
		return null
	
	# Create enemy instance
	var enemy = enemy_scene.instantiate()
	
	# Spawn enemies from top center of screen (not from sides)
	var viewport = get_viewport()
	var screen_height = 844.0
	if viewport:
		screen_height = viewport.get_visible_rect().size.y
	
	var player = get_tree().get_first_node_in_group("player")
	var camera_y = 100.0  # Default camera Y
	if player:
		camera_y = player.global_position.y
	
	# Always spawn from top of visible area (center X, above screen)
	var spawn_x = randf_range(spawn_x_min, spawn_x_max)  # Center area, not near walls
	var visible_top = camera_y - screen_height / 2.0
	var spawn_y = visible_top - 50.0  # Spawn above visible area
	
	var spawn_pos = Vector2(spawn_x, spawn_y)
	
	# Add to scene
	get_tree().current_scene.add_child(enemy)
	
	# Set enemy position
	enemy.global_position = spawn_pos
	
	# Connect to enemy signals
	if enemy.has_signal("enemy_killed"):
		enemy.enemy_killed.connect(_on_enemy_killed)
	
	if enemy.has_signal("enemy_despawned"):
		enemy.enemy_despawned.connect(_on_enemy_despawned)
	
	if enemy.has_signal("enemy_hit"):
		enemy.enemy_hit.connect(_on_enemy_hit)
	
	# Track this enemy
	active_enemies.append(enemy)
	
	# Emit signal
	enemy_spawned.emit(enemy)
	
	if debug_mode:
		print("👾 Enemy spawned at ", spawn_pos, " (Active: ", active_enemies.size(), "/", max_enemies_on_screen, ")")
	
	return enemy


## Spawn enemy at specific position (for custom spawn patterns)
func spawn_enemy_at(position: Vector2) -> Node:
	var enemy = enemy_scene.instantiate()
	
	get_tree().current_scene.add_child(enemy)
	enemy.global_position = position
	
	# Connect signals
	if enemy.has_signal("enemy_killed"):
		enemy.enemy_killed.connect(_on_enemy_killed)
	if enemy.has_signal("enemy_despawned"):
		enemy.enemy_despawned.connect(_on_enemy_despawned)
	if enemy.has_signal("enemy_hit"):
		enemy.enemy_hit.connect(_on_enemy_hit)
	
	active_enemies.append(enemy)
	enemy_spawned.emit(enemy)
	
	return enemy


################################################################################
# SIGNAL CALLBACKS
################################################################################

## Called when an enemy is killed (counts toward total)
func _on_enemy_killed() -> void:
	# Increment kill counter
	total_kills += 1
	
	print("💀 Enemy killed! Total kills: ", total_kills, "/", kills_for_boss)
	
	# Emit kill event
	enemy_killed_counted.emit(total_kills)
	
	# Check if boss should spawn
	if total_kills >= kills_for_boss and not boss_spawned:
		_trigger_boss()


## Called when enemy despawns naturally (doesn't count as kill)
func _on_enemy_despawned() -> void:
	# Just cleanup, don't count as kill
	_cleanup_dead_enemies()


## Called when enemy is hit (for score tracking)
func _on_enemy_hit(score_points: int) -> void:
	# Award points for hitting enemy (score_per_hit from enemy)
	# The enemy already emits the score_per_hit value, so just forward it
	enemy_hit.emit(score_points)


################################################################################
# BOSS TRIGGERING
################################################################################

## Trigger boss spawn when kill threshold reached
func _trigger_boss() -> void:
	boss_spawned = true
	
	print("🔥 BOSS READY! ", total_kills, " enemies defeated!")
	
	# Don't stop spawning regular enemies (user wants to keep them)
	# Only pause if user wants it
	if not keep_spawning_during_boss:
		auto_spawn = false
		print("⏸️ Enemy spawning paused for boss fight")
	else:
		print("▶️ Enemy spawning continues during boss fight")
	
	# Emit boss ready signal (for background switching, etc.)
	boss_ready.emit(total_kills)
	
	# Spawn boss if scene is set
	if boss_scene != null:
		spawn_boss()
	else:
		push_warning("Boss scene not set! Cannot spawn boss.")


################################################################################
# UTILITY FUNCTIONS
################################################################################

## Remove dead/invalid enemies from tracking array
func _cleanup_dead_enemies() -> void:
	# Filter out null or freed nodes
	active_enemies = active_enemies.filter(func(enemy): return is_instance_valid(enemy))

## Helper: sample up to N enemy positions for debugging
func _sample_enemy_positions(n: int) -> Array:
	var out: Array = []
	var count: int = min(n, active_enemies.size()) as int
	for i in range(count):
		var e = active_enemies[i]
		if is_instance_valid(e):
			out.append(e.global_position)
	return out


## Clear all enemies from screen
func clear_all_enemies() -> void:
	for enemy in active_enemies:
		if is_instance_valid(enemy):
			enemy.queue_free()
	
	active_enemies.clear()
	print("🧹 All enemies cleared")


## Pause enemy spawning
func pause_spawning() -> void:
	auto_spawn = false
	print("⏸️ Enemy spawning paused")


## Resume enemy spawning
func resume_spawning() -> void:
	auto_spawn = true
	spawn_timer = 0.0  # Reset timer
	print("▶️ Enemy spawning resumed")


## Reset kill counter (for new game)
func reset_kills() -> void:
	total_kills = 0
	boss_spawned = false
	print("🔄 Kill counter reset")


################################################################################
# PUBLIC GETTERS
################################################################################

## Get current kill count
func get_kill_count() -> int:
	return total_kills


## Get number of active enemies
func get_active_enemy_count() -> int:
	_cleanup_dead_enemies()
	return active_enemies.size()


## Check if boss is ready to spawn
func is_boss_ready() -> bool:
	return total_kills >= kills_for_boss


## Get progress toward boss (0.0 to 1.0)
func get_boss_progress() -> float:
	return float(total_kills) / float(kills_for_boss)


################################################################################
# BOSS SPAWNING
################################################################################

## Spawn boss at specified position (usually center-top of screen)
func spawn_boss(spawn_pos: Vector2 = Vector2(0, -200)) -> Node:
	"""Spawn boss enemy at specified position"""
	if boss_scene == null:
		push_error("Cannot spawn boss: boss_scene is null")
		return null
	
	# Create boss instance
	var boss = boss_scene.instantiate()
	
	# Add to scene
	get_tree().current_scene.add_child(boss)
	
	# Set boss position
	boss.global_position = spawn_pos
	
	# Connect to boss signals
	if boss.has_signal("boss_killed"):
		boss.boss_killed.connect(_on_boss_killed)
	
	if boss.has_signal("boss_damaged"):
		boss.boss_damaged.connect(_on_boss_damaged)
	
	print("👹 BOSS SPAWNED at ", spawn_pos)
	
	return boss


## Called when boss is defeated
func _on_boss_killed() -> void:
	print("💀 BOSS DEFEATED! Victory!")
	# Show victory screen
	show_win_screen()


## Called when boss takes damage (for score tracking)
func _on_boss_damaged(score_points: int) -> void:
	# Forward boss damage signal for score tracking
	enemy_hit.emit(score_points)


################################################################################
# WIN SCREEN
################################################################################

## Show win screen after boss is defeated
func show_win_screen() -> void:
	"""Transition to win scene after boss defeat"""
	var win_scene_path = "res://Win_Sence/win.tscn"
	var win_scene = load(win_scene_path) as PackedScene
	if win_scene:
		get_tree().change_scene_to_packed(win_scene)
		print("🎉 Transitioning to win screen!")
	else:
		push_error("EnemyManager: Win scene not found at: " + win_scene_path)

################################################################################
# MUSIC MANAGER (SINGLETON/AUTOLOAD)
################################################################################
# Purpose: Manages background music that persists across all scenes
# 
# Features:
#   - Plays music continuously without cutting off
#   - Loops automatically
#   - Starts from main menu
#   - Persists across scene changes
#
# Author: Super Hamni 2D Sky
# Date: 2024
################################################################################

extends Node

## Music manager singleton - plays background music across all scenes

# --- Music Settings ---
@export var music_path: String = "res://assests/songs/Name The Time And Place - Telecasted.mp3"
var music_stream: AudioStream = null

# --- Audio Player ---
var audio_player: AudioStreamPlayer = null


################################################################################
# BUILT-IN FUNCTIONS
################################################################################

func _ready() -> void:
	"""Initialize music manager and start playing music"""
	# Create audio player
	audio_player = AudioStreamPlayer.new()
	add_child(audio_player)
	
	# Load music stream
	_load_music()
	
	# Start playing music immediately
	play_music()


################################################################################
# PUBLIC FUNCTIONS
################################################################################

## Load and configure the music stream
func _load_music() -> void:
	music_stream = load(music_path) as AudioStream
	if not music_stream:
		push_error("Music Manager: Failed to load music at: " + music_path)
		return
	
	# Enable looping for MP3 files
	if music_stream is AudioStreamMP3:
		var mp3_stream = music_stream as AudioStreamMP3
		mp3_stream.loop = true
		mp3_stream.loop_offset = 0.0
	elif music_stream is AudioStreamOggVorbis:
		var ogg_stream = music_stream as AudioStreamOggVorbis
		ogg_stream.loop = true
	
	# Set the stream to the audio player
	audio_player.stream = music_stream
	
	print("🎵 Music loaded: ", music_path, " (loop enabled)")


## Play the background music
func play_music() -> void:
	if not audio_player:
		push_error("Music Manager: Audio player not initialized!")
		return
	
	if not audio_player.stream:
		push_error("Music Manager: No music stream loaded!")
		return
	
	# Play music if not already playing
	if not audio_player.playing:
		audio_player.play()
		print("🎵 Music started playing (will loop continuously)")
	else:
		print("🎵 Music is already playing")
	
	# Connect finished signal to ensure looping (backup in case stream loop fails)
	if not audio_player.finished.is_connected(_on_music_finished):
		audio_player.finished.connect(_on_music_finished)


## Called when music finishes - restart to ensure looping
func _on_music_finished() -> void:
	# Restart music if it stops (backup looping mechanism)
	if audio_player and audio_player.stream:
		audio_player.play()
		print("🔄 Music restarted (looping)")


## Stop the background music
func stop_music() -> void:
	if audio_player:
		audio_player.stop()
		print("🎵 Music stopped")


## Pause the background music
func pause_music() -> void:
	if audio_player:
		audio_player.stream_paused = true
		print("🎵 Music paused")


## Resume the background music
func resume_music() -> void:
	if audio_player:
		audio_player.stream_paused = false
		print("🎵 Music resumed")


## Set music volume (0.0 to 1.0)
func set_volume(volume: float) -> void:
	if audio_player:
		audio_player.volume_db = linear_to_db(clamp(volume, 0.0, 1.0))


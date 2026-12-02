extends "res://scripts/match_event.gd"

signal wind_acceleration_requested(acceleration: float)

const WIND_ACCELERATION := 720.0
const WindEffects := preload("res://scripts/wind_effects.gd")

@export var pitch_effects: WindEffects

var direction_rng := RandomNumberGenerator.new()
var direction := 1

func announce() -> void:
	direction = -1 if direction_rng.randi_range(0, 1) == 0 else 1
	badge.set_directional_cue("WIND BLOWS LEFT" if direction < 0 else "WIND BLOWS RIGHT", direction)
	super.announce()

func activate() -> void:
	wind_acceleration_requested.emit(direction * WIND_ACCELERATION)
	pitch_effects.start(direction)

func finish() -> void:
	super.finish()
	wind_acceleration_requested.emit(0.0)
	pitch_effects.fade_out()

func reset() -> void:
	super.reset()
	wind_acceleration_requested.emit(0.0)
	pitch_effects.clear()

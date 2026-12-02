extends "res://scripts/match_event.gd"

signal speed_scale_requested(speed_scale: float)

const SPEED_SCALE := 0.75
const WinterEffects := preload("res://scripts/winter_effects.gd")

@export var pitch_effects: WinterEffects

func activate() -> void:
	speed_scale_requested.emit(SPEED_SCALE)
	pitch_effects.set_active(true)

func finish() -> void:
	super.finish()
	speed_scale_requested.emit(1.0)
	pitch_effects.set_active(false)

func reset() -> void:
	super.reset()
	speed_scale_requested.emit(1.0)
	pitch_effects.clear()

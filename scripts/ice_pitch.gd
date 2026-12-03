extends "res://scripts/match_event.gd"

signal release_friction_scale_requested(friction_scale: float)

const RELEASE_FRICTION_SCALE := 0.10
const IceEffects := preload("res://scripts/ice_effects.gd")

@export var pitch_effects: IceEffects

func activate() -> void:
	release_friction_scale_requested.emit(RELEASE_FRICTION_SCALE)
	pitch_effects.set_active(true)

func finish() -> void:
	super.finish()
	release_friction_scale_requested.emit(1.0)
	pitch_effects.set_active(false)

func reset() -> void:
	super.reset()
	release_friction_scale_requested.emit(1.0)
	pitch_effects.clear()

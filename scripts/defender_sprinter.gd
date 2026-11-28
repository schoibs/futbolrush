extends "res://scripts/defender.gd"

func _ready() -> void:
	super._ready()
	var flash := create_tween().set_loops()
	flash.tween_property(run_animation.material, "shader_parameter/flash_amount", 1.0, 0.1)
	flash.tween_interval(0.15)
	flash.tween_property(run_animation.material, "shader_parameter/flash_amount", 0.0, 0.2)
	flash.tween_interval(0.6)

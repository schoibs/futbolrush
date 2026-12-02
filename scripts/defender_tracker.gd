extends "res://scripts/defender.gd"

@export var tracking_speed := 140.0
@export var tracking_seconds := 1.5
@export var horizontal_margin := 30.0

var target: Node2D
var tracking_time := 0.0

func _physics_process(delta: float) -> void:
	if tracking_time < tracking_seconds and is_instance_valid(target):
		var step := minf(delta * play_speed_scale, tracking_seconds - tracking_time)
		position.x = move_toward(position.x, target.position.x, tracking_speed * step)
		var viewport_width := get_viewport_rect().size.x
		position.x = clampf(position.x, horizontal_margin, viewport_width - horizontal_margin)
		tracking_time += step

	super._physics_process(delta)

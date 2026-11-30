extends Node2D

const DEFAULT_RANGE_DEGREES := 35.0
const DEFAULT_SWEEP_SPEED := 110.0
const AIM_PIXEL := 4.0
const AIM_GOLD := Color("#ffda7d")

@export var aim_length := 95.0

var aim_range_degrees := DEFAULT_RANGE_DEGREES
var sweep_speed := DEFAULT_SWEEP_SPEED
var current_degrees := 0.0
var sweep_direction := 1.0

func set_sweep(range_degrees: float, speed: float) -> void:
	aim_range_degrees = range_degrees
	sweep_speed = speed
	current_degrees = clampf(current_degrees, -aim_range_degrees, aim_range_degrees)
	queue_redraw()

func advance(delta: float) -> void:
	current_degrees += sweep_direction * sweep_speed * delta
	if current_degrees >= aim_range_degrees:
		current_degrees = aim_range_degrees
		sweep_direction = -1.0
	elif current_degrees <= -aim_range_degrees:
		current_degrees = -aim_range_degrees
		sweep_direction = 1.0
	queue_redraw()

func reset() -> void:
	current_degrees = 0.0
	sweep_direction = 1.0
	queue_redraw()

func get_aim_direction() -> Vector2:
	var radians := deg_to_rad(current_degrees)
	return Vector2(sin(radians), -cos(radians)).normalized()

func _draw() -> void:
	var pixel_size := Vector2.ONE * AIM_PIXEL
	var direction := get_aim_direction()
	for step in range(1, 6):
		var point := (direction * aim_length * step / 7.0).snapped(pixel_size)
		draw_rect(Rect2(point, pixel_size), AIM_GOLD)

	var tip := direction * aim_length
	var across := direction.orthogonal()
	for row in range(3):
		for column in range(-row, row + 1):
			var point := (tip - direction * row * AIM_PIXEL + across * column * AIM_PIXEL).snapped(pixel_size)
			draw_rect(Rect2(point, pixel_size), AIM_GOLD)

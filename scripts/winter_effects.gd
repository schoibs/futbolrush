extends Node2D

const FADE_DURATION := 0.2
const SNOW_COUNT := 44
const SNOW_COLOR := Color("#d3f1ff")
const PITCH_TINT := Color(0.22, 0.53, 0.91, 0.24)

var opacity := 0.0
var target_opacity := 0.0
var snow_elapsed := 0.0

func _ready() -> void:
	clear()

func set_active(active: bool) -> void:
	target_opacity = 1.0 if active else 0.0
	show()
	set_process(true)

func clear() -> void:
	target_opacity = 0.0
	opacity = 0.0
	snow_elapsed = 0.0
	set_process(false)
	hide()

func _process(delta: float) -> void:
	opacity = move_toward(opacity, target_opacity, delta / FADE_DURATION)
	if opacity == 0.0 and target_opacity == 0.0:
		clear()
		return

	snow_elapsed += delta
	queue_redraw()

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, viewport_size), Color(PITCH_TINT, PITCH_TINT.a * opacity))

	for index in range(SNOW_COUNT):
		var drift_speed := Vector2(12.0 + (index % 3) * 5.0, 30.0 + (index % 5) * 9.0)
		var drift := Vector2(index * 101.0, index * 173.0) + drift_speed * snow_elapsed
		var point := Vector2(fposmod(drift.x, viewport_size.x), fposmod(drift.y, viewport_size.y))
		point = point.snapped(Vector2(4, 4))
		var color := Color(SNOW_COLOR, opacity * (0.34 + (index % 3) * 0.10))
		if index % 4 == 0:
			draw_rect(Rect2(point + Vector2(-4, 0), Vector2(12, 4)), color)
			draw_rect(Rect2(point + Vector2(0, -4), Vector2(4, 4)), color)
			draw_rect(Rect2(point + Vector2(0, 4), Vector2(4, 4)), color)
		else:
			draw_rect(Rect2(point, Vector2(4, 4)), color)

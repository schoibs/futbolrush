extends Node2D

const FADE_DURATION := 0.2
const STREAK_COUNT := 24
const STREAK_COLOR := Color("#dbf4e7")
const PIXEL := Vector2(4, 4)

var direction := 1
var opacity := 0.0
var target_opacity := 0.0
var drift_elapsed := 0.0

func _ready() -> void:
	clear()

func start(wind_direction: int) -> void:
	direction = wind_direction
	target_opacity = 1.0
	show()
	set_process(true)

func fade_out() -> void:
	target_opacity = 0.0

func clear() -> void:
	opacity = 0.0
	target_opacity = 0.0
	drift_elapsed = 0.0
	set_process(false)
	hide()

func _process(delta: float) -> void:
	opacity = move_toward(opacity, target_opacity, delta / FADE_DURATION)
	if opacity == 0.0 and target_opacity == 0.0:
		clear()
		return

	drift_elapsed += delta
	queue_redraw()

func _draw() -> void:
	var viewport_size := get_viewport_rect().size
	var wrap_margin := 32.0
	for index in range(STREAK_COUNT):
		var speed := 145.0 + (index % 5) * 24.0
		var drift := index * 263.0 + direction * speed * drift_elapsed
		var x := fposmod(drift, viewport_size.x + wrap_margin * 2.0) - wrap_margin
		var y := (index + 0.5) / STREAK_COUNT * viewport_size.y
		var tip := Vector2(x, y).snapped(PIXEL)
		var tail_length := 12.0 + (index % 3) * 4.0
		var tail_x := minf(tip.x, tip.x - direction * tail_length)
		var alpha := opacity * (0.23 + (index % 3) * 0.04)
		draw_rect(Rect2(tail_x, tip.y, tail_length + PIXEL.x, PIXEL.y), Color(STREAK_COLOR, alpha))
		var shoulder := tip - Vector2(direction * PIXEL.x, 0.0)
		draw_rect(Rect2(shoulder - Vector2(0.0, PIXEL.y), PIXEL), Color(STREAK_COLOR, alpha))
		draw_rect(Rect2(shoulder + Vector2(0.0, PIXEL.y), PIXEL), Color(STREAK_COLOR, alpha))

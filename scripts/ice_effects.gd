extends Node2D

const Player := preload("res://scripts/player.gd")
const ICE_SHEEN := preload("res://art/sprites/events/ice_sheen.png")
const FADE_DURATION := 0.2
const SCUFF_DURATION := 0.18
const MIN_DRIFT_SPEED := 45.0
const SCUFF_COLOR := Color("#dbf4ff")
const FEET_OFFSET := Vector2(0, 20)
const PIXEL := Vector2(4, 4)

@export var player: Player

var active := false
var opacity := 0.0
var scuff_position := Vector2.ZERO
var scuff_time_left := 0.0

func _ready() -> void:
	clear()

func set_active(enabled: bool) -> void:
	active = enabled
	show()
	set_process(true)

func clear() -> void:
	active = false
	opacity = 0.0
	scuff_time_left = 0.0
	set_process(false)
	hide()

func _process(delta: float) -> void:
	opacity = move_toward(opacity, 1.0 if active else 0.0, delta / FADE_DURATION)
	if opacity == 0.0 and not active:
		clear()
		return

	scuff_time_left = maxf(scuff_time_left - delta, 0.0)
	if scuff_time_left == 0.0 and active and not player.has_movement_input:
		if player.velocity.length_squared() >= MIN_DRIFT_SPEED * MIN_DRIFT_SPEED:
			var behind_feet := FEET_OFFSET - player.velocity.normalized() * 12.0
			scuff_position = to_local(player.global_position + behind_feet).snapped(PIXEL)
			scuff_time_left = SCUFF_DURATION
	queue_redraw()

func _draw() -> void:
	var viewport_rect := Rect2(Vector2.ZERO, get_viewport_rect().size)
	draw_texture_rect(ICE_SHEEN, viewport_rect, false, Color(1.0, 1.0, 1.0, opacity))

	if scuff_time_left > 0.0:
		var color := Color(SCUFF_COLOR, 0.75 * opacity * scuff_time_left / SCUFF_DURATION)
		draw_rect(Rect2(scuff_position - Vector2(8, 4), Vector2(12, 4)), color)
		draw_rect(Rect2(scuff_position + Vector2(4, 4), Vector2(8, 4)), color)

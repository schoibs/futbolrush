extends Node2D

signal ball_entered(ball: Area2D)

const PIXEL := 4.0
const FRAME_LIGHT := Color("#eef6da")
const FRAME_SHADE := Color("#87adab")
const NET_LIGHT := Color("#436979")

@export var size := Vector2(220.0, 70.0)

@onready var half_size := (size * 0.5).snapped(Vector2.ONE * PIXEL)

var physics_motion := Vector2.ZERO
var celebration_progress := 1.0:
	set(value):
		celebration_progress = value
		queue_redraw()
var celebration_tween: Tween

func _draw() -> void:
	var tiers := 3
	var tier_height := half_size.y * 2.0 / tiers
	draw_rect(Rect2(-half_size + Vector2(0, 8), half_size * 2.0), Color(0.025, 0.065, 0.12, 0.55))

	for tier in range(tiers):
		var y := -half_size.y + tier * tier_height
		var edge := half_size.x - (tiers - tier - 1) * PIXEL
		draw_rect(Rect2(-edge, y, edge * 2.0, tier_height), Color("#183343"))
		for x in range(-int(edge) + 16, int(edge) - 12, 16):
			draw_rect(Rect2(x, y, PIXEL, tier_height), NET_LIGHT)
		draw_rect(Rect2(-edge, y + tier_height - PIXEL, edge * 2.0, PIXEL), NET_LIGHT)
		draw_rect(Rect2(-edge, y, PIXEL * 2, tier_height), FRAME_LIGHT)
		draw_rect(Rect2(edge - PIXEL * 2, y, PIXEL * 2, tier_height), FRAME_SHADE)

	var back_edge := half_size.x - (tiers - 1) * PIXEL
	draw_rect(Rect2(-back_edge, -half_size.y, back_edge * 2.0, PIXEL * 2), FRAME_LIGHT)
	draw_rect(Rect2(-half_size.x + 8.0, half_size.y - PIXEL, half_size.x * 2.0 - 16.0, PIXEL), Color("#dfb06c"))

	if celebration_progress < 1.0:
		var alpha := 1.0 - celebration_progress
		for i in range(8):
			var angle := TAU * i / 8.0
			var offset := Vector2.RIGHT.rotated(angle) * (35.0 + celebration_progress * 45.0)
			draw_rect(Rect2(offset - Vector2.ONE * PIXEL, Vector2.ONE * PIXEL * 2.0), Color(1.0, 0.855, 0.49, alpha))

func play_goal_feedback() -> void:
	if celebration_tween:
		celebration_tween.kill()
	celebration_progress = 0.0
	celebration_tween = create_tween()
	celebration_tween.tween_property(self, "celebration_progress", 1.0, 0.7)

func clear_goal_feedback() -> void:
	if celebration_tween:
		celebration_tween.kill()
	celebration_progress = 1.0

func resolve_shot(
	ball: Area2D, target: Vector2, delta: float, start_fraction: float, end_fraction: float
) -> bool:
	# Work in the moving goal's frame so a post can also move into the ball.
	var start := ball.global_position - global_position + physics_motion * (1.0 - start_fraction)
	var end := target - global_position + physics_motion * (1.0 - end_fraction)
	var radius := (ball.hitbox.shape as CircleShape2D).radius
	var post_x := half_size.x - PIXEL
	var post_y := half_size.y - PIXEL
	var impact_fraction := INF
	var impact_normal := Vector2.ZERO
	for x in [-post_x, post_x]:
		var post := Vector2(x, post_y)
		var contact := Geometry2D.segment_intersects_circle(start, end, post, radius + PIXEL)
		if contact >= 0.0 and contact < impact_fraction:
			var normal := (start.lerp(end, contact) - post).normalized()
			if (end - start).dot(normal) < 0.0:
				impact_fraction = contact
				impact_normal = normal

	# Score when the trailing edge of the ball reaches the goal line.
	var scoring_y := post_y - radius
	if start.y > scoring_y and end.y <= scoring_y:
		var crossing := (scoring_y - start.y) / (end.y - start.y)
		var crossing_x := lerpf(start.x, end.x, crossing)
		if crossing < impact_fraction and absf(crossing_x) < post_x - PIXEL:
			ball.global_position = ball.global_position.lerp(target, crossing)
			ball_entered.emit(ball)
			return true

	if impact_normal == Vector2.ZERO:
		return false

	var impact_time := delta * (end_fraction - start_fraction) * impact_fraction
	var contact_position := global_position + start.lerp(end, impact_fraction)
	ball.bounce_from_goalpost(contact_position, impact_normal, physics_motion / delta, impact_time)
	return true

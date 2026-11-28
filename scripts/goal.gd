extends Area2D

signal ball_entered(ball: Area2D)

const PIXEL := 4.0
const FRAME_LIGHT := Color("#eef6da")
const FRAME_SHADE := Color("#87adab")
const NET_LIGHT := Color("#436979")

@onready var goal_shape: RectangleShape2D = $CollisionShape2D.shape

var celebration_progress := 1.0:
	set(value):
		celebration_progress = value
		queue_redraw()
var celebration_tween: Tween

func _ready() -> void:
	area_entered.connect(_on_area_entered)

func _draw() -> void:
	var half_size := Vector2(snappedf(goal_shape.size.x, PIXEL * 2), snappedf(goal_shape.size.y, PIXEL * 2)) * 0.5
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

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("ball"):
		ball_entered.emit(area)

extends Area2D

signal shot_missed

enum BallState { READY, IN_FLIGHT }

const BALL_PIXELS := [
	"  ###  ",
	" #..+# ",
	"#.##..#",
	"#.##.+#",
	"#...+##",
	" #+### ",
	"  ###  ",
]
const BALL_COLORS := {
	"#": Color("#15263b"),
	".": Color("#f6f4df"),
	"+": Color("#a0bcc6"),
}

@export_group("Bounce")

@export var ready_offset := Vector2(0.0, -52.0)
@export var shot_speed := 900.0
@export var offscreen_margin := 80.0
@export var reset_delay := 0.25
@export var ball_radius := 14.0
@export var show_while_ready := false

@export var bounce_damping := 0.92
@export var min_bounce_speed := 650.0
@export var bounce_separation := 0.5
@export var bounce_cooldown := 0.08

@onready var hitbox: CollisionShape2D = $CollisionShape2D

var state := BallState.READY
var velocity := Vector2.ZERO
var shot_origin := Vector2.ZERO
var player: Node2D
var reset_pending := false
var reset_time_remaining := 0.0
var last_bounced_defender_id := 0
var bounce_cooldown_remaining := 0.0

func _ready() -> void:
	add_to_group("ball")
	area_entered.connect(_on_area_entered)

func setup(follow_player: Node2D) -> void:
	player = follow_player
	reset_to_ready()

func _physics_process(delta: float) -> void:
	update_bounce_cooldown(delta)

	if reset_pending:
		reset_time_remaining -= delta
		if reset_time_remaining <= 0.0:
			reset_to_ready()
		return

	if state == BallState.READY:
		follow_player()
	elif state == BallState.IN_FLIGHT:
		global_position += velocity * delta

		if is_offscreen():
			shot_missed.emit()
			schedule_reset()

func _draw() -> void:
	var pixel := ball_radius * 2.0 / BALL_PIXELS.size()
	var shadow := Color(0.025, 0.065, 0.12, 0.55)
	draw_rect(Rect2(-pixel * 2.0, pixel * 1.5, pixel * 5.0, pixel * 3.0), shadow)
	for y in range(BALL_PIXELS.size()):
		var row: String = BALL_PIXELS[y]
		for x in range(row.length()):
			if row[x] == " ":
				continue
			var origin := Vector2(x, y) * pixel - Vector2.ONE * ball_radius
			draw_rect(Rect2(origin, Vector2.ONE * pixel), BALL_COLORS[row[x]])

func follow_player() -> void:
	if player == null:
		return

	global_position = player.global_position + ready_offset

func launch(direction: Vector2) -> bool:
	if not is_ready():
		return false

	if direction == Vector2.ZERO:
		return false

	follow_player()
	shot_origin = global_position
	state = BallState.IN_FLIGHT
	velocity = direction.normalized() * shot_speed
	visible = true
	resolve_launch_overlaps()
	return true

func resolve_launch_overlaps() -> void:
	# An overlap that started while the ball was ready won't emit area_entered again.
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = hitbox.shape
	query.transform = hitbox.global_transform
	query.collision_mask = collision_mask
	query.collide_with_bodies = false
	query.collide_with_areas = true
	query.exclude = [get_rid()]

	for hit in get_world_2d().direct_space_state.intersect_shape(query):
		var area := hit.collider as Area2D
		if area != null and area.is_in_group("defender"):
			bounce_from_defender(area)

func handle_goal() -> void:
	if not is_in_flight():
		return

	schedule_reset()

func reset_to_ready() -> void:
	state = BallState.READY
	velocity = Vector2.ZERO
	reset_pending = false
	reset_time_remaining = 0.0
	last_bounced_defender_id = 0
	bounce_cooldown_remaining = 0.0
	follow_player()
	visible = show_while_ready

func schedule_reset() -> void:
	state = BallState.READY
	velocity = Vector2.ZERO
	reset_pending = true
	reset_time_remaining = reset_delay
	visible = false

func is_ready() -> bool:
	return state == BallState.READY and not reset_pending

func is_in_flight() -> bool:
	return state == BallState.IN_FLIGHT and not reset_pending

func is_offscreen() -> bool:
	var viewport_size := get_viewport_rect().size

	return (
		global_position.x < -offscreen_margin
		or global_position.x > viewport_size.x + offscreen_margin
		or global_position.y < -offscreen_margin
		or global_position.y > viewport_size.y + offscreen_margin
	)
	
func update_bounce_cooldown(delta: float) -> void:
	if bounce_cooldown_remaining <= 0.0:
		return

	bounce_cooldown_remaining = maxf(bounce_cooldown_remaining - delta, 0.0)

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("defender"):
		bounce_from_defender(area)

func bounce_from_defender(defender: Area2D) -> void:
	if not is_in_flight():
		return

	var defender_id := defender.get_instance_id()
	if defender_id == last_bounced_defender_id and bounce_cooldown_remaining > 0.0:
		return

	var defender_hitbox: CollisionShape2D = defender.hitbox
	var contacts := hitbox.shape.collide_and_get_contacts(
		hitbox.global_transform, defender_hitbox.shape, defender_hitbox.global_transform
	)
	if contacts.is_empty():
		return

	# The contact pair runs from the ball surface to the defender surface.
	var separation := contacts[1] - contacts[0]
	var normal := separation.normalized()
	if normal == Vector2.ZERO:
		normal = (hitbox.global_position - contacts[1]).normalized()

	global_position += separation + normal * bounce_separation
	if velocity.dot(normal) >= 0.0:
		return

	velocity = velocity.bounce(normal) * bounce_damping
	if velocity.length() < min_bounce_speed:
		velocity = velocity.normalized() * min_bounce_speed

	last_bounced_defender_id = defender_id
	bounce_cooldown_remaining = bounce_cooldown

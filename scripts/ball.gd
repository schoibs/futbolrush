extends Area2D

signal shot_missed

enum BallState { READY, IN_FLIGHT }

const Goal := preload("res://scripts/goal.gd")
# Distance from the viewport edge to the painted sideline in pitch_pixel.png.
const SIDELINE_INSET_RATIO := 5.0 / 180.0
const WIND_LAUNCH_BOOST_SECONDS := 0.4
const TRAIL_LENGTH := 6
const TRAIL_COLOR := Color("#b8edff")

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
@export var max_flight_time := 2.0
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
var goal: Goal
var flight_time_remaining := 0.0
var shot_speed_scale := 1.0
var shot_wind_acceleration := 0.0
var shot_trail: Array[Vector2] = []
var reset_pending := false
var reset_time_remaining := 0.0
var sideline_bounce_used := false
var last_bounced_defender_id := 0
var bounce_cooldown_remaining := 0.0

func _ready() -> void:
	add_to_group("ball")
	area_entered.connect(_on_area_entered)

func setup(follow_player: Node2D, shot_goal: Goal) -> void:
	player = follow_player
	goal = shot_goal
	reset_to_ready()

func _physics_process(delta: float) -> void:
	if reset_pending:
		reset_time_remaining -= delta
		if reset_time_remaining <= 0.0:
			reset_to_ready()
		return

	if state == BallState.READY:
		follow_player()
	elif state == BallState.IN_FLIGHT:
		var shot_delta := delta * shot_speed_scale
		update_bounce_cooldown(shot_delta)
		flight_time_remaining -= shot_delta
		if flight_time_remaining <= 0.0:
			shot_missed.emit()
			reset_to_ready()
		else:
			if shot_speed_scale < 1.0 or shot_wind_acceleration != 0.0:
				shot_trail.append(global_position)
				if shot_trail.size() > TRAIL_LENGTH:
					shot_trail.pop_front()
				queue_redraw()
			move_shot(shot_delta)

func move_shot(delta: float) -> void:
	var viewport_size := get_viewport_rect().size
	var sideline_inset := viewport_size.x * SIDELINE_INSET_RATIO
	var radius := (hitbox.shape as CircleShape2D).radius
	var step_velocity := velocity
	step_velocity.x += shot_wind_acceleration * delta * 0.5
	var next_position := global_position + step_velocity * delta
	var remaining_time := delta

	if not sideline_bounce_used and step_velocity.x != 0.0:
		var wall_x := sideline_inset + radius
		if step_velocity.x > 0.0:
			wall_x = viewport_size.x - wall_x
		var impact_time := maxf((wall_x - global_position.x) / step_velocity.x, 0.0)
		var impact_y := global_position.y + velocity.y * impact_time
		if impact_time <= delta and impact_y >= 0.0 and impact_y <= viewport_size.y:
			var impact_position := Vector2(wall_x, impact_y)
			if goal.resolve_shot(self, impact_position, delta, 0.0, impact_time / delta):
				return
			global_position = impact_position
			# Reflect the impact velocity and keep applying the same wind after the bounce.
			velocity.x = -(velocity.x + shot_wind_acceleration * impact_time)
			remaining_time = delta - impact_time
			var rebound_speed := velocity.x + shot_wind_acceleration * remaining_time * 0.5
			next_position.x = wall_x + rebound_speed * remaining_time
			sideline_bounce_used = true

	if goal.resolve_shot(self, next_position, delta, 1.0 - remaining_time / delta, 1.0):
		return

	velocity.x += shot_wind_acceleration * remaining_time
	global_position = next_position
	var side_exit_inset := sideline_inset - radius if sideline_bounce_used else -offscreen_margin
	if (
		global_position.x < side_exit_inset
		or global_position.x > viewport_size.x - side_exit_inset
		or global_position.y < -offscreen_margin
		or global_position.y > viewport_size.y + offscreen_margin
	):
		shot_missed.emit()
		schedule_reset()

func _draw() -> void:
	var pixel := ball_radius * 2.0 / BALL_PIXELS.size()
	var grid := Vector2.ONE * pixel
	var trail_opacity := 0.34 if shot_wind_acceleration != 0.0 else 0.65
	for index in range(shot_trail.size()):
		var point := (shot_trail[index] - global_position).snapped(grid)
		var alpha := trail_opacity * (index + 1) / TRAIL_LENGTH
		draw_rect(Rect2(point - grid, grid * 2.0), Color(TRAIL_COLOR, alpha))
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

func launch(direction: Vector2, speed_scale: float = 1.0, wind_acceleration: float = 0.0) -> bool:
	if not is_ready():
		return false

	if direction == Vector2.ZERO:
		return false

	follow_player()
	shot_origin = global_position
	state = BallState.IN_FLIGHT
	shot_speed_scale = speed_scale
	shot_wind_acceleration = wind_acceleration
	velocity = direction.normalized() * shot_speed
	# Start with some sideways speed from the wind before it builds during flight.
	velocity.x += shot_wind_acceleration * WIND_LAUNCH_BOOST_SECONDS
	flight_time_remaining = max_flight_time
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
	flight_time_remaining = 0.0
	shot_speed_scale = 1.0
	shot_wind_acceleration = 0.0
	shot_trail.clear()
	queue_redraw()
	reset_pending = false
	reset_time_remaining = 0.0
	sideline_bounce_used = false
	last_bounced_defender_id = 0
	bounce_cooldown_remaining = 0.0
	follow_player()
	visible = show_while_ready

func schedule_reset() -> void:
	state = BallState.READY
	velocity = Vector2.ZERO
	shot_wind_acceleration = 0.0
	shot_trail.clear()
	reset_pending = true
	reset_time_remaining = reset_delay
	visible = false

func is_ready() -> bool:
	return state == BallState.READY and not reset_pending

func is_in_flight() -> bool:
	return state == BallState.IN_FLIGHT and not reset_pending

func has_bounced() -> bool:
	return sideline_bounce_used or last_bounced_defender_id != 0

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

	reflect_bounce(normal)
	last_bounced_defender_id = defender_id
	bounce_cooldown_remaining = bounce_cooldown

func bounce_from_goalpost(
	contact_position: Vector2, normal: Vector2, post_velocity: Vector2, impact_time: float
) -> void:
	global_position = contact_position + normal * bounce_separation
	velocity.x += shot_wind_acceleration * impact_time
	reflect_bounce(normal, post_velocity)

func reflect_bounce(normal: Vector2, surface_velocity := Vector2.ZERO) -> void:
	var rebound := (velocity - surface_velocity).bounce(normal) * bounce_damping
	if rebound.length() < min_bounce_speed:
		rebound = rebound.normalized() * min_bounce_speed
	velocity = rebound + surface_velocity

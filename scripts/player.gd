extends Area2D

signal shoot_requested(direction: Vector2)

const AIM_PIXEL := 4.0
const AIM_GOLD := Color("#ffda7d")

@export var max_speed := 520.0
@export var acceleration := 10.0
@export var friction := 14.0
@export var half_width := 28.0
@export var half_height := 80.0

@export_group("Aim")
@export var aim_min_degrees := -35.0
@export var aim_max_degrees := 35.0
@export var aim_sweep_speed := 110.0
@export var aim_length := 95.0

@onready var player_animation: AnimatedSprite2D = $PlayerAnimation
@onready var aim_indicator: Node2D = $AimIndicator

var velocity := Vector2.ZERO
var current_aim_degrees := 0.0
var aim_sweep_direction := 1.0

func _ready() -> void:
	add_to_group("player")
	
	if player_animation.sprite_frames != null and player_animation.sprite_frames.has_animation("dribble"):
		player_animation.play("dribble")

	aim_indicator.draw.connect(_draw_aim_indicator)
	reset_aim()
	set_aim_active(false)

func _physics_process(delta: float) -> void:
	update_movement(delta)
	update_aim(delta)
	handle_shoot_input()
	
func update_movement(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")

	var response := acceleration if direction != Vector2.ZERO else friction
	velocity = velocity.lerp(direction * max_speed, 1.0 - exp(-response * delta))

	position += velocity * delta

	var viewport_size := get_viewport_rect().size
	var clamped_position := Vector2(
		clampf(position.x, half_width, viewport_size.x - half_width),
		clampf(position.y, viewport_size.y * 0.5 + half_height, viewport_size.y - half_height)
	)
	if position.x != clamped_position.x:
		velocity.x = 0.0
	if position.y != clamped_position.y:
		velocity.y = 0.0
	position = clamped_position

func update_aim(delta: float) -> void:
	current_aim_degrees += aim_sweep_direction * aim_sweep_speed * delta

	if current_aim_degrees >= aim_max_degrees:
		current_aim_degrees = aim_max_degrees
		aim_sweep_direction = -1.0
	elif current_aim_degrees <= aim_min_degrees:
		current_aim_degrees = aim_min_degrees
		aim_sweep_direction = 1.0

	update_aim_visual()
	
func update_aim_visual() -> void:
	aim_indicator.queue_redraw()

func _draw_aim_indicator() -> void:
	var pixel_size := Vector2.ONE * AIM_PIXEL
	var direction := get_aim_direction()
	for step in range(1, 6):
		var point := (direction * aim_length * step / 7.0).snapped(pixel_size)
		aim_indicator.draw_rect(Rect2(point, pixel_size), AIM_GOLD)

	var tip := direction * aim_length
	var across := direction.orthogonal()
	for row in range(3):
		for column in range(-row, row + 1):
			var point := (tip - direction * row * AIM_PIXEL + across * column * AIM_PIXEL).snapped(pixel_size)
			aim_indicator.draw_rect(Rect2(point, pixel_size), AIM_GOLD)
	
func get_aim_direction() -> Vector2:
	var radians := deg_to_rad(current_aim_degrees)
	return Vector2(sin(radians), -cos(radians)).normalized()
	
func handle_shoot_input() -> void:
	if Input.is_action_just_pressed("shoot"):
		shoot_requested.emit(get_aim_direction())

func reset_aim() -> void:
	current_aim_degrees = 0.0
	aim_sweep_direction = 1.0
	update_aim_visual()

func set_aim_active(active: bool) -> void:
	aim_indicator.visible = active

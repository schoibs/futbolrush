extends Area2D

signal shoot_requested(direction: Vector2)

const AimIndicator := preload("res://scripts/aim_indicator.gd")

@export var max_speed := 520.0
@export var acceleration := 10.0
@export var friction := 14.0
@export var half_width := 28.0
@export var half_height := 80.0

@onready var player_animation: AnimatedSprite2D = $PlayerAnimation
@onready var aim_indicator: AimIndicator = $AimIndicator

var velocity := Vector2.ZERO
var play_speed_scale := 1.0
var has_movement_input := false
var _release_friction_scale := 1.0

func _ready() -> void:
	add_to_group("player")
	
	if player_animation.sprite_frames != null and player_animation.sprite_frames.has_animation("dribble"):
		player_animation.play("dribble")

	reset_aim()
	set_aim_active(false)

func _physics_process(delta: float) -> void:
	var movement_delta := delta * play_speed_scale
	update_movement(movement_delta)
	aim_indicator.advance(movement_delta)
	handle_shoot_input()
	
func update_movement(delta: float) -> void:
	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	has_movement_input = direction != Vector2.ZERO

	var response := acceleration if has_movement_input else friction * _release_friction_scale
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

func set_aim_settings(range_degrees: float, sweep_speed: float) -> void:
	aim_indicator.set_sweep(range_degrees, sweep_speed)

func set_play_speed_scale(speed_scale: float) -> void:
	play_speed_scale = speed_scale
	player_animation.speed_scale = speed_scale

func set_release_friction_scale(friction_scale: float) -> void:
	_release_friction_scale = friction_scale

func handle_shoot_input() -> void:
	if Input.is_action_just_pressed("shoot"):
		shoot_requested.emit(aim_indicator.get_aim_direction())

func reset_aim() -> void:
	aim_indicator.reset()

func set_aim_active(active: bool) -> void:
	aim_indicator.visible = active

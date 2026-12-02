extends Area2D

signal hit_player
signal close_call

const CLOSE_CALL_MARGIN := 16.0

@export var speed := 300.0
@export var half_height := 38.0

@onready var hitbox: CollisionShape2D = $CollisionShape2D
@onready var run_animation: AnimatedSprite2D = $RunAnimation

var player_hitbox: CollisionShape2D
var combined_hitbox_half_size := Vector2.ZERO
var previous_player_x := 0.0
var was_near_player := false
var made_close_dodge := false
var close_call_resolved := false
var play_speed_scale := 1.0

func _ready() -> void:
	add_to_group("defender")
	area_entered.connect(_on_area_entered)

	if is_instance_valid(player_hitbox):
		var defender_size := (hitbox.shape as RectangleShape2D).size
		var player_size := (player_hitbox.shape as RectangleShape2D).size
		combined_hitbox_half_size = (defender_size + player_size) * 0.5
		previous_player_x = player_hitbox.global_position.x

	if run_animation.sprite_frames != null and run_animation.sprite_frames.has_animation("run"):
		run_animation.play("run")

func _physics_process(delta: float) -> void:
	position.y += speed * delta * play_speed_scale
	check_close_call()

	var viewport_height := get_viewport_rect().size.y
	if position.y - half_height > viewport_height:
		queue_free()

func set_play_speed_scale(speed_scale: float) -> void:
	play_speed_scale = speed_scale
	run_animation.speed_scale = speed_scale

func check_close_call() -> void:
	if close_call_resolved or not is_instance_valid(player_hitbox):
		return

	var player_position := player_hitbox.global_position
	var offset := player_position - hitbox.global_position
	var gap := (offset.abs() - combined_hitbox_half_size).max(Vector2.ZERO)
	var is_near_player := gap.length_squared() <= CLOSE_CALL_MARGIN * CLOSE_CALL_MARGIN
	var moved_sideways_away := (player_position.x - previous_player_x) * offset.x > 0.0
	if (was_near_player or is_near_player) and moved_sideways_away:
		made_close_dodge = true
	was_near_player = is_near_player
	previous_player_x = player_position.x

	if offset.y < -combined_hitbox_half_size.y - CLOSE_CALL_MARGIN:
		close_call_resolved = true
		if made_close_dodge:
			close_call.emit()

func _on_area_entered(area: Area2D) -> void:
	if area.is_in_group("player"):
		close_call_resolved = true
		hit_player.emit()

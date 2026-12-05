extends Node2D

enum GameState { START, PLAYING, GAME_OVER }

const AimIndicator := preload("res://scripts/aim_indicator.gd")
const EventScheduler := preload("res://scripts/event_scheduler.gd")
const MatchEvent := preload("res://scripts/match_event.gd")

@export_group("Difficulty")
@export var intro_spawn_interval := 1.20
@export var mid_spawn_interval := 0.85
@export var late_spawn_interval := 0.70
@export var intro_speed_range := Vector2(260.0, 320.0)
@export var mid_speed_range := Vector2(330.0, 430.0)
@export var late_speed_range := Vector2(430.0, 500.0)
@export var intro_grace_seconds := 10.0
@export var safe_intro_gap := 140.0

@export var defender_scene: PackedScene
@export var defender_half_width := 30.0
@export var defender_start_y := -50.0

@export var sprinter_defender_scene: PackedScene
@export var mid_sprinter_chance := 0.10
@export var late_sprinter_chance := 0.20
@export var sprinter_speed_bonus := 120.0
@export var tracker_defender_scene: PackedScene
@export var mid_tracker_chance := 0.10
@export var late_tracker_chance := 0.20
@export var heavy_defender_scene: PackedScene
@export var mid_heavy_chance := 0.25
@export var late_heavy_chance := 0.15
@export var heavy_speed_multiplier := 0.65
@export var heavy_half_width := 55.0
@export var goal_y := 45.0

@export_group("Moving Goal")
@export var goal_move_speed := 80.0
@export var goal_half_width := 110.0
@export var goal_horizontal_margin := 24.0

@export_group("Random Events")
@export var match_events: Array[MatchEvent] = []

@onready var goal = $Goal
@onready var defender_container: Node2D = $DefenderContainer
@onready var spawn_timer: Timer = $SpawnTimer
@onready var player = $Player
@onready var player_hitbox: CollisionShape2D = $Player/CollisionShape2D
@onready var hud = $HUD
@onready var ball = $Ball
@onready var event_scheduler := EventScheduler.new(match_events)

#user:// is Godot's writable local data path for the current user
const SAVE_PATH := "user://futbolrush.cfg"
const SAVE_SCORE_SECTION := "scores"
const SAVE_BEST_SCORE := "best_score"
const SAVE_AIM_SECTION := "aim"
const SAVE_AIM_RANGE := "range_degrees"
const SAVE_SWEEP_SPEED := "sweep_speed"
const MID_DIFFICULTY_SECONDS := 20.0
const LATE_DIFFICULTY_SECONDS := 60.0
const MID_GOAL_SPEED_MULTIPLIER := 1.5
const LATE_GOAL_SPEED_MULTIPLIER := 1.875
const TIME_BONUS_INTERVAL := 15.0
const RANGE_BONUS_THRESHOLDS := [700.0, 850.0, 1000.0]
const BOUNCE_GOAL_BONUS := 2
const LATE_MISS_PENALTY_SECONDS := 60.0

var game_state := GameState.START
var player_start_position := Vector2.ZERO
var score := 0
var goals := 0
var combo := 0
var missed_last_shot := false
var best_score := 0
var elapsed_time := 0.0
var shot_elapsed_time := 0.0
var goal_move_direction := 1.0
var play_speed_scale := 1.0
var wind_acceleration := 0.0
var save_config := ConfigFile.new()

func _ready() -> void:
	randomize()
	player_start_position = player.position
	ball.setup(player, goal)
	
	position_goal()
	load_save_data()
	
	goal.ball_entered.connect(_on_goal_ball_entered)
	ball.shot_missed.connect(_on_shot_missed)
	player.shoot_requested.connect(_on_player_shoot_requested)
	hud.aim_settings_confirmed.connect(_on_aim_settings_confirmed)

	enter_start_state()

func _process(delta: float) -> void:
	if game_state != GameState.PLAYING:
		return

	var previous_seconds := floori(elapsed_time)
	elapsed_time += delta
	var elapsed_seconds := floori(elapsed_time)
	if elapsed_seconds != previous_seconds:
		hud.set_elapsed_time(elapsed_seconds)
	event_scheduler.advance(elapsed_time)

func _physics_process(delta: float) -> void:
	if game_state == GameState.PLAYING:
		var previous_position: Vector2 = goal.global_position
		update_goal_motion(delta * play_speed_scale)
		goal.physics_motion = goal.global_position - previous_position

func enter_start_state() -> void:
	game_state = GameState.START
	score = 0
	goals = 0
	combo = 0
	missed_last_shot = false
	elapsed_time = 0.0
	spawn_timer.stop()
	event_scheduler.reset()
	clear_defenders()
	reset_player()
	ball.reset_to_ready()
	player.reset_aim()
	player.set_aim_active(false)
	player.set_physics_process(false)
	hud.show_start(best_score)

func start_run() -> void:
	game_state = GameState.PLAYING
	score = 0
	goals = 0
	combo = 0
	missed_last_shot = false
	goal.clear_goal_feedback()
	elapsed_time = 0.0
	spawn_timer.stop()
	event_scheduler.reset()
	clear_defenders()
	reset_player()
	ball.reset_to_ready()
	player.set_aim_settings(hud.get_aim_range(), hud.get_sweep_speed())
	player.reset_aim()
	player.set_aim_active(true)
	player.set_physics_process(true)
	hud.show_playing(score, goals)
	start_spawn_timer()

func start_spawn_timer() -> void:
	spawn_timer.start(get_current_spawn_interval() / play_speed_scale)

func set_play_speed_scale(speed_scale: float) -> void:
	# Convert the time left to the new rate while preserving the countdown's progress.
	if not spawn_timer.is_stopped():
		spawn_timer.start(spawn_timer.time_left * play_speed_scale / speed_scale)
	play_speed_scale = speed_scale
	player.set_play_speed_scale(speed_scale)
	for defender in defender_container.get_children():
		defender.set_play_speed_scale(speed_scale)

func set_wind_acceleration(acceleration: float) -> void:
	wind_acceleration = acceleration

func enter_game_over_state() -> void:
	if game_state == GameState.GAME_OVER:
		return

	game_state = GameState.GAME_OVER
	goal.clear_goal_feedback()
	spawn_timer.stop()
	event_scheduler.reset()
	player.set_physics_process(false)
	player.set_aim_active(false)
	ball.reset_to_ready()
	hud.play_collision_feedback()
	clear_defenders()
	update_best_score()
	hud.show_game_over(score, goals, best_score)

func reset_player() -> void:
	player.position = player_start_position
	player.velocity = Vector2.ZERO

func clear_defenders() -> void:
	for defender in defender_container.get_children():
		defender.queue_free()

func spawn_defender() -> void:
	var chosen_scene := choose_defender_scene()
	var defender = chosen_scene.instantiate()
	defender.speed = get_current_defender_speed()
	defender.player_hitbox = player_hitbox
	
	if chosen_scene == sprinter_defender_scene:
		defender.speed += sprinter_speed_bonus
	elif chosen_scene == tracker_defender_scene:
		defender.target = player
	elif chosen_scene == heavy_defender_scene:
		defender.speed *= heavy_speed_multiplier
		defender.target = player
	
	var spawn_x := get_spawn_x(heavy_half_width if chosen_scene == heavy_defender_scene else defender_half_width)
	defender.position = Vector2(spawn_x, defender_start_y)

	defender.hit_player.connect(_on_defender_hit_player)
	defender.close_call.connect(_on_defender_close_call)
	defender_container.add_child(defender)
	defender.set_play_speed_scale(play_speed_scale)

func get_current_spawn_interval() -> float:
	if elapsed_time < MID_DIFFICULTY_SECONDS:
		return intro_spawn_interval
	if elapsed_time < LATE_DIFFICULTY_SECONDS:
		return mid_spawn_interval
	return late_spawn_interval

func get_current_speed_range() -> Vector2:
	if elapsed_time < MID_DIFFICULTY_SECONDS:
		return intro_speed_range
	if elapsed_time < LATE_DIFFICULTY_SECONDS:
		return mid_speed_range
	return late_speed_range

func get_current_defender_speed() -> float:
	var speed_range := get_current_speed_range()
	return randf_range(speed_range.x, speed_range.y)

func get_spawn_x(half_width: float) -> float:
	var viewport_width := get_viewport_rect().size.x
	var min_x := half_width
	var max_x := viewport_width - half_width

	for _attempt in range(8):
#		try up to 8 random positions and use first one that seems fair
		var candidate := randf_range(min_x, max_x)
		var far_enough_from_player := absf(candidate - player.position.x) >= safe_intro_gap

		if elapsed_time >= intro_grace_seconds or far_enough_from_player:
			return candidate

	return randf_range(min_x, max_x)

func choose_defender_scene() -> PackedScene:
	if elapsed_time < MID_DIFFICULTY_SECONDS:
		return defender_scene

	var is_late_game := elapsed_time >= LATE_DIFFICULTY_SECONDS
	var sprinter_chance := late_sprinter_chance if is_late_game else mid_sprinter_chance
	var tracker_chance := late_tracker_chance if is_late_game else mid_tracker_chance
	var heavy_chance := late_heavy_chance if is_late_game else mid_heavy_chance
	var roll := randf()
	if sprinter_defender_scene != null and roll < sprinter_chance:
		return sprinter_defender_scene
	if tracker_defender_scene != null and roll < sprinter_chance + tracker_chance:
		return tracker_defender_scene
	if heavy_defender_scene != null and roll < sprinter_chance + tracker_chance + heavy_chance:
		return heavy_defender_scene

	return defender_scene

func load_save_data() -> void:
	if save_config.load(SAVE_PATH) != OK:
		return
	best_score = int(save_config.get_value(SAVE_SCORE_SECTION, SAVE_BEST_SCORE, 0))
	hud.set_aim_settings(
		float(save_config.get_value(SAVE_AIM_SECTION, SAVE_AIM_RANGE, AimIndicator.DEFAULT_RANGE_DEGREES)),
		float(save_config.get_value(SAVE_AIM_SECTION, SAVE_SWEEP_SPEED, AimIndicator.DEFAULT_SWEEP_SPEED))
	)

func save_game_data() -> void:
	var err := save_config.save(SAVE_PATH)
	if err != OK:
		push_warning("Could not save game data: %s" % err)

func _on_aim_settings_confirmed(range_degrees: float, sweep_speed: float) -> void:
	save_config.set_value(SAVE_AIM_SECTION, SAVE_AIM_RANGE, range_degrees)
	save_config.set_value(SAVE_AIM_SECTION, SAVE_SWEEP_SPEED, sweep_speed)
	save_game_data()

func update_best_score() -> void:
	if score <= best_score:
		return

	best_score = score
	save_config.set_value(SAVE_SCORE_SECTION, SAVE_BEST_SCORE, best_score)
	save_game_data()

func position_goal() -> void:
#	always keep the goal centered
	var viewport_width := get_viewport_rect().size.x
#	goal's x position is always half of whatever the screen width
	goal.position = Vector2(viewport_width * 0.5, goal_y)

func update_goal_motion(delta: float) -> void:
	var viewport_width := get_viewport_rect().size.x
	var min_goal_x := goal_half_width + goal_horizontal_margin
	var max_goal_x := viewport_width - goal_half_width - goal_horizontal_margin
	var speed := goal_move_speed
	if elapsed_time >= LATE_DIFFICULTY_SECONDS:
		speed *= LATE_GOAL_SPEED_MULTIPLIER
	elif elapsed_time >= MID_DIFFICULTY_SECONDS:
		speed *= MID_GOAL_SPEED_MULTIPLIER

	goal.position.y = goal_y
	goal.position.x += goal_move_direction * speed * delta

	if goal.position.x >= max_goal_x:
		goal.position.x = max_goal_x
		goal_move_direction = -1.0
	elif goal.position.x <= min_goal_x:
		goal.position.x = min_goal_x
		goal_move_direction = 1.0

func _on_spawn_timer_timeout() -> void:
	if game_state != GameState.PLAYING:
		return

	spawn_defender()
	start_spawn_timer()

func _on_goal_ball_entered(ball_area: Area2D) -> void:
	if game_state != GameState.PLAYING:
		return

	if ball_area != ball or not ball.is_in_flight():
		return

	combo += 1
	missed_last_shot = false
	goals += 1
	var time_bonus := floori(shot_elapsed_time / TIME_BONUS_INTERVAL)
	var shot_distance := ball_area.global_position.distance_to(ball.shot_origin)
	var range_bonus := 0
	for threshold in RANGE_BONUS_THRESHOLDS:
		if shot_distance >= threshold:
			range_bonus += 1

	var bounce_bonus := BOUNCE_GOAL_BONUS if ball.has_bounced() else 0
	score += combo + time_bonus + range_bonus + bounce_bonus
	hud.set_score(score, goals)
	hud.play_goal_feedback(combo, time_bonus, range_bonus, bounce_bonus)
	goal.play_goal_feedback()
	ball.handle_goal()

func _on_shot_missed() -> void:
	if game_state != GameState.PLAYING:
		return

	combo = 0
	var first_miss := not missed_last_shot
	missed_last_shot = true
	if first_miss or score == 0:
		hud.clear_shot_feedback()
		return

	var penalty := 2 if shot_elapsed_time >= LATE_MISS_PENALTY_SECONDS else 1
	var points_lost := mini(score, penalty)
	score -= points_lost
	hud.set_score(score, goals)
	hud.play_miss_feedback(points_lost)

func _on_defender_hit_player() -> void:
	enter_game_over_state()

func _on_defender_close_call() -> void:
	if game_state != GameState.PLAYING:
		return

	score += 1
	hud.set_score(score, goals)
	hud.play_close_call_feedback()

func _on_player_shoot_requested(direction: Vector2) -> void:
	if game_state != GameState.PLAYING:
		return

	if ball.launch(direction, play_speed_scale, wind_acceleration):
		shot_elapsed_time = elapsed_time

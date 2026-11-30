extends CanvasLayer

signal run_requested
signal aim_settings_confirmed(range_degrees: float, sweep_speed: float)

const AimIndicator := preload("res://scripts/aim_indicator.gd")

@onready var start_screen: Control = $Root/StartScreen
@onready var settings_screen: Control = $Root/SettingsScreen
@onready var settings_button: Button = %SettingsButton
@onready var aim_preview: AimIndicator = %AimPreview
@onready var aim_range_label: Label = %AimRangeLabel
@onready var aim_range_slider: HSlider = %AimRangeSlider
@onready var sweep_speed_label: Label = %SweepSpeedLabel
@onready var sweep_speed_slider: HSlider = %SweepSpeedSlider
@onready var menu_shade: ColorRect = $Root/MenuShade
@onready var score_badge: PanelContainer = $Root/ScoreBadge
@onready var score_label: Label = $Root/ScoreBadge/Stats/ScoreLabel
@onready var time_label: Label = $Root/ScoreBadge/Stats/TimeLabel
@onready var game_over_screen: Control = $Root/GameOverScreen
@onready var final_score_label: Label = $Root/GameOverScreen/Panel/GameOverBox/FinalScoreLabel
@onready var play_button: Button = $Root/StartScreen/Panel/MenuBox/PlayButton
@onready var restart_button: Button = $Root/GameOverScreen/Panel/GameOverBox/RestartButton
@onready var impact_flash: ColorRect = $Root/ImpactFlash
@onready var button_sound: AudioStreamPlayer = $ButtonSound
@onready var collision_sound: AudioStreamPlayer = $CollisionSound
@onready var goal_sound: AudioStreamPlayer = $GoalSound
@onready var shot_feedback_label: Label = $Root/ShotFeedbackLabel
@onready var close_call_label: Label = $Root/CloseCallLabel
@onready var start_best_score_label: Label = $Root/StartScreen/Panel/MenuBox/BestScoreLabel
@onready var game_over_best_score_label: Label = $Root/GameOverScreen/Panel/GameOverBox/GameOverBestScoreLabel

var score_tween: Tween
var shot_feedback_tween: Tween
var close_call_tween: Tween

func _ready() -> void:
	play_button.pressed.connect(_on_run_button_pressed)
	restart_button.pressed.connect(_on_run_button_pressed)
	settings_button.pressed.connect(_show_aim_settings)
	%SettingsDoneButton.pressed.connect(_confirm_aim_settings)
	%ResetAimButton.pressed.connect(_reset_aim_settings)
	aim_range_slider.value_changed.connect(_on_aim_slider_changed)
	sweep_speed_slider.value_changed.connect(_on_aim_slider_changed)
	_reset_aim_settings()
	set_physics_process(false)

func _physics_process(delta: float) -> void:
	aim_preview.advance(delta)

func set_aim_settings(range_degrees: float, sweep_speed: float) -> void:
	aim_range_slider.set_value_no_signal(range_degrees)
	sweep_speed_slider.set_value_no_signal(sweep_speed)
	_update_aim_preview()

func get_aim_range() -> float:
	return aim_range_slider.value

func get_sweep_speed() -> float:
	return sweep_speed_slider.value

func _show_aim_settings() -> void:
	start_screen.hide()
	aim_preview.reset()
	settings_screen.show()
	set_physics_process(true)
	aim_range_slider.grab_focus()

func _confirm_aim_settings() -> void:
	aim_settings_confirmed.emit(get_aim_range(), get_sweep_speed())
	set_physics_process(false)
	settings_screen.hide()
	start_screen.show()
	settings_button.grab_focus()

func _reset_aim_settings() -> void:
	set_aim_settings(AimIndicator.DEFAULT_RANGE_DEGREES, AimIndicator.DEFAULT_SWEEP_SPEED)
	aim_preview.reset()

func _on_aim_slider_changed(_value: float) -> void:
	_update_aim_preview()

func _update_aim_preview() -> void:
	var range_degrees := get_aim_range()
	var sweep_speed := get_sweep_speed()
	aim_range_label.text = "AIM RANGE  ±%d°" % range_degrees
	sweep_speed_label.text = "SWEEP SPEED  %d°/S" % sweep_speed
	aim_preview.set_sweep(range_degrees, sweep_speed)

func show_start(best_score: int = 0) -> void:
	clear_shot_feedback()
	clear_close_call_feedback()
	menu_shade.visible = true
	start_screen.visible = true
	score_badge.visible = false
	game_over_screen.visible = false
	start_best_score_label.text = "BEST  %d" % best_score
	start_best_score_label.visible = best_score > 0

func show_playing(score: int, goals: int) -> void:
	clear_shot_feedback()
	clear_close_call_feedback()
	menu_shade.visible = false
	start_screen.visible = false
	score_badge.visible = true
	game_over_screen.visible = false
	set_score(score, goals)
	set_elapsed_time(0)

func show_game_over(final_score: int, goals: int, best_score: int = 0) -> void:
	clear_shot_feedback()
	clear_close_call_feedback()
	menu_shade.visible = true
	start_screen.visible = false
	score_badge.visible = false
	game_over_screen.visible = true
	final_score_label.text = "%d POINT%s\n%d GOAL%s" % [final_score, "" if final_score == 1 else "S", goals, "" if goals == 1 else "S"]
	game_over_best_score_label.text = "BEST  %d" % best_score

func set_score(score: int, goals: int) -> void:
	score_label.text = "SCORE %d  GOALS %d" % [score, goals]
	if score_tween:
		score_tween.kill()
	score_label.self_modulate = Color(1.0, 0.855, 0.49) if score > 0 else Color.WHITE
	if score > 0:
		score_tween = create_tween()
		score_tween.tween_property(score_label, "self_modulate", Color.WHITE, 0.55)

func set_elapsed_time(elapsed_seconds: int) -> void:
	var minutes := floori(elapsed_seconds / 60.0)
	var seconds := elapsed_seconds % 60
	time_label.text = "%02d:%02d" % [minutes, seconds]

func play_impact_feedback() -> void:
	impact_flash.visible = true
	impact_flash.modulate.a = 0.32

	var tween := create_tween()
	tween.tween_property(impact_flash, "modulate:a", 0.0, 0.18)
	tween.finished.connect(func(): impact_flash.visible = false)

func play_goal_feedback(streak: int, time_bonus: int, range_bonus: int, bounce_bonus: int) -> void:
	clear_shot_feedback()
	goal_sound.play()
	score_badge.pivot_offset = score_badge.size * 0.5
	score_badge.scale = Vector2.ONE * 1.15
	var breakdown := PackedStringArray(["STREAK +%d" % streak])
	if time_bonus > 0:
		breakdown.append("TIME +%d" % time_bonus)
	if range_bonus > 0:
		breakdown.append("RANGE +%d" % range_bonus)
	if bounce_bonus > 0:
		breakdown.append("BOUNCE +%d" % bounce_bonus)
	shot_feedback_tween = create_tween()
	shot_feedback_tween.tween_property(score_badge, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	show_shot_feedback("  ".join(breakdown))

func play_miss_feedback(streak: int, penalty: int) -> void:
	clear_shot_feedback()
	if penalty <= 0:
		return

	shot_feedback_tween = create_tween()
	show_shot_feedback("MISS STREAK %d  -%d" % [streak, penalty])

func show_shot_feedback(message: String) -> void:
	shot_feedback_label.text = message
	shot_feedback_label.show()
	shot_feedback_tween.tween_interval(1.5)
	shot_feedback_tween.tween_callback(shot_feedback_label.hide)

func clear_shot_feedback() -> void:
	if shot_feedback_tween:
		shot_feedback_tween.kill()
	score_badge.scale = Vector2.ONE
	shot_feedback_label.hide()

func play_close_call_feedback() -> void:
	clear_close_call_feedback()
	close_call_label.modulate.a = 1.0
	close_call_label.show()
	close_call_tween = create_tween()
	close_call_tween.tween_interval(0.55)
	close_call_tween.tween_property(close_call_label, "modulate:a", 0.0, 0.20)
	close_call_tween.tween_callback(close_call_label.hide)

func clear_close_call_feedback() -> void:
	if close_call_tween:
		close_call_tween.kill()
	close_call_label.hide()

func _on_run_button_pressed() -> void:
	if button_sound.stream != null:
		button_sound.play()
	run_requested.emit()

func play_collision_feedback() -> void:
	if collision_sound.stream != null:
		collision_sound.play()

	play_impact_feedback()

extends RefCounted

const MatchEvent := preload("res://scripts/match_event.gd")

const FIRST_ROLL_SECONDS := 12.0
const FIRST_DEADLINE_SECONDS := 30.0
const COOLDOWN_SECONDS := 10.0
const REPEAT_DEADLINE_SECONDS := 28.0
const ROLL_CHANCE := 0.12
const WARNING_DURATION := 1.0

enum Phase { WAITING, WARNING, ACTIVE }

var timing_rng := RandomNumberGenerator.new()
var selection_rng := RandomNumberGenerator.new()

var _events: Array[MatchEvent] = []
var _bag: Array[MatchEvent] = []
var _current_event: MatchEvent
var _last_event: MatchEvent
var _phase := Phase.WAITING
var _phase_ends_at := 0.0
var _next_roll_at := FIRST_ROLL_SECONDS
var _deadline := FIRST_DEADLINE_SECONDS

func _init(events: Array[MatchEvent]) -> void:
	for event in events:
		if event != null and event not in _events:
			_events.append(event)

func reset() -> void:
	for event in _events:
		event.reset()
	_bag.clear()
	_current_event = null
	_last_event = null
	_phase = Phase.WAITING
	_phase_ends_at = 0.0
	_next_roll_at = FIRST_ROLL_SECONDS
	_deadline = FIRST_DEADLINE_SECONDS

func advance(elapsed_time: float) -> void:
	match _phase:
		Phase.WAITING:
			_check_warning(elapsed_time)
		Phase.WARNING:
			if elapsed_time >= _phase_ends_at:
				_phase = Phase.ACTIVE
				_phase_ends_at = elapsed_time + _current_event.duration
				_current_event.activate()
				_current_event.show_countdown(ceili(_current_event.duration))
		Phase.ACTIVE:
			var remaining := _phase_ends_at - elapsed_time
			if remaining > 0.0:
				_current_event.show_countdown(ceili(remaining))
			else:
				_current_event.finish()
				_current_event = null
				_phase = Phase.WAITING
				_next_roll_at = elapsed_time + COOLDOWN_SECONDS
				_deadline = elapsed_time + REPEAT_DEADLINE_SECONDS

func _check_warning(elapsed_time: float) -> void:
	if _events.is_empty():
		return

	while _next_roll_at <= elapsed_time:
		if _next_roll_at >= _deadline or timing_rng.randf() < ROLL_CHANCE:
			_current_event = _draw_event()
			_phase = Phase.WARNING
			_phase_ends_at = elapsed_time + WARNING_DURATION
			_current_event.announce()
			return
		_next_roll_at += 1.0

func _draw_event() -> MatchEvent:
	if _bag.is_empty():
		_bag.assign(_events)
		for index in range(_bag.size() - 1, 0, -1):
			_swap_events(index, selection_rng.randi_range(0, index))
		var last_index := _bag.size() - 1
		if last_index > 0 and _bag.back() == _last_event:
			_swap_events(last_index, selection_rng.randi_range(0, last_index - 1))

	_last_event = _bag.pop_back()
	return _last_event

func _swap_events(first: int, second: int) -> void:
	var event := _bag[first]
	_bag[first] = _bag[second]
	_bag[second] = event

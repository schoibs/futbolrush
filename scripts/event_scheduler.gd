extends RefCounted

const MatchEvent := preload("res://scripts/match_event.gd")

const FIRST_WARNING_SECONDS := 20.0
const MIN_EVENT_GAP_SECONDS := 12.0
const MAX_EVENT_GAP_SECONDS := 18.0
const WARNING_DURATION := 1.0

enum Phase { WAITING, WARNING, ACTIVE }

var timing_rng := RandomNumberGenerator.new()
var selection_rng := RandomNumberGenerator.new()

var _events: Array[MatchEvent] = []
var _bag: Array[MatchEvent] = []
var _current_event: MatchEvent
var _last_event: MatchEvent
var _phase := Phase.WAITING
var _next_transition_at := FIRST_WARNING_SECONDS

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
	_next_transition_at = FIRST_WARNING_SECONDS

func advance(elapsed_time: float) -> void:
	match _phase:
		Phase.WAITING:
			if not _events.is_empty() and elapsed_time >= _next_transition_at:
				_current_event = _draw_event()
				_phase = Phase.WARNING
				_next_transition_at = elapsed_time + WARNING_DURATION
				_current_event.announce()
		Phase.WARNING:
			if elapsed_time >= _next_transition_at:
				_phase = Phase.ACTIVE
				_next_transition_at = elapsed_time + _current_event.duration
				_current_event.activate()
				_current_event.show_countdown(ceili(_current_event.duration))
		Phase.ACTIVE:
			var remaining := _next_transition_at - elapsed_time
			if remaining > 0.0:
				_current_event.show_countdown(ceili(remaining))
			else:
				_current_event.finish()
				_current_event = null
				_phase = Phase.WAITING
				var gap := timing_rng.randf_range(MIN_EVENT_GAP_SECONDS, MAX_EVENT_GAP_SECONDS)
				_next_transition_at = elapsed_time + gap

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

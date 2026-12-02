extends PanelContainer

@onready var countdown: Label = $Content/Cue/Countdown

func _ready() -> void:
	get_viewport().size_changed.connect(center_on_pitch)
	center_on_pitch()

func center_on_pitch() -> void:
	position.x = (get_viewport_rect().size.x - size.x) * 0.5

func show_countdown(seconds: int) -> void:
	countdown.visible = seconds > 0
	if seconds > 0:
		countdown.text = "%ds" % seconds
	show()

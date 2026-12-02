extends PanelContainer

@export var title: String
@export var icon: Texture2D
@export var cue: String

@onready var countdown: Label = $Content/Cue/Countdown
@onready var cue_label: Label = $Content/Cue/Text
@onready var arrow: TextureRect = $Content/Cue/Arrow

func _ready() -> void:
	$Content/Title/Name.text = title
	$Content/Title/Icon.texture = icon
	cue_label.text = cue
	resized.connect(center_on_pitch)
	get_viewport().size_changed.connect(center_on_pitch)
	center_on_pitch()

func center_on_pitch() -> void:
	position.x = (get_viewport_rect().size.x - size.x) * 0.5

func set_directional_cue(text: String, direction: int) -> void:
	cue_label.text = text
	arrow.flip_h = direction < 0
	arrow.show()

func show_countdown(seconds: int) -> void:
	countdown.visible = seconds > 0
	if seconds > 0:
		countdown.text = "%ds" % seconds
	show()

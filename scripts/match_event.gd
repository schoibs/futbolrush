@abstract
extends Node

const EventBadge := preload("res://scripts/event_badge.gd")

@export var duration: float
@export var badge: EventBadge

func announce() -> void:
	show_countdown(0)

func show_countdown(seconds: int) -> void:
	badge.show_countdown(seconds)

@abstract func activate() -> void

func finish() -> void:
	badge.hide()

func reset() -> void:
	badge.hide()

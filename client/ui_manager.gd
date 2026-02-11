extends Control
class_name UIManager

@export var app_area: Control
@export var settings_area: Control

func toggle_settings_panel():
	if settings_area.visible:
		settings_area.hide()
		app_area.show()
	else:
		settings_area.show()
		app_area.hide()

extends Control
class_name DrawingArea

@export var ui_manager: UIManager

func toggle_panel():
	if ui_manager.settings_area.visible:
		ui_manager.toggle_settings_panel()
	
	if visible:
		hide()
	else:
		show()

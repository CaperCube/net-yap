extends Control

@export var app: ConnectionManager

var dragging = false
var drag_offset = Vector2i.ZERO

func _ready():
	var window_position = Vector2i(int(app.config.get_value("window", "pos_x", 0.0)), int(app.config.get_value("window", "pos_y", 0.0)))
	get_window().position = window_position

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				# Calculate the offset from the mouse position to the window's top-left corner
				drag_offset = DisplayServer.mouse_get_position() - get_window().position
			else:
				dragging = false
				save_position()

func _process(_delta):
	if dragging:
		# Update the window's position based on the current mouse position and the stored offset
		get_window().position = DisplayServer.mouse_get_position() - drag_offset

func minimize():
	get_tree().root.mode = Window.MODE_MINIMIZED

func save_position():
	var wpos = get_window().position
	app.config.set_value("window", "pos_x", wpos.x)
	app.config.set_value("window", "pos_y", wpos.y)
	app.save_config()

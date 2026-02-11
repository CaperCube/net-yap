extends Control

@export var app: ConnectionManager

const minimum_size := Vector2i(250, 350)
const default_size := Vector2i(300, 600)

var dragging = false
var drag_start = Vector2i.ZERO

var starting_position: Vector2i
var starting_size: Vector2i

enum SDIR {LEFT, RIGHT, UP, DOWN}
@export var scale_direction: SDIR = SDIR.LEFT

func _ready():
	var window_size = Vector2i(int(app.config.get_value("window", "size_x", 300.0)), int(app.config.get_value("window", "size_y", 600.0)))
	get_window().size = window_size
	get_window().content_scale_size = get_window().size

func _gui_input(event):
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging = true
				
				# Get starting positions
				drag_start = DisplayServer.mouse_get_position()
				starting_position = get_window().position
				starting_size = get_window().size
			else:
				dragging = false
				save_size()

func _process(_delta):
	if dragging:
		# Update the window's position based on the current mouse position and the stored offset
		match scale_direction:
			SDIR.LEFT:
				var amount = (DisplayServer.mouse_get_position() - drag_start).x
				if starting_size.x - amount > minimum_size.x:
					get_window().size.x = starting_size.x - amount
					get_window().position.x = starting_position.x + amount
					get_window().content_scale_size = get_window().size
			SDIR.RIGHT:
				var amount = (DisplayServer.mouse_get_position() - drag_start).x
				if starting_size.x + amount > minimum_size.x:
					get_window().size.x = starting_size.x + amount
					get_window().content_scale_size = get_window().size
					
			SDIR.DOWN:
				var amount = (DisplayServer.mouse_get_position() - drag_start).y
				if starting_size.y + amount > minimum_size.y:
					get_window().size.y = starting_size.y + amount
					get_window().content_scale_size = get_window().size

func reset_window_size():
	get_window().size = default_size
	get_window().content_scale_size = get_window().size
	save_size()

func save_size():
	var wsize = get_window().size
	app.config.set_value("window", "size_x", wsize.x)
	app.config.set_value("window", "size_y", wsize.y)
	
	var wpos = get_window().position
	app.config.set_value("window", "pos_x", wpos.x)
	app.config.set_value("window", "pos_y", wpos.y)
	app.save_config()

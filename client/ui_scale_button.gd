extends Button

const ui_scale_values: Array[int] = [1, 2, 3]
@export var app: ConnectionManager

func _ready():
	pressed.connect(cycle_ui_scale)
	
	var ui_scale: int = int(app.config.get_value("window", "ui_scale", 2))
	
	text = "UI Scale: " + str(ui_scale) + "X"
	get_tree().root.content_scale_factor = ui_scale

func cycle_ui_scale():
	var ui_scale := int(app.config.get_value("window", "ui_scale", 2))
	var index = ui_scale_values.find(ui_scale)
	index = wrapi(index+1, 0, ui_scale_values.size())
	ui_scale = ui_scale_values[index]
	
	text = "UI Scale: " + str(ui_scale) + "X"
	get_tree().root.content_scale_factor = ui_scale
	
	app.config.set_value("window", "ui_scale", ui_scale)
	app.save_config()

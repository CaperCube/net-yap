extends LineEdit

@export var connection: ConnectionManager

func _ready():
	text_submitted.connect(connection.submit_message)

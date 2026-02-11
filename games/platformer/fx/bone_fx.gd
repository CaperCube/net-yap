extends Sprite2D

@export var lifetime: float = 3.0
@export var spin: float = 0
@export var velocity: Vector2 = Vector2(0, -5)
var timer_started: bool = false

func _ready():
	# Set initial values
	spin = randf_range(-20, 20)
	frame = randi_range(0, 3)
	velocity = Vector2(randf_range(-100, 100), randf_range(-40, -200))

func _process(delta):
	# Remove after some time
	if !timer_started:
		get_tree().create_timer(lifetime).timeout.connect(func(): queue_free())
		timer_started = true

	# Update position and speed
	position += velocity * delta
	rotation += spin * delta

	# Apply gravity
	velocity.y += ProjectSettings.get_setting("physics/2d/default_gravity")/2 * delta

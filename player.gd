extends CharacterBody2D

const SPEED = 300.0

func _physics_process(_delta: float) -> void:
	var direction = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	velocity = direction * SPEED
	move_and_slide()
func _ready() -> void:
	if has_node("Camera2D"):
		$Camera2D.zoom = Vector2(3.5, 3.5)

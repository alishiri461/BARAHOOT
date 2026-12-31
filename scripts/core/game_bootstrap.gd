extends Node3D
## Composition root for the initial BARAHOOT runtime.
func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	print("BARAHOOT foundation initialized.")

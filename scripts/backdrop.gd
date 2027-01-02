class_name Backdrop
extends ColorRect
## The cave wall behind every big page. It keeps the clicks to itself.

func _init() -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://shaders/backdrop.gdshader")
	look.set_shader_parameter("rock", preload("res://textures/rock_face_03-Diffuse.jpg"))
	look.set_shader_parameter("dirt", preload("res://textures/brown_mud_dry-Diffuse.jpg"))
	material = look

class_name Player
extends CharacterBody3D
## Nilbog: walk, look, pick up, throw, hand over.

signal noise(what: String, pitch: float)

var tuning: Dictionary
var walk := 4.0
var reach := 2.8
var mouse_factor := 1.0
var holding: Item
var looking_at: Node
var active := false
var curse := ""
var camera := Camera3D.new()
var lantern := OmniLight3D.new()
var _ray := RayCast3D.new()
var _hands: Array[Node3D] = []
var _time := 0.0

func setup(t: Dictionary) -> void:
	tuning = t
	name = "Nilbog"
	var col := CollisionShape3D.new()
	col.shape = CapsuleShape3D.new()
	col.shape.radius = 0.28
	col.shape.height = 1.3
	col.position.y = 0.65
	add_child(col)
	camera.position.y = 1.25
	camera.fov = 78
	camera.near = 0.03
	add_child(camera)
	_ray.collide_with_areas = true
	_ray.add_exception(self)
	camera.add_child(_ray)
	lantern.light_color = Color("ffcf8a")
	lantern.light_energy = 1.5
	lantern.omni_range = 5.5
	lantern.shadow_enabled = true
	lantern.position = Vector3(-0.35, -0.1, -0.3)
	lantern.visible = false
	camera.add_child(lantern)
	for s in [-1, 1]:
		var hand := Node3D.new()
		var parts := [{"shape": "sphere", "size": [0.13, 0.1, 0.16], "at": [0, 0, 0], "color": "6f9a3c"},
			{"shape": "capsule", "size": [0.1, 0.4, 0.1], "at": [s * 0.05, -0.17, 0.12], "color": "5a4030", "tilt": s * 12.0}]
		for f in 4:
			parts.append({"shape": "capsule", "size": [0.032, 0.13, 0.036], "at": [-0.045 + f * 0.03, 0.055, -0.07], "color": "7fae48"})
		for p in parts:
			var n := Shapes.part(p)
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			hand.add_child(n)
		camera.add_child(hand)
		_hands.append(hand)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		turn(event.relative * float(tuning.mouse_sensitivity) * mouse_factor)
	elif event.is_action_pressed("use"):
		use()
	elif event.is_action_pressed("throw"):
		throw()

func turn(by: Vector2) -> void:
	if curse == "mirror":
		by.x = -by.x
	rotate_y(-by.x)
	camera.rotation.x = clampf(camera.rotation.x - by.y, -1.45, 1.45)

func use() -> void:
	if not is_instance_valid(looking_at):
		looking_at = null
	var who := looking_at as Customer
	if holding and who and who.waiting:
		var item := holding
		drop()
		who.take(item)
	elif holding:
		drop()
		noise.emit("drop", 1.0)
	elif looking_at is Item:
		holding = looking_at
		holding.held = true
		holding.gravity_scale = 0.0
		holding.add_collision_exception_with(self)
		_ray.add_exception(holding)
		noise.emit("pick", clampf(1.4 - holding.mass * 0.2, 0.6, 1.4))

func drop() -> void:
	if not holding:
		return
	holding.held = false
	holding.gravity_scale = 1.0
	holding.remove_collision_exception_with(self)
	_ray.remove_exception(holding)
	holding = null

func throw() -> void:
	if not holding:
		return
	var item := holding
	drop()
	item.linear_velocity = -camera.global_basis.z * float(tuning.throw_speed) + Vector3.UP
	item.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-6, 6), randf_range(-6, 6))
	noise.emit("throw", 1.0)

func _physics_process(delta: float) -> void:
	curse = holding.curse if holding else ""
	var move := Input.get_vector("left", "right", "forward", "back") if active else Vector2.ZERO
	if curse == "mirror":
		move = -move
	var way := basis * Vector3(move.x, 0, move.y)
	velocity.x = way.x * walk
	velocity.z = way.z * walk
	if curse == "float":
		velocity.y = move_toward(velocity.y, 0.7 if position.y < 1.5 else 0.0, delta * 4.0)
	elif not is_on_floor():
		velocity += get_gravity() * delta
	elif active and Input.is_action_just_pressed("jump"):
		velocity.y = tuning.jump_speed
	move_and_slide()
	position.z = maxf(position.z, -0.05)  # Nilbog stays behind the desk
	if active:
		turn(Input.get_vector("look_left", "look_right", "look_up", "look_down") * float(tuning.stick_look_speed) * delta)
	_ray.target_position = Vector3(0, 0, -reach)
	var hit := _ray.get_collider() as Node
	if hit is Area3D:
		hit = hit.get_parent()
	looking_at = hit if hit is Item or hit is Customer else null
	if holding:
		var goal := camera.global_position - camera.global_basis.z * float(tuning.hold_distance) - camera.global_basis.y * 0.25
		holding.linear_velocity = (goal - holding.global_position) * float(tuning.hold_pull)
		holding.angular_velocity *= 0.8

func _process(delta: float) -> void:
	_time += delta * (1.0 + Vector2(velocity.x, velocity.z).length() * 1.6)
	camera.rotation.z = lerpf(camera.rotation.z, 0.22 if curse == "mirror" else 0.0, minf(1.0, delta * 4.0))
	for i in 2:
		var s := i * 2 - 1
		var goal := Vector3(s * 0.2, -0.33, -0.62) if holding else Vector3(s * 0.36, -0.42, -0.55)
		goal.y += sin(_time * 1.8 + i * 1.5) * 0.012
		_hands[i].position = _hands[i].position.lerp(goal, minf(1.0, delta * 12.0))

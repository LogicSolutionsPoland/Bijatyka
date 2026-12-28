extends SceneTree
## Silent side view with real runtime controllers and a stationary sparring target.
func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var stage := Node3D.new()
	root.add_child(stage)
	current_scene = stage
	var world := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("17222e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color.WHITE
	env.ambient_light_energy = 0.65
	world.environment = env
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -55, 0)
	sun.shadow_enabled = true
	stage.add_child(sun)
	var floor_body := StaticBody3D.new()
	var box := CollisionShape3D.new()
	box.shape = BoxShape3D.new()
	box.shape.size = Vector3(20, 0.2, 20)
	floor_body.add_child(box)
	var surface := MeshInstance3D.new()
	surface.mesh = BoxMesh.new()
	surface.mesh.size = box.shape.size
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("354354")
	surface.material_override = mat
	floor_body.add_child(surface)
	floor_body.position.y = -0.1
	stage.add_child(floor_body)
	var camera := Camera3D.new()
	stage.add_child(camera)
	camera.position = Vector3(3.2, 1.37, -1.6)
	camera.fov = 43.0
	camera.look_at(Vector3(0, 1, -0.95))
	var player := FoundationPlayer.new()
	stage.add_child(player)
	var enemy := FoundationEnemy.new()
	enemy.configure("shambler")
	enemy.position = Vector3(0, 0, -1.45)
	enemy.rotation.y = PI
	stage.add_child(enemy)
	enemy.hp = 100
	enemy.starting_health = 100
	enemy._set_full_animation_selected(true)
	enemy.set_flashlight_full_body_visible(true)
	enemy.set_physics_process(false)
	var label := Label.new()
	label.position = Vector2(30, 22)
	label.add_theme_font_size_override("font_size", 24)
	label.text = "C01    /    TRAINING"
	stage.add_child(label)
	var hits := [0]
	player.attack_connected.connect(func(_kind, _enemy): hits[0] += 1)
	player.attack_started.connect(func(_kind): label.text = "C01    /    " + player._sequence)
	for tick in 258:
		await physics_frame
		if tick == 30:
			player.request_attack("punch", "left")
		if player.attack_phase == "windup" and player._queued_attack_kind.is_empty():
			if player._sequence == "P":
				player.request_attack("punch", "right")
			elif player._sequence == "PP":
				player.request_attack("kick", "left")
	print("C01 preview contacts=", hits[0])
	quit(0 if hits[0] == 3 else 1)

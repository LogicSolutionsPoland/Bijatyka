extends SceneTree
const Scene = preload("res://scenes/foundation.tscn")
func _initialize():
	call_deferred("run")
func run():
	seed(1047)
	root.scaling_3d_scale = 0.40
	Engine.max_fps = 60
	var game = Scene.instantiate()
	root.add_child(game)
	game._set_debug_floor_fast_detail_enabled(true)
	game._set_debug_local_lights_enabled(false)
	for i in 30:
		await process_frame
	await capture("roof", game)
	game.player.set_physics_process(false)
	game.player.global_position = Vector3(0,0.05,-5.2)
	for v in game._ground_map_visuals:
		v.visible = true
	game._ground_map_ready = true
	game._ground_wave_started = true
	game._set_rooftop_render_profile(false)
	game._rooftop_camera_blend = 0.0
	game.camera_rig.global_position = game.player.global_position + Vector3.UP * game.CAMERA_PIVOT_HEIGHT
	game.camera_arm.spring_length = game.CAMERA_FOLLOW_DISTANCE
	game.camera_arm.rotation.x = game._effective_camera_pitch()
	game._update_camera_framing()
	for i in 30:
		await process_frame
	await capture("street", game)
	game.start_performance_scenario(20,"concentrated")
	for i in 90:
		await process_frame
	await capture("horde", game)
	var samples = []
	var calls = 0.0
	var last = Time.get_ticks_usec()
	for i in 180:
		await process_frame
		var now = Time.get_ticks_usec()
		samples.append((now-last)/1000.0)
		last = now
		calls += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	samples.sort()
	print("G01 avg=",samples.reduce(func(a,b): return a+b)/180.0," p95=",samples[170]," draws=",calls/180.0," zombies=",game.spawn_director.ordinary_population_count())
	quit()
func capture(label,game):
	print(label," ",game.camera.global_transform," beam=",game.flashlight_visibility_manager.spotlight.visible," scale=",root.scaling_3d_scale)
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var err = root.get_texture().get_image().save_png(OS.get_environment("OUT")+"/"+label+".png")
		if err != OK:
			push_error("capture failed")

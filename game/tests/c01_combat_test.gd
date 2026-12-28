extends SceneTree

var checks := 0
var failures := 0
var player: FoundationPlayer

func _initialize() -> void:
	call_deferred("_run")

func check(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		push_error(label)
		failures += 1

func phase() -> void:
	player._update_attack(player.attack_phase_time)

func _run() -> void:
	player = FoundationPlayer.new()
	root.add_child(player)
	player.set_physics_process(false)
	for pattern in ["PPP", "PPK", "PKP", "KPK"]:
		player.request_attack("punch" if pattern[0] == "P" else "kick")
		for index in range(2):
			phase()
			check(player.attack_phase == "active", "contact before link")
			if player._exo_kick_active:
				phase()
				player._update_attack(player.attack_phase_time - 0.1)
			var next := "punch" if pattern[index + 1] == "P" else "kick"
			check(player.request_attack(next, "left"), "link buffered")
			check(not player.request_attack("punch", "right"), "spam cannot overwrite side")
			phase()
			check(player.attack_side == "left" and player.attack_kind == next, "ordered link")
		check(player._sequence == pattern, "sequence " + pattern)
		var clip := {"PPP": "uppercut", "PPK": "roundhouse", "PKP": "hook", "KPK": "mma_kick"}
		var visible := String(player._exo_overlay._animator.current_animation if player._exo_kick_active else player._active_attack_clip)
		check(visible.contains(clip[pattern]), "finisher " + visible)
		phase()
		phase()
		player._update_attack(maxf(0.0, player.attack_phase_time - 0.12))
		player.request_attack("punch")
		player._update_attack(0.04)
		check(player.attack_phase == "recovery", "no fourth cancel")
		phase()
		check(player._sequence == "P", "fresh chain after recovery")
		player._finish_attack()

	player.request_attack("kick")
	player.request_attack("punch")
	phase()
	phase()
	phase()
	check(player.attack_phase == "ready", "early kick buffer expires")
	player.request_attack("punch")
	phase()
	phase()
	player._update_attack(0.12)
	player.request_attack("kick")
	check(player.attack_phase == "recovery", "late punch cancel closed")
	player.interrupt_by_zombie()
	check(player._queued_attack_kind.is_empty(), "interrupt drops stale command")
	player.request_attack("punch")
	player._update_attack(0.30)
	check(player.attack_phase == "recovery", "interrupt lock")
	player._update_attack(0.04)
	check(player.request_attack("punch"), "late interrupt input after stale press expires")
	phase()
	check(player._sequence == "P", "restart after interrupt")
	player._finish_attack()

	var enemy := FoundationEnemy.new()
	enemy.configure("shambler")
	enemy.position = Vector3.FORWARD * 1.2
	root.add_child(enemy)
	enemy.set_physics_process(false)
	var wall := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	shape.shape.size = Vector3(3, 3, 0.1)
	wall.add_child(shape)
	wall.position = Vector3(0, 1, -0.6)
	root.add_child(wall)
	await physics_frame
	var hp := enemy.hp
	player.request_attack("punch")
	phase()
	check(enemy.hp == hp and player._hit_stop == 0.0, "wall blocks fallback and feedback")
	player._finish_attack()
	wall.queue_free()
	await process_frame
	await physics_frame
	player.request_attack("punch")
	phase()
	phase()
	check(enemy.hp == hp - 18 and enemy.state == "hit", "one punch at contact")
	check(enemy._player_grapple_owner == null and enemy.knockback.length() > 0.0, "grapple releases recoil")
	check(player._advance_hit_stop(0.01) == 0.0 and player._animation_player.speed_scale == 0.0, "local stop")
	check(player._advance_hit_stop(0.04) > 0.0 and player._animation_player.speed_scale == 1.0, "resume with remainder")
	for i in 10:
		player._update_attack(0.009)
	check(enemy.hp == hp - 18 and player.rage.rage == 3.0, "no repeat damage or rage")
	if failures == 0:
		print("PASS: C01 melee (%d checks)" % checks)
	quit(1 if failures else 0)

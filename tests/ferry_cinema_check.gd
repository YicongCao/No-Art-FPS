extends SceneTree

const OUTPUT = "res://artifacts/local/cinema/"
const CinemaFlare = preload("res://scripts/cinema_flare.gd")
var game: Node3D
var rendered := DisplayServer.get_name()!="headless"

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	root.size = Vector2i(1600,900)
	game = load("res://scenes/main.tscn").instantiate()
	game.remember_title_selection = false
	root.add_child(game)
	for frame in range(900):
		if game.title_frame_ready:break
		await process_frame
	game.qa_mode = true
	game.reduced_motion = false
	await game.select_session(game.FERRY_SESSION_PATH,"last_ferry")
	assert(game.nav_ready and game.title_frame_ready)
	var stars: MultiMeshInstance3D = game.arena.get_node("MapLookdev/PointStars")
	assert(stars.multimesh.instance_count>=24)
	var barrel = game.arena.barrels[0]
	var flash := Color("fff1b7")
	barrel.set_paint_color(flash)
	assert(barrel.shell_paint.get_shader_parameter("paint").is_equal_approx(flash))
	barrel.reset()
	assert(barrel.shell_paint.get_shader_parameter("paint").is_equal_approx(barrel.paint.albedo_color))
	if rendered:DirAccess.make_dir_recursive_absolute(OUTPUT)
	var player = game.player
	assert(player.active_model.scene_file_path.ends_with("/pelagic.glb"))
	assert(player.outline.material_override.shader.resource_path.ends_with("/ferry_grade.gdshader"))
	game.start_run()
	game.begin_running()
	game.invulnerable = 999.
	for tick in 67:await physics_frame
	game.set_physics_process(false)
	for actor in game.live_enemies():actor.set_physics_process(false)
	await capture("opening")
	var grade: ShaderMaterial = player.outline.material_override
	player.rotation.y = deg_to_rad(90.)
	await process_frame
	await process_frame
	assert(not player.glint.visible)
	player.rotation.y = -.23
	await capture("deck")
	for frame in 2:await process_frame
	assert(player.glint.visible)
	assert(is_zero_approx(grade.get_shader_parameter("aim_focus")))
	game.shoot()
	assert(game.effects.get_children().any(func(effect):return effect is CinemaFlare))
	if rendered:
		await RenderingServer.frame_post_draw
		assert(root.get_texture().get_image().save_png(OUTPUT+"flash.png")==OK)
	for frame in 14:await process_frame
	assert(not game.effects.get_children().any(func(effect):return effect is CinemaFlare))
	game.ammo = 4
	player.set_aim_requested(true)
	for frame in 16:await process_frame
	assert(is_equal_approx(player.aim_blend,1.))
	assert(is_equal_approx(grade.get_shader_parameter("aim_focus"),1.))
	await capture("aim")
	player.set_aim_requested(false)
	game.reload_weapon()
	assert(game.reload_time>0.)
	game.reload_time *= .5
	for frame in 12:await process_frame
	assert(is_zero_approx(grade.get_shader_parameter("aim_focus")))
	await capture("reload")
	game.reload_time = 0.
	game.reduced_motion = true
	player.set_aim_requested(true)
	for frame in 2:await process_frame
	assert(is_equal_approx(grade.get_shader_parameter("aim_focus"),.45))
	player.reset_aim()
	assert(is_zero_approx(grade.get_shader_parameter("aim_focus")))
	game.reduced_motion = false
	game.ammo = game.MAGAZINE_SIZE
	player.set_physics_process(false)
	player.position = Vector3(-1.6,2.69,1.5)
	player.rotation.y = .64
	player.pitch = -.16
	await capture("bridge")
	game.hud.hide()
	player.gun.hide()
	game.clear_round()
	player.position = Vector3(-8.4,.05,19.8)
	player.rotation.y = -.27
	player.pitch = .09
	await capture("harbor")
	if rendered and "--thumbnail" in OS.get_cmdline_user_args():
		var image := root.get_texture().get_image()
		image.resize(384,216,Image.INTERPOLATE_LANCZOS)
		assert(image.save_webp("res://assets/ui/maps/last-ferry.webp",true,.95)==OK)
	game.hud.show()
	player.gun.show()
	game.state = "TITLE"
	game.clear_round()
	await game.select_session(game.SANDGATE_SESSION_PATH,"sandgate")
	assert(player.active_model.scene_file_path.ends_with("/pelagic.glb"))
	assert(player.outline.material_override.shader.resource_path.ends_with("/ferry_grade.gdshader"))
	await game.select_session(game.FERRY_SESSION_PATH,"last_ferry")
	assert(player.active_model.scene_file_path.ends_with("/pelagic.glb"))
	for mode in ["comedy","roach",""]:
		player.set_weapon_style(mode)
		assert(player.weapon_models.values().filter(func(model):return model.visible).size()==1)
	assert(player.active_model.scene_file_path.ends_with("/pelagic.glb"))
	game.queue_free()
	await process_frame
	var deadline := Time.get_ticks_msec()+450
	while Time.get_ticks_msec()<deadline:await process_frame
	print("FERRY_CINEMA_PASS ",DisplayServer.get_name())
	quit()

func capture(label: String) -> void:
	if not rendered:return
	for frame in 4:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OUTPUT+label+".png")==OK)

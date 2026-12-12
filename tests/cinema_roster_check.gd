extends SceneTree

const OUTPUT = "res://artifacts/local/cinema/roster/"
const VIEWS = {
	"amusement_park":["amusement-park",Vector3(3,2.15,17.8),Vector3(-3.2,4.6,1)],
	"sandgate":["sandgate",Vector3(16.5,1.85,14.15),Vector3(14.9,2.58,1.3)],
	"night_studio":["night-studio",Vector3(-4.7,1.95,7.8),Vector3(.25,2.59,-5)],
	"bb_office":["bb-office",Vector3(7.1,1.8,14.9),Vector3(-5.4,1.46,1.1)],
	"ginza_station":["ginza_station",Vector3(-2.7,1.62,21.3),Vector3(.45,2.41,2.3)],
	"snowline":["snowline",Vector3(-5.5,2.1,19.8),Vector3(1.6,4.37,2.5)],
	"hogwarts":["hogwarts",Vector3(-33,3.35,29),Vector3(-14,6.2,0)],
	"palm_house":["palm_house",Vector3(.32,1.72,18.96),Vector3(0,3.99,0)],
}
var game: Node3D
var rendered := DisplayServer.get_name()!="headless"

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	root.size = Vector2i(1440,810)
	game = load("res://scenes/main.tscn").instantiate()
	game.remember_title_selection = false
	root.add_child(game)
	for frame in 900:
		if game.title_frame_ready:break
		await process_frame
	assert(game.title_frame_ready)
	game.qa_mode = true
	game.reduced_motion = false
	game.player.set_process_unhandled_input(false)
	if rendered:assert(DirAccess.make_dir_recursive_absolute(OUTPUT)==OK)
	assert(VIEWS.size()+1==game.TITLE_SESSIONS.size()+game.CONCEPT_SESSIONS.size())
	for id in VIEWS:
		await check_map(id)
	game.queue_free()
	await process_frame
	var deadline := Time.get_ticks_msec()+450
	while Time.get_ticks_msec()<deadline:await process_frame
	print("CINEMA_ROSTER_PASS ",DisplayServer.get_name())
	quit()

func check_map(id: String) -> void:
	game.state = "TITLE"
	await game.select_session(game.title_session_path(id),id)
	await process_frame
	var arena: Node3D = game.arena
	var player = game.player
	var look = arena.get_node("MapLookdev")
	var extension := arena.get_node("CinemaSet")
	assert(extension.scene_file_path.ends_with("/%s.glb"%id))
	assert(extension.get_child_count()>=4 and extension.get_child_count()<=10)
	assert(arena.validate_navigation() and game.nav_ready)
	assert(look.fixture_count>0 and not look.frenzy)
	assert(is_instance_valid(look.mirror)==(rendered and look.FLOORS.has(id)))
	assert(player.active_model.scene_file_path.ends_with("/pelagic.glb"))
	assert(player.outline.material_override.shader.resource_path.ends_with("/ferry_grade.gdshader"))
	for barrel in arena.barrels:
		assert(barrel.shell_paint.get_shader_parameter("paint").is_equal_approx(barrel.paint.albedo_color))
	var ambient: Color = arena.environment_override.ambient_light_color
	game.set_physics_process(true)
	game.start_run()
	game.begin_running()
	game.invulnerable = 999.
	assert(game.live_enemies().size()==8 and game.rules.duration==60)
	for tick in 67:await physics_frame
	game.set_physics_process(false)
	for actor in game.live_enemies():actor.set_physics_process(false)
	await capture(id)
	var grade: ShaderMaterial = player.outline.material_override
	var reduced := id=="bb_office"
	game.reduced_motion = reduced
	game.rules.elapsed = 44.99
	game._physics_process(.01)
	assert(game.destroy_active and look.frenzy)
	assert(game.frenzy_light.running!=reduced)
	if not reduced:
		assert(arena.environment_override.ambient_light_color.is_equal_approx(ambient))
		game.rules.elapsed = 45.48
		game._physics_process(.02)
		var phase: float = grade.get_shader_parameter("frenzy_phase")
		assert(phase>.4 and phase<.6)
		var halfway: Color = arena.environment_override.ambient_light_color
		assert(not halfway.is_equal_approx(ambient))
		if id=="sandgate":
			await capture(id+"-transition")
			game.pause_run()
			game._physics_process(.2)
			assert(grade.get_shader_parameter("frenzy_phase")==phase)
			game.menu_action("resume")
	else:
		assert(arena.environment_override.ambient_light_color!=ambient)
	game.reduced_motion = false
	game.rules.elapsed = 47.
	game._physics_process(.01)
	assert(not game.frenzy_light.running and is_zero_approx(grade.get_shader_parameter("frenzy_phase")))
	arena._process(0.)
	assert(look.frenzy and arena.environment_override.ambient_light_color!=ambient)
	if id=="ginza_station":
		assert(look.station_lamps.size()==11 and look.station_lamps.all(func(lamp):return not lamp.visible))
	if id=="amusement_park":assert(look.sky_paint.get_shader_parameter("nightfall")==1.)
	await capture(id+"-frenzy")
	game.start_run()
	assert(not look.frenzy and arena.environment_override.ambient_light_color==ambient)
	assert(look.station_lamps.all(func(lamp):return lamp.visible))
	if id=="amusement_park":assert(look.sky_paint.get_shader_parameter("nightfall")==0.)
	game.clear_round()
	if rendered:
		var view: Array = VIEWS[id]
		var pose: Transform3D = player.camera.global_transform
		player.enabled = false
		player.set_process(false)
		player.set_physics_process(false)
		player.gun.hide()
		game.hud.hide()
		player.camera.global_position = view[1]
		player.camera.look_at(view[2])
		await capture(id+"-card")
		if "--thumbnail" in OS.get_cmdline_user_args():
			var image := root.get_texture().get_image()
			image.resize(384,216,Image.INTERPOLATE_LANCZOS)
			assert(image.save_webp("res://assets/ui/maps/%s.webp"%view[0],true,.95)==OK)
		player.camera.global_transform = pose
		player.set_process(true)
		player.set_physics_process(true)
		player.gun.show()
		game.hud.show()
	print("CINEMA_MAP_PASS ",id)

func capture(label: String) -> void:
	if not rendered:return
	for frame in 5:await process_frame
	await RenderingServer.frame_post_draw
	assert(root.get_texture().get_image().save_png(OUTPUT+label+".png")==OK)

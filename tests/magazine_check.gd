extends Node

var game: Node
var cinema: bool
const OUTPUT = "res://artifacts/local/magazine/"

func _ready() -> void:
	assert(DisplayServer.get_name()!="headless","Magazine check requires rendered pixels")
	DirAccess.make_dir_recursive_absolute(OUTPUT)
	cinema = game.uses_cinema(game.arena.map_id) and game.comedy_mode.is_empty()
	Engine.max_fps = 60
	game.start_run()
	game.set_physics_process(false)
	game.reduced_motion = false
	await check_pixels(20,"magazine-full")
	game.begin_running()
	game.clear_round()
	game.spawn_time = 999
	game.player.enabled = false
	game.player.pitch = .8
	for remaining in range(19,-1,-1):
		game.fire_time = 0
		game.shoot()
		assert(game.ammo==remaining)
		assert(game.hud.ejections.size()==1,"Every accepted shot must eject one casing")
		if cinema and remaining in [19,5,0]:
			await check_cinema_ejection(remaining)
		elif remaining==19:
			await get_tree().create_timer(.06).timeout
			await capture("magazine-ejection")
		await get_tree().create_timer(.52).timeout
		assert(game.hud.ejections.is_empty(),"Casing animation must expire")
		var filename = "magazine-%02d"%remaining if remaining in [19,8,0] else ""
		await check_pixels(remaining,filename)
	assert(game.reload_time>0,"Empty magazine must automatically reload")
	game.fire_time = 0
	game.shoot()
	assert(game.ammo==0,"Reload cannot fire a phantom round")
	assert(game.hud.ejections.is_empty(),"Rejected shots must not eject casings")
	game.pause_run()
	game.set_physics_process(true)
	var reload_before = game.reload_time
	await get_tree().create_timer(.25).timeout
	assert(game.reload_time==reload_before,"Pause must freeze refill")
	game.menu_action("resume")
	await get_tree().create_timer(1.0).timeout
	assert(game.ammo==20 and game.reload_time<=0)
	await check_pixels(20,"magazine-refilled")
	game.set_physics_process(false)
	game.player.enabled = false
	game.player.reset_position()
	game.player.pitch = .8
	# Check the rendered loading sequence at settled cartridge boundaries.
	for starting in [0,14,19]:
		game.ammo = starting
		game.hud.reset_magazine()
		game.reload_weapon()
		var base_y = game.hud.magazine_rect().position.y
		var missing = 20-starting
		for added in range(missing+1):
			var elapsed = .04+.64*float(added)/missing
			# Tiny offset avoids testing the representational side of a float boundary.
			game.reload_time = game.RELOAD_DURATION-elapsed-.0000001
			await check_pixels(starting+added,"reload-half" if starting==0 and added==10 else "")
			assert(is_equal_approx(game.hud.magazine_rect().position.y,base_y),"No dip until all rounds are inserted")
			assert(game.ammo==starting,"Visual loading must not grant usable ammo early")
			var before = game.rules.shots
			game.fire_time = 0
			game.shoot()
			assert(game.rules.shots==before)
		game.reload_time = .08
		assert(game.hud.magazine_rect().position.y>base_y+8,"Full magazine dips after feeding")
		await check_pixels(20,"reload-seated" if starting==0 else "")
		game.pause_run()
		var held = game.hud.magazine_rect()
		game._physics_process(.2)
		assert(game.hud.magazine_rect()==held,"Pause freezes the seating motion")
		game.menu_action("resume")
		game._physics_process(.04)
		assert(game.reload_time>0 and game.ammo==starting)
		assert(game.hud.magazine_rect().position.y<held.position.y-6,"Return is faster than the dip")
		game._physics_process(.04)
		assert(game.reload_time==0 and game.ammo==20)
		assert(is_equal_approx(game.hud.magazine_rect().position.y,base_y))
	# Inspect a moving round, reduced motion, and cancellation during reload.
	game.ammo = 0
	game.reload_weapon()
	game.reload_time = .9-(.04+.64*5.5/20)
	await capture("reload-inserting")
	game.reduced_motion = true
	game.reload_time = .08
	assert(game.hud.reload_seating_offset()<=3.01)
	game.invulnerable = 0
	game.damage_player(game.MAX_HEALTH)
	assert(game.reload_time==0 and game.hud.reload_rounds_fed()==0)
	game.start_run()
	assert(game.reload_time==0 and game.ammo==20)
	game.begin_running()
	game.clear_round()
	game.spawn_time = 999
	game.reduced_motion = false
	# Partial reload keeps its remaining rounds until the real reload completes.
	game.set_physics_process(false)
	for i in range(6):
		game.fire_time = 0
		game.shoot()
	game.reload_weapon()
	game.shoot()
	assert(game.hud.ejections.size()==6)
	game.pause_run()
	var animation_before = game.hud.ejections.duplicate()
	await get_tree().create_timer(.2).timeout
	assert(game.hud.ejections==animation_before,"Pause freezes shell animation")
	game.menu_action("resume")
	await get_tree().create_timer(.52).timeout
	await check_pixels(14)
	game.set_physics_process(true)
	await get_tree().create_timer(1.0).timeout
	await check_pixels(20)
	game.start_run()
	game.set_physics_process(false)
	await check_pixels(20)
	# Resize the actual window and render target, retaining the logical HUD layout.
	DisplayServer.window_set_size(Vector2i(960,540))
	await get_tree().create_timer(.2).timeout
	await check_pixels(20,"magazine-small-window")
	game.begin_running()
	game.clear_round()
	game.player.enabled = false
	game.spawn_time = 999
	game.ammo = 0
	for voice in game.audio_voices:voice.stop()
	var recorder = AudioEffectRecord.new()
	var effect_slot = AudioServer.get_bus_effect_count(0)
	AudioServer.add_bus_effect(0,recorder)
	recorder.set_recording_active(true)
	game.reload_weapon()
	var audio_start = game.audio_index
	for tick in range(53):
		game._physics_process(1.0/60.0)
		var fed = int(game.hud.reload_rounds_fed())
		assert(game.audio_index-audio_start==fed+int(fed==20),"Reload clicks and latch follow the rendered cartridge count")
		await get_tree().physics_frame
		assert(game.ammo==0 and game.reload_time>0,"Reload cannot complete before .9 seconds")
		if tick==23:await capture("reload-small-window")
	game._physics_process(1.0/60.0)
	assert(game.ammo==20 and game.reload_time==0,"Reload completes in exactly 54 ticks")
	assert(game.audio_index-audio_start==21,"Every cartridge sounds once, followed by one latch")
	await check_pixels(20)
	await get_tree().create_timer(.12).timeout
	recorder.set_recording_active(false)
	var recording = recorder.get_recording()
	assert(recording.get_data().size()>0,"Audio mixer must produce the reload recording")
	DirAccess.make_dir_recursive_absolute("res://artifacts/local")
	assert(recording.save_to_wav("res://artifacts/local/cartridge-reload.wav")==OK)
	AudioServer.remove_bus_effect(0,effect_slot)
	print("RELOAD_AUDIO_RECORDING_PASS: artifacts/local/cartridge-reload.wav")
	game.state = "RESULTS"
	game.clear_round()
	await get_tree().create_timer(.25).timeout
	print("MAGAZINE_CHECK_PASS: shot/loading pixel counts, feed/seat/return, firing lock, auto/manual reload, pause, death, restart, 960x540")
	get_tree().quit()

func check_pixels(expected: int, filename: String = "") -> void:
	# A process-frame boundary makes sure the HUD redraw precedes the capture.
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image = get_viewport().get_texture().get_image()
	var scale = Vector2(image.get_size())/game.hud.size
	var body: Rect2 = game.hud.magazine_rect()
	if cinema:
		var hidden: bool = expected==game.MAGAZINE_SIZE and game.reload_time<=0
		var lit: Color = game.hud.FERRY_AMBER if expected<=5 else game.hud.FERRY_CYAN
		var matches := 0
		for index in game.MAGAZINE_SIZE:
			var center: Vector2 = body.end+game.hud.cinema_tick(index).get_center()*minf(1.,body.size.x/218.)
			var pixel: Color = image.get_pixelv(Vector2i(center*scale))
			if matches_tint(pixel,lit if index<expected else Color("63717a")):matches += 1
		if hidden:assert(matches<game.MAGAZINE_SIZE,"Full magazine must hide after reload")
		else:assert(matches==game.MAGAZINE_SIZE,"Unexpected Cinema tick colors at %d rounds"%expected)
	else:
		var rect = Rect2i((body.position+Vector2(42,18)*game.hud.MAGAZINE_SCALE)*scale,Vector2(349,60)*game.hud.MAGAZINE_SCALE*scale)
		var count = count_gold_shapes(image,rect)
		assert(count==expected,"Rendered cartridges: expected %d, found %d"%[expected,count])
	if not filename.is_empty():image.save_png(OUTPUT+filename+".png")
	print("MAGAZINE_PIXELS_PASS ",expected)

func matches_tint(pixel: Color, tint: Color) -> bool:
	return absf(pixel.r-tint.r)+absf(pixel.g-tint.g)+absf(pixel.b-tint.b)<.13

func check_cinema_ejection(remaining: int) -> void:
	var hud = game.hud
	hud.set_process(false)
	var tint: Color = hud.FERRY_AMBER if remaining<=5 else hud.FERRY_CYAN
	var body: Rect2 = hud.magazine_rect()
	var origin: Vector2 = body.end+hud.cinema_tick(remaining).get_center()
	var samples := {"launch":.033,"flight":.09,"reduced":.033,"settled":.24}
	for sample in samples:
		game.reduced_motion = sample=="reduced"
		hud.ejections[0] = samples[sample]
		hud.queue_redraw()
		var image := await capture("eject-%02d-%s"%[remaining,sample])
		var scale: Vector2 = Vector2(image.get_size())/hud.size
		if sample=="reduced":
			var cap := image.get_pixelv(Vector2i((origin+Vector2.UP*7)*scale))
			var base := image.get_pixelv(Vector2i(origin*scale))
			assert(cap.get_luminance()>base.get_luminance()+.25,"Reduced motion must highlight the spent tick")
		var top := -24 if sample=="launch" else -48
		var region := Rect2i((origin+Vector2(-2,top))*scale,Vector2(24,16)*scale)
		var lit := 0
		for column in range(region.position.x,region.end.x):
			for row in range(region.position.y,region.end.y):
				if matches_tint(image.get_pixel(column,row),tint):lit += 1
		if sample in ["launch","flight"]:assert(lit>=5,"Shot must lift out of the spent tick and clear the panel")
		else:assert(lit<5,"Reduced or expired shot must stay clear of the playfield")
	hud.set_process(true)

func capture(filename: String) -> Image:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_png(OUTPUT+filename+".png")
	return image

func count_gold_shapes(image: Image, rect: Rect2i) -> int:
	# Count occupied column groups, so the cartridge's dark case seam cannot
	# split a single visible round into two connected components.
	var count = 0
	var in_round = false
	for x in range(rect.size.x):
		var gold_pixels = 0
		for y in range(rect.size.y):
			var color = image.get_pixel(rect.position.x+x,rect.position.y+y)
			if color.r>.55 and color.g>.4 and color.b<color.g*.8 and color.r>color.g:
				gold_pixels += 1
		var occupied = gold_pixels>=4
		if occupied and not in_round:count += 1
		in_round = occupied
	return count

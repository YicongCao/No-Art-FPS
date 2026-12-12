extends SceneTree

var game: Node3D

func _initialize() -> void:
	check.call_deferred()

func check() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	game.remember_title_selection = false
	root.add_child(game)
	for frame in 900:
		if game.title_frame_ready:break
		await process_frame
	assert(game.title_frame_ready and game.nav_ready)
	game.qa_mode = true
	game.player.set_process_unhandled_input(false)
	game.set_physics_process(false)
	await game.select_session(game.PARK_SESSION_PATH,"amusement_park")
	game.request_run()
	for frame in 300:
		if game.destroy_music_player:break
		await process_frame
	assert(game.state=="LOADING" and game.destroy_music_player.stream_paused)
	game.cancel_loading()
	await process_frame
	assert(game.state=="TITLE" and not game.destroy_music_player.has_stream_playback())
	for id in ["amusement_park","last_ferry"]:
		await game.select_session(game.title_session_path(id),id)
		assert(game.arena.map_id==id)
		if id=="last_ferry":
			game.web_music_sync = game.WebMusicSync.new()
			game.web_music_sync.player = game.music
		for attempt in 2:
			game.start_run()
			game.begin_running()
			game.spawn_time = 999.
			var original: AudioStreamPlayer = game.music
			var standby: AudioStreamPlayer = game.destroy_music_player
			var prepared := standby.get_stream_playback()
			assert(prepared and standby.stream_paused and not standby.playing)
			assert(standby.stream==game.session.destroy_music)
			game.rules.elapsed = 44.98
			game._physics_process(.01)
			assert(not game.destroy_active and original.playing)
			game.pause_run()
			game._physics_process(.1)
			assert(original.stream_paused and standby.stream_paused)
			game.set_music_volume(.35 if attempt==0 else 0.)
			var gain := original.volume_db
			game.menu_action("resume")
			game._physics_process(.01)
			assert(game.destroy_active and is_equal_approx(game.rules.elapsed,45.))
			assert(not original.playing and game.music==standby and standby.playing)
			assert(standby.get_stream_playback()==prepared and is_equal_approx(standby.volume_db,gain))
			if game.web_music_sync:
				assert(game.web_music_sync.player==standby and is_equal_approx(game.web_music_sync.origin,45.))
			game._physics_process(.01)
			assert(standby.get_stream_playback()==prepared)
			game.pause_run()
			game.menu_action("menu")
			assert(not standby.playing and not game.destroy_music_player.has_stream_playback())
		print("FRENZY_PRELOAD_PASS ",id)
	game.queue_free()
	await process_frame
	await create_timer(.45).timeout
	quit()

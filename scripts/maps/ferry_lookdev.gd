extends "res://scripts/maps/map_lookdev.gd"

const REFLECTION_LAYER = 1 << 19
const FINISH = preload("res://assets/shaders/ferry_finish.gdshader")
var mirror: Camera3D
var reflection: SubViewport
var water: ShaderMaterial
var deck := ShaderMaterial.new()
var mist: MultiMeshInstance3D

func configure_materials() -> void:
	arena.add_child(preload("res://assets/models/ferry/bulwark.glb").instantiate())
	var drum := CylinderMesh.new()
	drum.height = 1.2
	drum.top_radius = .441
	drum.bottom_radius = .441
	drum.radial_segments = 64
	drum.rings = 0
	for barrel in arena.barrels:
		barrel.visual.add_child(preload("res://assets/models/ferry/drum_trim.glb").instantiate())
		var shell := MeshInstance3D.new()
		shell.mesh = drum
		shell.position.y = .6
		var enamel := ShaderMaterial.new()
		enamel.shader = preload("res://assets/shaders/ferry_drum.gdshader")
		enamel.set_shader_parameter("detail_noise",DETAIL)
		shell.material_override = enamel
		barrel.visual.add_child(shell)
		barrel.shell_paint = enamel
		barrel.set_paint_color(barrel.paint.albedo_color)
	var sea: MeshInstance3D = arena.get_node("HarborWater")
	water = sea.material_override.duplicate()
	sea.material_override = water
	deck.shader = preload("res://assets/shaders/ferry_deck.gdshader")
	for surface in [water,deck]:
		surface.set_shader_parameter("detail_noise",DETAIL)
	surface_shaders["maritime"] = FINISH
	for mesh: MeshInstance3D in arena.find_children("*","MeshInstance3D",true,false):
		if not mesh.mesh or mesh==sea:continue
		if not arena.get_node("Hull").is_ancestor_of(mesh):mesh.layers |= REFLECTION_LAYER
		if mesh.material_override:continue
		for index in mesh.mesh.get_surface_count():
			var base := mesh.get_active_material(index) as StandardMaterial3D
			if not base or base.emission_enabled or base.albedo_texture:continue
			var key := base.resource_name
			if key.is_empty():continue
			if key=="deck":
				mesh.set_surface_override_material(index,deck)
				continue
			if not cache.has(key):
				var material := ShaderMaterial.new()
				material.shader = FINISH
				material.set_shader_parameter("detail_noise",DETAIL)
				material.set_shader_parameter("paint",base.albedo_color)
				material.set_shader_parameter("facade",key=="facade")
				material.set_shader_parameter("tinted",base.vertex_color_use_as_albedo or key=="PropPaint")
				if key in ["metal","steel","blue_light","glass"]:
					material.set_shader_parameter("metalness",.72)
					material.set_shader_parameter("roughness",.13 if key=="glass" else .28)
				cache[key] = material
			mesh.set_surface_override_material(index,cache[key])

func dress_actor(model: Node3D) -> void:
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		part.layers |= REFLECTION_LAYER
		for index in part.mesh.get_surface_count():
			var original := part.get_active_material(index) as StandardMaterial3D
			if not original or original.emission_enabled:continue
			var key := "actor_"+original.resource_name
			if not cache.has(key):
				var finish := original.duplicate() as StandardMaterial3D
				finish.metallic = .44
				finish.roughness = .39
				var rim := ShaderMaterial.new()
				rim.shader = preload("res://assets/shaders/toy_rim.gdshader")
				rim.set_shader_parameter("strength",.23)
				finish.next_pass = rim
				cache[key] = finish
			if part.material_override:part.material_override = cache[key]
			else:part.set_surface_override_material(index,cache[key])

func configure_fixtures() -> void:
	var bloom := QuadMesh.new()
	bloom.size = Vector2(2.6,2.6)
	bloom.material = ShaderMaterial.new()
	bloom.material.shader = preload("res://assets/shaders/market_lamp_halo.gdshader")
	for side in [-1,1]:
		for station in [-16,-6,4,14]:
			var lamp := OmniLight3D.new()
			lamp.position = Vector3(side*12.45,2.21,station)
			lamp.light_color = Color("ffab59")
			lamp.light_energy = 3.8
			lamp.omni_range = 6.4
			lamp.omni_attenuation = 1.25
			add_child(lamp)
			var halo := MeshInstance3D.new()
			halo.mesh = bloom
			halo.position = lamp.position + Vector3.UP*.15
			halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(halo)
			fixture_count += 1
		var flood := OmniLight3D.new()
		flood.position = Vector3(-1.6,1.83,side*3.2)
		flood.light_color = Color("80dfff")
		flood.light_energy = 3.0
		flood.omni_range = 5.5
		add_child(flood)
		fixture_count += 1
	arena.searchlight.light_energy = 12.
	arena.searchlight.spot_attenuation = .58

func configure_atmosphere() -> void:
	var env: Environment = arena.environment_override
	env.sky.sky_material.set_shader_parameter("cloudbank",preload("res://assets/textures/ferry_squall.png"))
	env.ambient_light_color = Color("a5c7e4")
	env.ambient_light_energy = .48
	env.fog_enabled = true
	env.fog_density = .006
	env.fog_light_color = Color("5b7990")
	env.fog_light_energy = .47
	env.fog_sky_affect = .025
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.06
	env.glow_enabled = true
	env.glow_intensity = .53
	env.glow_bloom = .035
	env.glow_hdr_threshold = .88
	if DisplayServer.get_name()=="headless":return
	if not OS.has_feature("web"):
		configure_spray()
	reflection = SubViewport.new()
	reflection.world_3d = get_viewport().world_3d
	reflection.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(reflection)
	mirror = Camera3D.new()
	mirror.cull_mask = REFLECTION_LAYER
	mirror.far = 250.
	reflection.add_child(mirror)
	mirror.current = true
	for surface in [water,deck]:
		surface.set_shader_parameter("reflection_tex",reflection.get_texture())
		surface.set_shader_parameter("harbor_capture_active",true)

func configure_spray() -> void:
	mist = MultiMeshInstance3D.new()
	mist.name = "SeaSpray"
	var drops := MultiMesh.new()
	drops.transform_format = MultiMesh.TRANSFORM_3D
	drops.use_custom_data = true
	var drop := QuadMesh.new()
	drop.size = Vector2(.014,.14)
	drop.material = ShaderMaterial.new()
	drop.material.shader = preload("res://assets/shaders/ferry_spray.gdshader")
	drops.mesh = drop
	drops.instance_count = 2600
	var random := RandomNumberGenerator.new()
	random.seed = 2849
	for index in drops.instance_count:
		var at := Vector3(random.randf_range(-16,16),0,random.randf_range(-30,26))
		drops.set_instance_transform(index,Transform3D(Basis.IDENTITY,at))
		drops.set_instance_custom_data(index,Color(random.randf(),random.randf(),random.randf()))
	drops.custom_aabb = AABB(Vector3(-18,-1,-31),Vector3(38,13,59))
	mist.multimesh = drops
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mist)

func apply_state(active: bool) -> void:
	frenzy = active
	var sun: DirectionalLight3D = arena.game.sun
	sun.rotation_degrees = Vector3(-15,151,0)
	sun.light_color = Color("ff9159" if active else "ffc087")
	sun.light_energy = 1.16 if active else .91
	sun.shadow_bias = .055
	arena.environment_override.ambient_light_color = Color("8fadc9" if active else "a5c7e4")

func _process(_delta: float) -> void:
	if not mirror:return
	if mist:mist.visible = not arena.game.reduced_motion
	var camera := get_viewport().get_camera_3d()
	if not camera:return
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var width := 480 if OS.has_feature("web") else 896
	reflection.size = Vector2i(width,roundi(width/aspect))
	var reflected := camera.global_transform
	reflected.origin.y *= -1.
	reflected.basis = reflected.basis.scaled(Vector3(1,-1,1))
	reflected.basis.x *= -1.
	mirror.global_transform = reflected
	mirror.fov = camera.fov
	mirror.keep_aspect = camera.keep_aspect
	reflection.render_target_update_mode = SubViewport.UPDATE_ONCE

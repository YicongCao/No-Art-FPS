extends "res://scripts/maps/cinema_base.gd"

const FINISH = preload("res://assets/shaders/ferry_finish.gdshader")
const CLOUDS = preload("res://assets/textures/ferry_squall.png")
var water: ShaderMaterial
var deck := ShaderMaterial.new()
var mist: MultiMeshInstance3D

func configure_materials() -> void:
	arena.add_child(preload("res://assets/models/ferry/bulwark.glb").instantiate())
	dress_barrels()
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
			if key=="glass":
				if not cache.has(key):
					var glazing := ShaderMaterial.new()
					glazing.shader = preload("res://assets/shaders/ferry_glass.gdshader")
					glazing.set_shader_parameter("cloudbank",CLOUDS)
					glazing.set_shader_parameter("detail_noise",DETAIL)
					cache[key] = glazing
				mesh.set_surface_override_material(index,cache[key])
				continue
			if not cache.has(key):
				var material := ShaderMaterial.new()
				material.shader = FINISH
				material.set_shader_parameter("detail_noise",DETAIL)
				material.set_shader_parameter("paint",base.albedo_color)
				material.set_shader_parameter("facade",key=="facade")
				material.set_shader_parameter("tinted",base.vertex_color_use_as_albedo or key=="PropPaint")
				if key in ["metal","steel","blue_light"]:
					material.set_shader_parameter("metalness",.72)
					material.set_shader_parameter("roughness",.28)
				cache[key] = material
			mesh.set_surface_override_material(index,cache[key])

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
	env.sky.sky_material.set_shader_parameter("cloudbank",CLOUDS)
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
	add_child(preload("res://scripts/maps/local_mist.gd").new(arena.game,Vector2(.011,.002),[
		[Vector3(-30,.2,-13),Vector3(17,6.8,32),Color("8db3ce"),.022],
		[Vector3(29,.5,-5),Vector3(16,6,37),Color("dea77d"),.022],
		[Vector3(-2,1,-40),Vector3(32,6.5,12),Color("97bacd"),.032],
		[Vector3(-11.7,1,1),Vector3(6,1.85,10),Color("a7d8e7"),.039],
		[Vector3(10,.55,6),Vector3(5.8,1.4,9),Color("ffd8ac"),.045],
	]))
	if not OS.has_feature("web"):
		configure_spray()
	create_mirror()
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
	if mist:mist.visible = not arena.game.reduced_motion
	update_mirror()

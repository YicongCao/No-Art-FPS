extends "res://scripts/maps/map_lookdev.gd"

const REFLECTION_LAYER = 1 << 19
var mirror: Camera3D
var reflection: SubViewport

func add_practicals() -> void:
	super.add_practicals()
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var sources: Array[Node] = []
	if arena.map_id=="last_ferry":
		sources = [arena.get_node("MainMast"),arena.get_node("Hull")]
	else:
		sources = [arena.get_node("CinemaSet")]
	for source in sources:
		for part: MeshInstance3D in source.find_children("*","MeshInstance3D",true,false):
			if not part.mesh:continue
			for surface in part.mesh.get_surface_count():
				var paint := part.mesh.surface_get_material(surface) as StandardMaterial3D
				if not paint or not paint.emission_enabled:continue
				if paint.resource_name.get_slice(".",0) not in ["lamp","pearl","tungsten","rose","cyan"]:continue
				for point in fixture_centers(part,surface,.56):
					points.append(to_local(point))
					colors.append(paint.emission.lerp(Color.WHITE,.23))
	if points.is_empty():return
	var quad := QuadMesh.new()
	quad.material = ShaderMaterial.new()
	quad.material.shader = preload("res://assets/shaders/cinema_stars.gdshader")
	var lamps := MultiMesh.new()
	lamps.transform_format = MultiMesh.TRANSFORM_3D
	lamps.use_colors = true
	lamps.mesh = quad
	lamps.instance_count = points.size()
	for index in points.size():
		lamps.set_instance_transform(index,Transform3D(Basis.IDENTITY,points[index]))
		lamps.set_instance_color(index,colors[index])
	var stars := MultiMeshInstance3D.new()
	stars.name = "PointStars"
	stars.multimesh = lamps
	stars.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stars.extra_cull_margin = 1.5
	add_child(stars)

func dress_barrels() -> void:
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

func dress_actor(model: Node3D) -> void:
	for part: MeshInstance3D in model.find_children("*","MeshInstance3D",true,false):
		if mirror:part.layers |= REFLECTION_LAYER
		for index in part.mesh.get_surface_count():
			var original := part.get_active_material(index) as StandardMaterial3D
			if not original or original.emission_enabled:continue
			var key := "actor_"+original.resource_name+original.albedo_color.to_html()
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

func create_mirror() -> void:
	reflection = SubViewport.new()
	reflection.world_3d = get_viewport().world_3d
	reflection.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(reflection)
	mirror = Camera3D.new()
	mirror.cull_mask = REFLECTION_LAYER
	mirror.far = 250.
	reflection.add_child(mirror)
	mirror.current = true

func update_mirror() -> void:
	if not mirror:return
	var camera := get_viewport().get_camera_3d()
	if not camera:return
	var aspect := get_viewport().get_visible_rect().size.aspect()
	var width := 480 if OS.has_feature("web") else 896
	if OS.has_feature("web") and (arena.game.touch_mode or arena.game.web_render_tier>0):width = 352
	reflection.size = Vector2i(width,roundi(width/aspect))
	var reflected := camera.global_transform
	reflected.origin.y *= -1.
	reflected.basis = reflected.basis.scaled(Vector3(1,-1,1))
	reflected.basis.x *= -1.
	mirror.global_transform = reflected
	mirror.fov = camera.fov
	mirror.keep_aspect = camera.keep_aspect
	reflection.render_target_update_mode = SubViewport.UPDATE_ONCE
